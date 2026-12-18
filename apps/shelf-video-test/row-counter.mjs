// Fast path for a full row of separated, high-contrast package fronts.
// Compare against the two margins at each height so a shelf spanning the
// frame disappears. Connected pixels around a label form a single outline.
export function boxesInFrame({ data, width, height }) {
  const mask = new Uint8Array(width * height);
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
      if (Math.max(Math.abs(data[pixel] - background[0]),
                   Math.abs(data[pixel + 1] - background[1]),
                   Math.abs(data[pixel + 2] - background[2])) > 55) {
        mask[row + x] = 1;
      }
    }
  }
  if (mismatches > height * 0.05) return [];

  const queue = new Int32Array(mask.length);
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
    if (left <= margin || right >= width - margin - 1 || top < 2 || bottom >= height - 2 ||
        h < height * 0.15 || w < width * 0.025 || w < h * 0.22 || w > h * 2 ||
        size < w * h * 0.55) return [];
    boxes.push({ x: left, y: top, width: w, height: h });
  }
  return boxes.sort((a, b) => a.x - b.x);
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
      if (Math.abs(box.y + box.height - base) > first[0].height * 0.15 ||
          Math.abs(box.width - first[0].width) > first[0].width * 0.3 ||
          Math.abs(box.height - first[0].height) > first[0].height * 0.3 ||
          Math.abs(box.x - ref.x) > ref.width * 0.45 ||
          Math.abs(box.y - ref.y) > ref.height * 0.15) return null;
    }
  }
  return {
    model: 'local-box-outlines-v1',
    count: first.length,
    reason: 'The same separated box outlines appeared in all ' + samples.length + ' frames. Check the numbered boxes.',
    boxes: first,
  };
}
