// Fast path for a full row of high-contrast package fronts.
// Compare against the two margins at each height so a shelf spanning the
// frame disappears. Connected pixels around a label form a single outline.
export function boxesInFrame(pixels) {
  return inspectFrame(pixels).boxes;
}

function uncertain(issue) {
  return { boxes: [], issue };
}

export function inspectFrame({ data, width, height }) {
  const contrast = new Uint8Array(width * height);
  const margin = Math.max(2, Math.round(width * 0.015));
  const background = new Float64Array(3);
  let mismatches = 0;
  for (let y = 0; y < height; y++) {
    const row = y * width;
    let consistent = true;
    for (let channel = 0; channel < 3; channel++) {
      let left = 0;
      let right = 0;
      for (let x = 0; x < margin; x++) {
        left += data[4 * (row + x) + channel];
        right += data[4 * (row + width - 1 - x) + channel];
      }
      if (Math.abs(left - right) > margin * 30) consistent = false;
      background[channel] = (left + right) / (2 * margin);
    }
    if (!consistent) {
      mismatches++;
      continue;
    }
    for (let x = 0; x < width; x++) {
      const pixel = 4 * (row + x);
      contrast[row + x] = Math.max(Math.abs(data[pixel] - background[0]),
        Math.abs(data[pixel + 1] - background[1]), Math.abs(data[pixel + 2] - background[2]));
    }
  }
  if (mismatches > height * 0.05) return uncertain('edge');

  const queue = new Int32Array(contrast.length);
  const scan = (threshold, fromRow = 0) =>
    outlines(contrast, width, height, margin, queue, threshold, fromRow);
  const strong = scan(55);
  if (strong.issue) return strong;
  if (!strong.boxes.length) return uncertain('unclear');
  // Weak boundaries can reveal a missed pale carton or connect two labels
  // on one package. Check the outer groups before looking for joins inside.
  if (!sameOutlines(strong.boxes, scan(20).boxes)) return uncertain('contrast');
  if (strong.boxes.some(box => !sharpEnough(box, contrast, width))) return uncertain('soft');
  let fronts = strong.boxes.flatMap(box => touchingFronts(box, contrast, data, width) ?? [box]);

  // Tub lids can touch across the top. Only count bodies when both scans
  // find one wide group, then independently see gaps below the shared rim.
  const group = fronts[0];
  const sharedTop = fronts.length === 1 && group.width > group.height * 2;
  if (sharedTop) {
    const fromRow = group.y + Math.ceil(group.height * 0.22);
    fronts = scan(55, fromRow).boxes;
    if (fronts.length < 2 || fronts.some(box => box.y !== fromRow ||
        box.height < 0.72 * group.height)) return uncertain('separation');
    if (!sameOutlines(fronts, scan(20, fromRow).boxes)) return uncertain('contrast');
  }
  if (fronts.length < 2) return uncertain('unclear');
  for (const box of fronts) {
    if (box.width > box.height * 2) return uncertain('separation');
    if (box.joined) continue;
    if (sharedTop) {
      if (!sharpEnough(box, contrast, width)) return uncertain('soft');
      box.bodyOnly = true;
    }
    const issue = checkInterior(box, contrast, data, width);
    if (issue) return uncertain(issue);
  }

  return { boxes: fronts };
}

function sameOutlines(strong, faint) {
  if (faint.length !== strong.length) return false;
  for (const [i, box] of strong.entries()) {
    const other = faint[i];
    if (Math.abs(box.x - other.x) > box.width * 0.2 || Math.abs(box.y - other.y) > box.height * 0.2 ||
        Math.abs(box.width - other.width) > box.width * 0.3 ||
        Math.abs(box.height - other.height) > box.height * 0.3) return false;
  }
  return true;
}

