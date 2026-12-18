import { inspectFrame, reviewSections, stableRow } from './row-counter.mjs';

const $ = id => document.getElementById(id);
const clip = $('clip');
const preview = $('preview');
const analyze = $('analyze');
const status = $('status');
let current;
let previewURL;
let exportURL;
let macRequest;

const database = new Promise((resolve, reject) => {
  const request = indexedDB.open('shelf-video-test', 1);
  request.onupgradeneeded = () => request.result.createObjectStore('trials', { keyPath: 'id' });
  request.onsuccess = () => resolve(request.result);
  request.onerror = () => reject(request.error);
});
database.catch(() => {});

async function save(trial) {
  const db = await database;
  return new Promise((resolve, reject) => {
    const transaction = db.transaction('trials', 'readwrite');
    transaction.oncomplete = resolve;
    transaction.onabort = () => reject(transaction.error);
    transaction.objectStore('trials').put(trial);
  });
}

function ready(target, event, start) {
  return new Promise((resolve, reject) => {
    function finish(error) {
      clearTimeout(timer);
      target.removeEventListener(event, success);
      target.removeEventListener('error', failure);
      if (error) reject(error);
      else resolve();
    }
    const success = () => finish();
    const failure = () => finish(new Error('Safari could not read this video. Record a new short clip.'));
    const timer = setTimeout(failure, 12000);
    target.addEventListener(event, success);
    target.addEventListener('error', failure);
    start();
  });
}

async function framesFromClip() {
  if (preview.error) throw new Error('Safari could not read this video. Record a new short clip.');
  if (preview.readyState < 1) await ready(preview, 'loadedmetadata', () => {});
  if (!Number.isFinite(preview.duration) || preview.duration <= 0 || preview.duration > 30) {
    throw new Error('Choose a playable video up to 30 seconds long.');
  }
  preview.pause();
  const canvas = document.createElement('canvas');
  const scale = Math.min(1, 960 / Math.max(preview.videoWidth, preview.videoHeight));
  canvas.width = Math.round(preview.videoWidth * scale);
  canvas.height = Math.round(preview.videoHeight * scale);
  const context = canvas.getContext('2d', { willReadFrequently: true });
  const frames = [];
  const samples = [];
  let firstFrame;
  for (const fraction of [0.025, 0.16, 0.30, 0.44, 0.58, 0.72, 0.86, 0.975]) {
    const position = preview.duration * fraction;
    if (Math.abs(preview.currentTime - position) > 0.001) {
      await ready(preview, 'seeked', () => { preview.currentTime = position; });
    }
    if (preview.readyState < 2) await ready(preview, 'loadeddata', () => {});
    context.drawImage(preview, 0, 0, canvas.width, canvas.height);
    const pixels = context.getImageData(0, 0, canvas.width, canvas.height);
    firstFrame ??= pixels;
    samples.push({ ...inspectFrame(pixels), timeMs: Math.round(position * 1000) });
    frames.push(canvas.toDataURL('image/jpeg', 0.8).split(',')[1]);
  }
  const result = stableRow(samples.map(sample => sample.boxes));
  if (!result) return { frames, review: reviewSections(samples) };
  result.frame = { width: canvas.width, height: canvas.height, sampleIndex: 0, samplesChecked: samples.length };

  // Mark the exact frame the coordinates refer to, after sampling is complete.
  context.putImageData(firstFrame, 0, 0);
  const unit = Math.max(1, canvas.width / 360);
  context.lineWidth = 2 * unit;
  context.strokeStyle = '#0d4737';
  context.font = 'bold ' + 14 * unit + 'px system-ui';
  context.textAlign = 'center';
  context.textBaseline = 'middle';
  result.boxes.forEach(({ x, y, width, height }, index) => {
    context.strokeRect(x, y, width, height);
    const center = x + width / 2;
    const top = Math.max(0, y - 22 * unit);
    context.fillStyle = context.strokeStyle;
    context.fillRect(center - 11 * unit, top, 22 * unit, 22 * unit);
    context.fillStyle = 'white';
    context.fillText(String(index + 1), center, top + 11 * unit);
  });
  return { result, outlinePreview: canvas.toDataURL('image/jpeg', 0.9) };
}

async function estimateOnMac(frames, signal) {
  status.textContent = 'Checking eight frames on the Mac…';
  let response;
  try {
    response = await fetch('/estimate', {
      method: 'POST',
      signal,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ frames }),
    });
  } catch {
    throw new Error('Cannot reach the Mac. Keep the whole row in view for on-device counting.');
  }
  const result = await response.json();
  if (!response.ok) throw new Error(result.error || 'Could not estimate this row.');
  return result;
}

function showClip(file) {
  if (previewURL) URL.revokeObjectURL(previewURL);
  previewURL = URL.createObjectURL(file);
  preview.src = previewURL;
  preview.hidden = false;
}

const reviewLabels = {
  edge: 'Check the ends of the row',
  soft: 'Check for blur',
  contrast: 'Check for faint packages or labels',
  separation: 'Check for touching or split packages',
  unclear: 'Check which packages are visible',
  layout: 'Check where the view changed',
};

