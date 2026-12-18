import assert from 'node:assert/strict';
import test from 'node:test';
import { boxesInFrame, stableRow } from './row-counter.mjs';

// Independent pixel fixtures. The counter never receives a reference count.
function sample(count, offset = 0, gap = 12, background = 230) {
  const width = 480, height = 180;
  const data = new Uint8ClampedArray(width * height * 4);
  data.fill(background);
  function rectangle(x, y, w, h, value) {
    for (let row = y; row < y + h; row++) {
      data.fill(value, 4 * (row * width + Math.max(0, x)),
        4 * (row * width + Math.min(width, x + w)));
    }
  }
  rectangle(0, 130, width, 18, 100);
  for (let i = 0; i < count; i++) {
    const x = 30 + offset + (36 + gap) * i;
    rectangle(x, 60, 36, 70, 45);
    rectangle(x + 6, 73, 24, 20, background);
  }
  return boxesInFrame({ data, width, height });
}

for (const count of [2, 3, 5, 6, 8]) {
  test('counts ' + count + ' labeled boxes once across eight moving views', () => {
    const samples = Array.from({ length: 8 }, (_, frame) => sample(count, frame * 2));
    const result = stableRow(samples);
    assert.equal(result.count, count);
    assert.equal(result.boxes.length, count);
    assert.deepEqual(result.boxes[0], { x: 30, y: 60, width: 36, height: 70 });
  });
}

test('abstains on empty, indistinct, clipped and touching rows', () => {
  for (const boxes of [sample(0), sample(5, 0, 12, 75), sample(5, -35), sample(5, 0, 0)]) {
    assert.equal(stableRow([boxes, boxes]), null);
  }
});

test('abstains on missing frames, count changes, different rows or large pans', () => {
  const boxes = sample(4);
  assert.equal(stableRow([boxes]), null);
  assert.equal(stableRow([boxes, [], boxes]), null);
  assert.equal(stableRow([boxes, sample(3), boxes]), null);
  assert.equal(stableRow([boxes, sample(4, 45)]), null);
  const uneven = boxes.map((box, i) => i ? box : { ...box, y: box.y - 40 });
  assert.equal(stableRow([uneven, uneven]), null);
});
