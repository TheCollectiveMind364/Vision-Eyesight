// Fast path for a full row of separated, high-contrast package fronts.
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
  let strong = scan(55);
  if (strong.issue) return strong;
  if (!strong.boxes.length) return uncertain('unclear');
  let faint = scan(20);
  // Tub lids can touch across the top. Only count bodies when both scans
  // find one wide group, then independently see gaps below the shared rim.
  const group = strong.boxes[0];
  const sharedTop = strong.boxes.length === 1 && group.width > group.height * 2;
  if (sharedTop) {
    if (faint.boxes.length !== 1) return uncertain('contrast');
    const fromRow = group.y + Math.ceil(group.height * 0.22);
    strong = scan(55, fromRow);
    faint = scan(20, fromRow);
    if (strong.boxes.length < 2 || strong.boxes.some(box => box.y !== fromRow ||
        box.height < 0.72 * group.height)) return uncertain('separation');
  }
  if (strong.boxes.length < 2) return uncertain('unclear');
  for (const box of strong.boxes) {
    if (box.width > box.height * 2) return uncertain('separation');
    if (sharedTop) box.bodyOnly = true;
    const issue = checkInterior(box, contrast, data, width);
    if (issue) return uncertain(issue);
  }

  // Weak boundaries can reveal a missed pale carton or connect two labels
  // on the same package. Never promote a weak outline to a counted item.
  if (faint.issue || faint.boxes.length !== strong.boxes.length) return uncertain('contrast');
  for (const [i, box] of strong.boxes.entries()) {
    const other = faint.boxes[i];
    if (Math.abs(box.x - other.x) > box.width * 0.2 || Math.abs(box.y - other.y) > box.height * 0.2 ||
        Math.abs(box.width - other.width) > box.width * 0.3 ||
        Math.abs(box.height - other.height) > box.height * 0.3) return uncertain('contrast');
  }
  return strong;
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

// Test for sharp side edges and possible joins. A pair of label-sized
// windows or a long vertical color seam is a reason to look, never to split.
function checkInterior({ x, y, width, height }, contrast, data, stride) {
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
  if (sharpRows < height * 0.5) return 'soft';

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
      if (i && box.x <= boxes[i - 1].x + boxes[i - 1].width) return null;
      if (box.bodyOnly !== ref.bodyOnly ||
          Math.abs(box.y + box.height - base) > first[0].height * 0.15 ||
          Math.abs(box.width - first[0].width) > first[0].width * 0.3 ||
          Math.abs(box.height - first[0].height) > first[0].height * 0.3 ||
          Math.abs(box.x - ref.x) > ref.width * 0.45 ||
          Math.abs(box.y - ref.y) > ref.height * 0.15) return null;
    }
  }
  return {
    model: 'local-box-outlines-v2',
    count: first.length,
    reason: first[0].bodyOnly
      ? 'The tops touch. Check the numbered package bodies below them in the first frame.'
      : 'The same separate outlines appeared in all ' + samples.length + ' frames. Check the numbered packages.',
    boxes: first,
  };
}