function showReview(sections = []) {
  const list = $('moments');
  list.replaceChildren();
  $('review').hidden = !sections.length;
  for (const { issue, startMs, endMs } of sections) {
    const jump = document.createElement('button');
    jump.type = 'button';
    const time = ms => (ms / 1000).toFixed(2).replace(/0$/, '');
    const range = startMs === endMs ? time(startMs) : time(startMs) + '–' + time(endMs);
    jump.textContent = range + ' s · ' + (reviewLabels[issue] || 'Check the row');
    jump.addEventListener('click', () => {
      preview.pause();
      preview.currentTime = startMs / 1000;
      preview.scrollIntoView({ block: 'center' });
    });
    list.append(jump);
  }
}

function showComparison() {
  const last = current.attempts.at(-1);
  showReview(last.review);
  $('results').hidden = false;
  $('estimate').textContent = last.count === null ? 'Needs review · no estimate' : 'Estimated visible packages · ' + last.count;
  $('reason').textContent = last.reason;
  $('mac-warning').hidden = !last.review?.length || last.count === null;
  $('evidence').hidden = !current.outlinePreview;
  if (current.outlinePreview) $('evidence').src = current.outlinePreview;
  else $('evidence').removeAttribute('src');
  $('review-help').hidden = last.count !== null;
  $('actual').value = current.actual ?? '';
  $('difference').textContent = '';
  $('export').hidden = true;
  if (current.actual === null) return;
  const delta = last.count === null ? null : last.count - current.actual;
  $('difference').textContent = delta === null ? 'No estimate to compare with the actual count.' :
    delta === 0 ? 'Exact match.' :
    'Estimate was ' + Math.abs(delta) + (delta > 0 ? ' over.' : ' under.');
  if (exportURL) URL.revokeObjectURL(exportURL);
  const { video, outlinePreview, ...report } = current;
  exportURL = URL.createObjectURL(new Blob([JSON.stringify({ ...report, delta }, null, 2)], { type: 'application/json' }));
  $('export').href = exportURL;
  $('export').download = 'shelf-test-' + current.id + '.json';
  $('export').hidden = false;
}

clip.addEventListener('change', async () => {
  const file = clip.files[0];
  if (!file) return;
  if (file.size > 120 * 1024 * 1024) {
    status.textContent = 'Choose a shorter clip under 120 MB.';
    return;
  }
  clip.disabled = true;
  analyze.disabled = true;
  $('results').hidden = true;
  showReview();
  current = { id: Date.now().toString(36) + '-' + Math.random().toString(36).slice(2),
    recordedAt: new Date().toISOString(), video: file, attempts: [], actual: null };
  showClip(file);
  status.textContent = 'Saving clip…';
  try {
    await save(current);
    status.textContent = 'Clip saved on this iPhone.';
  } catch {
    status.textContent = 'Browser storage is unavailable. Keep this page open to finish the test.';
  } finally {
    clip.disabled = false;
    analyze.disabled = false;
  }
});

$('skip-mac').addEventListener('click', () => macRequest?.abort());

analyze.addEventListener('click', async () => {
  analyze.disabled = true;
  clip.disabled = true;
  $('results').hidden = true;
  showReview();
  status.textContent = 'Checking package outlines on this device…';
  try {
    const sample = await framesFromClip();
    let result = sample.result;
    if (!result) {
      showReview(sample.review);
      macRequest = new AbortController();
      $('skip-mac').hidden = false;
      try {
        result = await estimateOnMac(sample.frames, macRequest.signal);
      } catch (error) {
        if (macRequest.signal.aborted) {
          result = { count: null, model: null, reason: 'Mac estimate skipped. Enter your count below.' };
        } else {
          if (current.attempts.length) throw error;
          result = { count: null, model: null, reason: error.message };
        }
      } finally {
        macRequest = undefined;
        $('skip-mac').hidden = true;
      }
      result.review = sample.review;
    }
    current.outlinePreview = sample.outlinePreview;
    current.attempts.push({ ...result, analyzedAt: new Date().toISOString() });
    status.textContent = '';
    showComparison();
    try { await save(current); } catch { status.textContent = 'Estimate is available on this page. Browser storage is unavailable.'; }
  } catch (error) {
    status.textContent = error.message;
    if (current.attempts.length) showComparison();
  } finally {
    analyze.disabled = false;
    clip.disabled = false;
  }
});

$('compare').addEventListener('submit', async event => {
  event.preventDefault();
  if (!$('actual').reportValidity()) return;
  current.actual = $('actual').valueAsNumber;
  const savedTrial = current;
  showComparison();
  try {
    await save(savedTrial);
    if (current === savedTrial) status.textContent = 'Comparison saved on this iPhone.';
  } catch {
    if (current === savedTrial) status.textContent = 'Browser storage is unavailable. Download the result to keep a copy.';
  }
});

(async function restore() {
  clip.disabled = true;
  try {
    const db = await database;
    const cursor = db.transaction('trials').objectStore('trials').openCursor(null, 'prev');
    const latest = await new Promise((resolve, reject) => {
      cursor.onsuccess = () => resolve(cursor.result?.value);
      cursor.onerror = () => reject(cursor.error);
    });
    if (latest) {
      current = latest;
      showClip(current.video);
      analyze.disabled = false;
      if (current.attempts.length) showComparison();
    }
  } catch {
    status.textContent = 'Browser storage is unavailable. Keep this page open to finish the test.';
  } finally {
    clip.disabled = false;
  }
})();
