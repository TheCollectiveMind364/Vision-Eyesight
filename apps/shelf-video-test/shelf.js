const $ = id => document.getElementById(id);
const clip = $('clip');
const preview = $('preview');
const analyze = $('analyze');
const status = $('status');
let current;
let previewURL;
let exportURL;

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
  const context = canvas.getContext('2d');
  const frames = [];
  for (const fraction of [0.025, 0.16, 0.30, 0.44, 0.58, 0.72, 0.86, 0.975]) {
    const position = preview.duration * fraction;
    if (Math.abs(preview.currentTime - position) > 0.001) {
      await ready(preview, 'seeked', () => { preview.currentTime = position; });
    }
    if (preview.readyState < 2) await ready(preview, 'loadeddata', () => {});
    context.drawImage(preview, 0, 0, canvas.width, canvas.height);
    frames.push(canvas.toDataURL('image/jpeg', 0.8).split(',')[1]);
  }
  return frames;
}

function showClip(file) {
  if (previewURL) URL.revokeObjectURL(previewURL);
  previewURL = URL.createObjectURL(file);
  preview.src = previewURL;
  preview.hidden = false;
}

function showComparison() {
  const last = current.attempts.at(-1);
  $('results').hidden = false;
  $('estimate').textContent = last.count === null ? 'Needs review · no estimate' : 'Estimated visible packages · ' + last.count;
  $('reason').textContent = last.reason;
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
  const { video, ...report } = current;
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

analyze.addEventListener('click', async () => {
  analyze.disabled = true;
  clip.disabled = true;
  $('results').hidden = true;
  status.textContent = 'Reading frames and estimating the row…';
  try {
    const response = await fetch('/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ frames: await framesFromClip() }),
    });
    const result = await response.json();
    if (!response.ok) throw new Error(result.error || 'Could not estimate this row.');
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
