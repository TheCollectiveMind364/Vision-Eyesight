import assert from 'node:assert/strict';
import test from 'node:test';
import { boxesInFrame, inspectFrame, reviewSections, stableRow } from './row-counter.mjs';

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

function scene(draw) {
  const width = 360, height = 180;
  const data = new Uint8ClampedArray(width * height * 4).fill(235);
  draw((x, y, w, h, shade) => {
    for (let row = y; row < y + h; row++) {
      data.fill(shade, 4 * (row * width + x), 4 * (row * width + x + w));
    }
  });
  return inspectFrame({ data, width, height });
}

test('distinguishes touching lids from fully joined fronts', () => {
  for (const count of [3, 4, 5]) {
    const samples = Array.from({ length: 8 }, (_, shift) => scene(rect => {
      for (let i = 0; i < count; i++) {
        const x = 16 + 62 * i + shift;
        rect(x, 50, 62, 9, 40);
        rect(x + 5, 59, 52, 65, 80);
        rect(x + 15, 75, 32, 16, 235);
      }
    }).boxes);
    const result = stableRow(samples);
    assert.equal(result.count, count);
    assert.ok(result.boxes.every(box => box.bodyOnly && box.y > 59));
    assert.equal(stableRow([samples[0], sample(count)]), null);
  }
  assert.equal(scene(rect => rect(20, 50, 300, 74, 60)).issue, 'separation');
});

test('flags matching pairs with repeated labels and a strong seam without labels', () => {
  for (const sameColor of [true, false]) {
    const result = scene(rect => {
      for (let i = 0; i < 6; i++) {
        const x = 20 + i * 42 + Math.floor(i / 2) * 15;
        rect(x, 45, 42, 80, sameColor || i % 2 ? 40 : 140);
        if (sameColor) rect(x + 8, 66, 26, 24, 235);
      }
    });
    assert.equal(result.issue, 'separation');
    assert.deepEqual(result.boxes, []);
  }
});

function touchingSample(count, { drift = 0, group = count, join = 'color', missing = -1 } = {}) {
  return scene(rect => {
    for (let i = 0; i < count; i++) {
      const x = 17 + drift + i * 38 + Math.floor(i / group) * 17;
      const fill = join === 'color' && i % 2 ? 48 : 118;
      rect(x, 53, 38, 68, fill);
      if (i % group && join === 'crease') rect(x - 1, 53, 2, 68, 30);
      if (i % group && join === 'print') rect(x - 1, 66, 2, 55, 30);
      if (i === missing) continue;
      rect(x + 8, 72, 22, 25, 235);
      rect(x + 12, 79, 14, 3, fill);
    }
  }).boxes;
}

for (const count of [2, 5, 6, 7, 8]) {
  test('counts ' + count + ' touching fronts once and marks each visible join', () => {
    const samples = Array.from({ length: 8 }, (_, drift) => touchingSample(count, { drift }));
    const result = stableRow(samples);
    assert.equal(result.count, count);
    assert.match(result.reason, /touching/);
    for (const [i, box] of result.boxes.entries()) {
      assert.equal(box.touchesLeft, i > 0);
      assert.equal(box.x, 17 + 38 * i);
      assert.equal(box.width, 38);
    }
  });
}

test('recognizes grouped pairs, a free-standing end box, and matching cartons with creases', () => {
  for (const options of [{ group: 2 }, { group: 5 }, { join: 'crease' }]) {
    const samples = Array.from({ length: 8 }, (_, drift) => touchingSample(6, { ...options, drift }));
    assert.equal(stableRow(samples).count, 6);
  }
});

test('does not use label count alone or a printed line ending below the top', () => {
  for (const options of [{ join: 'none' }, { join: 'print' }, { missing: 3 }]) {
    const boxes = touchingSample(6, options);
    assert.equal(stableRow([boxes, boxes]), null);
  }
  const doubleLabel = touchingSample(2, { join: 'none' });
  assert.equal(stableRow([doubleLabel, doubleLabel]), null);
});

test('requires the same joins in every sample and rejects overlapping outlines', () => {
  const boxes = touchingSample(6);
  const separate = boxes.map(({ x, y, width, height }, i) => ({ x: x + i, y, width, height }));
  const overlap = boxes.map((box, i) => i === 2 ? { ...box, x: box.x - 1 } : box);
  for (const middle of [separate, overlap, touchingSample(5), touchingSample(6, { join: 'none' })]) {
    assert.equal(stableRow([boxes, middle, boxes]), null);
  }
});

test('rejects a missed pale box and two apparent labels per pale box', () => {
  const missing = scene(rect => {
    for (let i = 0; i < 5; i++) rect(24 + i * 56, 60, 38, 64, i === 2 ? 205 : 60);
  });
  const doubled = scene(rect => {
    for (const x of [20, 120, 220]) {
      rect(x, 40, 80, 85, 205);
      rect(x + 6, 50, 28, 52, 50);
      rect(x + 46, 50, 28, 52, 50);
    }
  });
  for (const result of [missing, doubled]) {
    assert.equal(result.issue, 'contrast');
    assert.deepEqual(result.boxes, []);
  }
});

test('distinguishes soft horizontal transitions from a cut-off end', () => {
  const soft = scene(rect => {
    for (const x of [30, 110, 190]) {
      for (let i = 0; i < 12; i++) rect(x + i, 60, 64 - i * 2, 70, 220 - 14 * i);
    }
  });
  assert.equal(soft.issue, 'soft');
  assert.equal(scene(rect => rect(0, 60, 40, 70, 55)).issue, 'edge');
});

test('preserves times and groups only adjacent samples with the same issue', () => {
  const clear = { boxes: sample(4) };
  const soft = { boxes: [], issue: 'soft' };
  const edge = { boxes: [], issue: 'edge' };
  const shifted = { boxes: sample(4, 40) };
  const samples = [clear, soft, soft, clear, soft, edge, shifted, clear]
    .map((frame, index) => ({ ...frame, timeMs: 125 + index * 500 }));
  assert.deepEqual(reviewSections(samples), [
    { issue: 'soft', startMs: 625, endMs: 1125 },
    { issue: 'soft', startMs: 2125, endMs: 2125 },
    { issue: 'edge', startMs: 2625, endMs: 2625 },
    { issue: 'layout', startMs: 3125, endMs: 3125 },
  ]);
});