function outlines(contrast, width, height, margin, queue, threshold, fromRow) {
  const mask = new Uint8Array(contrast.length);
  for (let i = fromRow * width; i < mask.length; i++) mask[i] = Number(contrast[i] > threshold);
  const boxes = [];
  for (let seed = 0; seed < mask.length; seed++) {
    if (!mask[seed]) continue;
    let left = width, right = 0, top = height, bottom = 0;
    let size = 0;
    function visit(index) {
      if (!mask[index]) return;
      mask[index] = 0;
      queue[size++] = index;
    }
    visit(seed);
    for (let i = 0; i < size; i++) {
      const pixel = queue[i];
      const x = pixel % width;
      const y = Math.floor(pixel / width);
      left = Math.min(left, x);
      right = Math.max(right, x);
      top = Math.min(top, y);
      bottom = Math.max(bottom, y);
      if (x > 0) visit(pixel - 1);
      if (x + 1 < width) visit(pixel + 1);
      if (y > 0) visit(pixel - width);
      if (y + 1 < height) visit(pixel + width);
    }
    const w = right - left + 1;
    const h = bottom - top + 1;
    if (size < width * height * 0.002) continue;
    if (left <= margin || right >= width - margin - 1 || top < 2 || bottom >= height - 2) {
      return uncertain('edge');
    }
    if (w < h * 0.33) return uncertain('separation');
    if (h < height * 0.15 || w < width * 0.025 || size < w * h * 0.55) return uncertain('unclear');
    boxes.push({ x: left, y: top, width: w, height: h });
  }
  return { boxes: boxes.sort((a, b) => a.x - b.x) };
}

// Aligned light panels suggest where to look for joins. Panels alone
// cannot distinguish a pair of cartons from two labels on one carton.
function touchingFronts({ x, y, width, height }, contrast, data, stride) {
  if (width < height * 0.7) return null;
  const panels = [];
  let run = 0, lightY = 0, lightPixels = 0;
  for (let col = x; col <= x + width; col++) {
    let light = 0, sumY = 0;
    if (col < x + width) {
      for (let row = y; row < y + height; row++) {
        if (contrast[row * stride + col] <= 55) {
          light++;
          sumY += row;
        }
      }
    }
    if (light >= height * 0.16 && light <= height * 0.7) {
      run++;
      lightY += sumY;
      lightPixels += light;
    } else {
      if (run >= height * 0.13) panels.push({ center: col - run / 2, width: run, y: lightY / lightPixels });
      run = lightY = lightPixels = 0;
    }
  }
  if (panels.length < 2) return null;
  const pitch = width / panels.length;
  if (pitch < Math.max(8, height * 0.34) || pitch > height * 1.5) return null;
  if (panels.some((panel, i) =>
      Math.abs(panel.center - (x + pitch * (i + 0.5))) > pitch * 0.18 ||
      Math.abs(panel.width - panels[0].width) > 0.25 * panels[0].width ||
      Math.abs(panel.y - panels[0].y) > height * 0.12)) return null;
  const parts = [];
  let left = x;
  for (const [i, panel] of panels.entries()) {
    const { center } = panel;
    const next = panels[i + 1];
    const right = next ? findJoin(data, contrast, stride, y, height, (center + next.center) / 2, pitch) : x + width;
    if (right === null || Math.abs(right - left - pitch) > pitch * 0.18 ||
        Math.abs(center - (left + right) / 2) > pitch * 0.12) return null;
    parts.push({ x: left, y, width: right - left, height, joined: true, touchesLeft: i > 0 });
    left = right;
  }
  return parts;
}

// Look for a persistent color step or a dark crease between similar faces.
// Require evidence through most of the height, well beyond the label area.
function findJoin(data, contrast, stride, y, height, middle, pitch) {
  const radius = Math.max(2, Math.round(pitch * 0.07));
  const window = Math.round(pitch * 0.12);
  let best = null, bestScore = 0;
  for (let col = Math.round(middle) - window; col <= Math.round(middle) + window; col++) {
    let hits = 0, topHits = 0, bottomHits = 0, score = 0;
    for (let row = y; row < y + height; row++) {
      const index = row * stride + col;
      // A gap below touching lids belongs to the separate tub-body check.
      if (contrast[index - radius] <= 55 || contrast[index + radius - 1] <= 55 || contrast[index] <= 55) continue;
      const pixel = 4 * index;
      let edge = 0;
      for (let c = pixel; c < pixel + 3; c++) {
        const a = data[c - 4 * radius], b = data[c + 4 * (radius - 1)];
        edge = Math.max(edge, Math.abs(a - b), Math.min(a, b) - data[c]);
      }
      if (edge >= 35) {
        hits++;
        if (row - y < height * 0.2) topHits++;
        if (row - y >= height * 0.8) bottomHits++;
      }
      score += edge;
    }
    score /= 1 + 0.08 * Math.abs(col - middle);
    if (hits >= height * 0.75 && Math.min(topHits, bottomHits) >= height * 0.1 && score > bestScore) {
      best = col;
      bestScore = score;
    }
  }
  return best;
}

function sharpEnough({ x, y, width, height }, contrast, stride) {
  let sharpRows = 0;
  for (let row = y; row < y + height; row++) {
    const start = row * stride + x;
    for (let i = start; i < start + width + 2; i++) {
      if (Math.abs(contrast[i] - contrast[i - 2]) > 45) {
        sharpRows++;
        break;
      }
    }
  }
  return sharpRows >= height * 0.5;
}

// Treat unresolved seams or repeated panels as ambiguous.
function checkInterior({ x, y, width, height }, contrast, data, stride) {
  let run = 0, windows = 0;
  const inset = Math.ceil(width * 0.08);
  for (let col = inset; col < width - inset; col++) {
    let light = 0, changes = 0;
    for (let row = y; row < y + height; row++) {
      const pixel = row * stride + x + col;
      if (contrast[pixel] <= 55) light++;
      const a = 4 * (pixel - 1), b = 4 * (pixel + 1);
      if (Math.max(Math.abs(data[a] - data[b]), Math.abs(data[a + 1] - data[b + 1]),
          Math.abs(data[a + 2] - data[b + 2])) > 40) changes++;
    }
    if (changes > height * 0.7) return 'separation';
    run = light >= height * 0.16 ? run + 1 : 0;
    if (run === Math.ceil(width * 0.14)) windows++;
  }
  return windows > 1 ? 'separation' : null;
}

// Group consecutive samples with the same issue. These times are sample
// positions in the original video, not inferred start/end times of damage.
export function reviewSections(samples) {
  const sections = [];
  const anchor = samples.find(sample => !sample.issue);
  let previous;
  for (const { boxes, issue, timeMs } of samples) {
    const problem = issue || (anchor && !stableRow([anchor.boxes, boxes]) ? 'layout' : null);
    if (problem && problem === previous) sections.at(-1).endMs = timeMs;
    else if (problem) sections.push({ issue: problem, startMs: timeMs, endMs: timeMs });
    previous = problem;
  }
  return sections;
}

// Require a stable layout in every sample. On a pan, clipped or changing
// rows need the full sweep review, even if the frame counts happen to match.
export function stableRow(samples) {
  if (samples.length < 2 || samples[0].length < 2) return null;
  const first = samples[0];
  const base = first[0].y + first[0].height;
  for (const boxes of samples) {
    if (boxes.length !== first.length) return null;
    for (const [i, box] of boxes.entries()) {
      const ref = first[i];
      if (i) {
        const gap = box.x - boxes[i - 1].x - boxes[i - 1].width;
        if (box.touchesLeft ? gap !== 0 : gap <= 0) return null;
      }
      if (box.bodyOnly !== ref.bodyOnly || box.joined !== ref.joined || box.touchesLeft !== ref.touchesLeft ||
          Math.abs(box.y + box.height - base) > first[0].height * 0.15 ||
          Math.abs(box.width - first[0].width) > first[0].width * 0.3 ||
          Math.abs(box.height - first[0].height) > first[0].height * 0.3 ||
          Math.abs(box.x - ref.x) > ref.width * 0.45 ||
          Math.abs(box.y - ref.y) > ref.height * 0.15) return null;
    }
  }
  return {
    model: 'local-box-outlines-v3',
    count: first.length,
    reason: first.some(box => box.joined)
      ? 'The labels and vertical edges between touching packages lined up in all ' + samples.length + ' frames. Check the numbered fronts.'
      : first[0].bodyOnly
        ? 'The tops touch. Check the numbered package bodies below them in the first frame.'
        : 'The same separate outlines appeared in all ' + samples.length + ' frames. Check the numbered packages.',
    boxes: first,
  };
}
