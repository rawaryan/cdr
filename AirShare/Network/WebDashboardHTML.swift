import Foundation

enum WebDashboardHTML {
    static let content: String = #"""
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>AirTransfer — Local Wi-Fi</title>
<style>
  :root {
    --bg: #070b10;
    --surface: rgba(17, 25, 34, 0.88);
    --surface-solid: #111922;
    --surface-2: #18232f;
    --border: rgba(255, 255, 255, 0.08);
    --text: #eef4f8;
    --muted: #8ea2b4;
    --accent: #10d484;
    --accent-2: #06b6d4;
    --accent-dim: rgba(16, 212, 132, 0.14);
    --danger: #ef4444;
    --radius: 16px;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", "Segoe UI", Roboto, Inter, sans-serif;
    background: radial-gradient(circle at top right, rgba(16, 212, 132, 0.09), transparent 40%),
                radial-gradient(circle at bottom left, rgba(6, 182, 212, 0.07), transparent 40%),
                var(--bg);
    color: var(--text);
    min-height: 100vh;
    display: flex;
    flex-direction: column;
  }
  header {
    background: rgba(11, 17, 24, 0.85);
    backdrop-filter: blur(18px);
    -webkit-backdrop-filter: blur(18px);
    border-bottom: 1px solid var(--border);
    padding: 14px 24px;
    display: flex;
    align-items: center;
    justify-content: space-between;
    flex-wrap: wrap;
    gap: 12px;
    position: sticky;
    top: 0;
    z-index: 20;
  }
  .brand { display: flex; align-items: center; gap: 13px; }
  .logo {
    width: 42px; height: 42px; border-radius: 12px;
    background: linear-gradient(135deg, var(--accent), var(--accent-2));
    display: grid; place-items: center;
    font-weight: 900; color: #032014; font-size: 17px;
    box-shadow: 0 6px 22px rgba(16, 212, 132, 0.28);
    letter-spacing: -0.5px;
  }
  .brand-title {
    display: flex; align-items: center; gap: 8px;
  }
  .brand h1 {
    font-size: 19px; font-weight: 800; letter-spacing: -0.3px;
    background: linear-gradient(90deg, #ffffff, #a7f3d0);
    -webkit-background-clip: text;
    -webkit-text-fill-color: transparent;
  }
  .brand-badge {
    font-size: 10px; font-weight: 700; text-transform: uppercase;
    padding: 2px 7px; border-radius: 6px;
    background: var(--accent-dim); color: var(--accent);
    border: 1px solid rgba(16, 212, 132, 0.35);
  }
  .brand small { color: var(--muted); font-size: 12px; display: block; margin-top: 2px; }
  .device-pills { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; }
  .pill {
    background: var(--surface-2);
    border: 1px solid var(--border);
    padding: 6px 12px;
    border-radius: 999px;
    font-size: 12px;
    color: var(--muted);
    display: inline-flex; align-items: center; gap: 6px;
  }
  .dot {
    width: 8px; height: 8px; border-radius: 50%;
    background: var(--accent);
    box-shadow: 0 0 10px var(--accent);
  }
  .dot.off { background: #f59e0b; box-shadow: 0 0 8px #f59e0b; }

  .layout {
    max-width: 1200px;
    width: 100%;
    margin: 0 auto;
    padding: 22px 20px 44px;
    flex: 1;
  }
  .tabs { display: flex; gap: 8px; margin-bottom: 20px; flex-wrap: wrap; }
  .tab {
    background: var(--surface);
    border: 1px solid var(--border);
    color: var(--muted);
    padding: 10px 18px;
    border-radius: 11px;
    cursor: pointer;
    font-weight: 600;
    font-size: 14px;
    transition: all .15s ease;
  }
  .tab:hover { color: var(--text); border-color: rgba(255,255,255,0.18); }
  .tab.active {
    background: var(--accent-dim);
    border-color: var(--accent);
    color: var(--accent);
  }
  .panel { display: none; }
  .panel.active { display: block; }

  .card {
    background: var(--surface);
    backdrop-filter: blur(14px);
    border: 1px solid var(--border);
    border-radius: var(--radius);
    padding: 20px;
    margin-bottom: 18px;
  }
  .dropzone {
    border: 2px dashed rgba(255,255,255,0.15);
    border-radius: 14px;
    padding: 30px 20px;
    text-align: center;
    cursor: pointer;
    transition: all .15s ease;
    background: rgba(24, 35, 47, 0.45);
  }
  .dropzone:hover, .dropzone.dragover {
    border-color: var(--accent);
    background: var(--accent-dim);
  }
  .dropzone h3 { font-size: 16px; margin-bottom: 6px; }
  .dropzone p { color: var(--muted); font-size: 13px; }

  .btn {
    background: linear-gradient(135deg, var(--accent), #0bbd74);
    color: #032014;
    border: none;
    padding: 8px 15px;
    border-radius: 9px;
    font-weight: 700;
    font-size: 13px;
    cursor: pointer;
    display: inline-flex; align-items: center; gap: 6px;
    text-decoration: none;
    transition: all .15s ease;
  }
  .btn:hover { filter: brightness(1.08); }
  .btn:active { transform: scale(0.97); }
  .btn-secondary {
    background: var(--surface-2);
    color: var(--text);
    border: 1px solid var(--border);
  }
  .btn-copied {
    background: rgba(16, 212, 132, 0.22) !important;
    color: #34d399 !important;
    border: 1px solid var(--accent) !important;
  }
  .btn-danger {
    background: rgba(239, 68, 68, 0.14);
    color: #fca5a5;
    border: 1px solid rgba(239, 68, 68, 0.35);
  }

  .toolbar {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 12px;
    margin-bottom: 16px;
    flex-wrap: wrap;
  }
  input[type="text"], select, textarea {
    background: var(--surface-2);
    border: 1px solid var(--border);
    color: var(--text);
    border-radius: 9px;
    padding: 9px 12px;
    font-size: 13px;
    outline: none;
  }
  input[type="text"]:focus, select:focus, textarea:focus { border-color: var(--accent); }

  .cat-bar {
    display: flex;
    gap: 8px;
    flex-wrap: wrap;
    margin-bottom: 14px;
    align-items: center;
  }
  .cat-pill {
    background: var(--surface-2);
    border: 1px solid var(--border);
    color: var(--muted);
    padding: 6px 13px;
    border-radius: 999px;
    font-size: 12px;
    font-weight: 600;
    cursor: pointer;
    transition: all .15s;
  }
  .cat-pill.active {
    background: var(--accent-dim);
    border-color: var(--accent);
    color: var(--accent);
  }

  .file-list { display: flex; flex-direction: column; gap: 9px; }
  .file-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 14px;
    padding: 12px 14px;
    background: var(--surface-2);
    border: 1px solid var(--border);
    border-radius: 12px;
    transition: border-color .15s;
  }
  .file-row:hover { border-color: rgba(255,255,255,0.18); }
  .file-left { display: flex; align-items: center; gap: 12px; min-width: 0; flex: 1; }
  .file-badge {
    width: 44px; height: 44px; border-radius: 10px;
    display: grid; place-items: center;
    font-size: 11px; font-weight: 800; letter-spacing: 0.4px;
    flex-shrink: 0; overflow: hidden;
    background: rgba(255,255,255,0.06);
    color: var(--text);
    border: 1px solid var(--border);
  }
  .file-badge img { width: 100%; height: 100%; object-fit: cover; }
  .cat-image { background: rgba(16, 212, 132, 0.16); color: #34d399; }
  .cat-video { background: rgba(168, 85, 247, 0.18); color: #c084fc; }
  .cat-audio { background: rgba(236, 72, 153, 0.18); color: #f472b6; }
  .cat-pdf { background: rgba(239, 68, 68, 0.18); color: #f87171; }
  .cat-archive { background: rgba(245, 158, 11, 0.18); color: #fbbf24; }
  .cat-code { background: rgba(6, 182, 212, 0.18); color: #22d3ee; }
  .cat-doc { background: rgba(59, 130, 246, 0.18); color: #60a5fa; }

  .file-meta { min-width: 0; flex: 1; }
  .file-name {
    font-weight: 600; font-size: 14px;
    white-space: nowrap; overflow: hidden; text-overflow: ellipsis;
  }
  .file-sub { font-size: 12px; color: var(--muted); margin-top: 3px; }
  .file-actions { display: flex; gap: 8px; flex-shrink: 0; flex-wrap: wrap; }

  .progress-wrap { margin-top: 14px; display: none; }
  .progress-bar {
    height: 8px; background: var(--surface-2);
    border-radius: 999px; overflow: hidden; margin-top: 6px;
  }
  .progress-fill {
    height: 100%; width: 0%;
    background: linear-gradient(90deg, var(--accent), var(--accent-2));
    transition: width .08s linear;
  }

  .photo-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(156px, 1fr));
    gap: 12px;
  }
  .photo-card {
    background: var(--surface-2);
    border: 1px solid var(--border);
    border-radius: 12px;
    overflow: hidden;
    position: relative;
    aspect-ratio: 1 / 1;
  }
  .photo-card img { width: 100%; height: 100%; object-fit: cover; display: block; }
  .photo-badge {
    position: absolute; bottom: 8px; left: 8px;
    background: rgba(0,0,0,0.75); color: #fff;
    font-size: 11px; padding: 3px 7px; border-radius: 6px;
  }
  .photo-dl {
    position: absolute; top: 8px; right: 8px;
    background: rgba(11, 17, 22, 0.85); color: var(--accent);
    border: 1px solid var(--border);
    border-radius: 8px; padding: 4px 9px;
    font-size: 11px; font-weight: 700; text-decoration: none;
  }

  .grid-2 { display: grid; grid-template-columns: repeat(auto-fit, minmax(300px, 1fr)); gap: 16px; }
  .drop-item {
    background: var(--surface-2); border: 1px solid var(--border);
    border-radius: 10px; padding: 12px; margin-top: 10px;
  }
  .drop-item pre {
    white-space: pre-wrap; word-break: break-word;
    font-family: inherit; font-size: 14px; margin-bottom: 8px;
  }
  .empty { text-align: center; padding: 38px 16px; color: var(--muted); font-size: 14px; }
  .toast {
    position: fixed; bottom: 22px; right: 22px;
    background: var(--surface-solid);
    border: 1px solid var(--accent);
    color: var(--text);
    padding: 10px 16px; border-radius: 10px;
    font-size: 13px; display: none; z-index: 60;
    box-shadow: 0 12px 30px rgba(0,0,0,0.4);
  }
  .modal-bg {
    position: fixed; inset: 0;
    background: rgba(0,0,0,0.78);
    backdrop-filter: blur(8px);
    display: none; align-items: center; justify-content: center;
    padding: 20px; z-index: 50;
  }
  .modal-box {
    background: var(--surface-solid);
    border: 1px solid var(--border);
    border-radius: 16px;
    max-width: 900px; width: 100%; max-height: 88vh;
    display: flex; flex-direction: column; overflow: hidden;
  }
  .modal-head {
    padding: 14px 18px;
    border-bottom: 1px solid var(--border);
    display: flex; justify-content: space-between; align-items: center; gap: 12px;
  }
  .modal-body {
    padding: 16px; overflow: auto;
    display: grid; place-items: center;
  }
  .modal-body img, .modal-body video { max-width: 100%; max-height: 70vh; border-radius: 10px; }
  .modal-body iframe { width: 100%; height: 68vh; border: none; border-radius: 8px; background: #fff; }
</style>
</head>
<body>
<header>
  <div class="brand">
    <div class="logo">AT</div>
    <div>
      <div class="brand-title">
        <h1>AirTransfer</h1>
        <span class="brand-badge">Wi-Fi</span>
      </div>
      <small id="deviceSub">Connecting to iPhone...</small>
    </div>
  </div>
  <div class="device-pills">
    <span class="pill"><span id="liveDot" class="dot"></span> <span id="liveLabel">Live Sync</span></span>
    <span class="pill" id="batteryPill">Battery: --</span>
    <span class="pill" id="storagePill">Free: --</span>
  </div>
</header>

<div class="layout">
  <div class="tabs">
    <button class="tab active" onclick="switchTab('files', this)">Files</button>
    <button class="tab" onclick="switchTab('photos', this)">Photos &amp; Videos</button>
    <button class="tab" onclick="switchTab('drop', this)">Clipboard &amp; Drop</button>
  </div>

  <!-- FILES PANEL -->
  <div id="panel-files" class="panel active">
    <div class="card">
      <div id="dropzone" class="dropzone" onclick="document.getElementById('fileInput').click()">
        <h3>Drop files here to send to iPhone</h3>
        <p>Zero-lag streaming upload &bull; Click or drag multiple files</p>
        <input id="fileInput" type="file" multiple style="display:none" onchange="handleFiles(this.files)">
      </div>
      <div id="progressWrap" class="progress-wrap">
        <div style="display:flex;justify-content:space-between;font-size:12px;color:var(--muted);">
          <span id="uploadLabel">Uploading...</span>
          <span id="uploadPct">0%</span>
        </div>
        <div class="progress-bar"><div id="progressFill" class="progress-fill"></div></div>
      </div>
    </div>

    <div class="card">
      <div class="toolbar">
        <div>
          <h3 style="font-size:16px;">Shared Files <span id="fileCount" style="color:var(--muted);font-weight:500;font-size:13px;"></span></h3>
          <small style="color:var(--muted)">Files here are copies in AirTransfer storage (deleting them will not delete your iPhone Photos)</small>
        </div>
        <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
          <input id="fileSearch" type="text" placeholder="Search files..." oninput="renderFiles()">
          <select id="fileSort" onchange="renderFiles()">
            <option value="newest">Newest First</option>
            <option value="name">Name (A-Z)</option>
            <option value="size">Largest First</option>
          </select>
          <button class="btn btn-secondary" onclick="loadFiles()">Refresh</button>
          <button class="btn btn-danger" onclick="cleanAllFiles()">Clean All</button>
        </div>
      </div>
      <div id="fileList" class="file-list">
        <div class="empty">Loading files...</div>
      </div>
    </div>
  </div>

  <!-- PHOTOS PANEL -->
  <div id="panel-photos" class="panel">
    <div class="card">
      <div class="toolbar">
        <div>
          <h3 style="font-size:16px;">iPhone Photo Library <span id="photoTotal" style="color:var(--muted);font-weight:500;font-size:13px;"></span></h3>
          <small style="color:var(--muted)">Browse by album or category and save full-resolution originals</small>
        </div>
        <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
          <select id="albumSelect" onchange="onAlbumChange()">
            <option value="all">All Albums</option>
          </select>
          <button class="btn btn-secondary" onclick="loadPhotos(true)">Refresh</button>
        </div>
      </div>

      <div class="cat-bar">
        <button class="cat-pill active" onclick="setPhotoCategory('all', this)">All</button>
        <button class="cat-pill" onclick="setPhotoCategory('photos', this)">Photos</button>
        <button class="cat-pill" onclick="setPhotoCategory('videos', this)">Videos</button>
      </div>

      <div id="photoGrid" class="photo-grid">
        <div class="empty">Click Photos tab to load library...</div>
      </div>
      <div style="text-align:center;margin-top:16px;">
        <button id="loadMorePhotosBtn" class="btn btn-secondary" style="display:none" onclick="loadPhotos(false)">Load More</button>
      </div>
    </div>
  </div>

  <!-- CLIPBOARD & DROP PANEL -->
  <div id="panel-drop" class="panel">
    <div class="grid-2">
      <div class="card">
        <h3 style="font-size:16px;margin-bottom:10px;">iPhone Clipboard Sync</h3>
        <textarea id="clipText" rows="5" style="width:100%;margin-bottom:10px;" placeholder="Type or paste text to send to iPhone clipboard..."></textarea>
        <div style="display:flex;gap:8px;flex-wrap:wrap;">
          <button class="btn" onclick="sendClipboard()">Send to iPhone Clipboard</button>
          <button class="btn btn-secondary" onclick="readClipboard()">Read iPhone Clipboard</button>
        </div>
      </div>

      <div class="card">
        <h3 style="font-size:16px;margin-bottom:10px;">Quick Text / Link Drop</h3>
        <textarea id="dropText" rows="3" style="width:100%;margin-bottom:10px;" placeholder="Send a link or note to iPhone..."></textarea>
        <button class="btn" onclick="sendDrop()">Send Drop</button>
        <div id="dropsList" style="margin-top:14px;"></div>
      </div>
    </div>
  </div>
</div>

<!-- PREVIEW MODAL -->
<div id="previewModal" class="modal-bg" onclick="if(event.target===this) closePreview()">
  <div class="modal-box">
    <div class="modal-head">
      <strong id="previewTitle" style="font-size:14px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;">Preview</strong>
      <div style="display:flex;gap:8px;">
        <a id="previewDownload" class="btn" href="#">Download</a>
        <button class="btn btn-secondary" onclick="closePreview()">Close</button>
      </div>
    </div>
    <div id="previewBody" class="modal-body"></div>
  </div>
</div>

<div id="toast" class="toast"></div>

<script>
let allFiles = [];
let photoOffset = 0;
let photosLoadedOnce = false;
let albumsLoadedOnce = false;
let currentAlbumId = 'all';
let currentPhotoCategory = 'all';

function showToast(msg) {
  const t = document.getElementById('toast');
  t.textContent = msg;
  t.style.display = 'block';
  clearTimeout(window._toastTimer);
  window._toastTimer = setTimeout(() => t.style.display = 'none', 2600);
}

function copyText(text, btn) {
  const done = () => {
    if (btn) {
      const orig = btn.dataset.orig || btn.textContent;
      btn.dataset.orig = orig;
      btn.textContent = '✓ Copied!';
      btn.classList.add('btn-copied');
      clearTimeout(btn._copyTimer);
      btn._copyTimer = setTimeout(() => {
        btn.textContent = orig;
        btn.classList.remove('btn-copied');
      }, 1800);
    }
    showToast('Copied to clipboard');
  };

  if (navigator.clipboard && window.isSecureContext) {
    navigator.clipboard.writeText(text).then(done).catch(() => fallbackCopy(text, done));
  } else {
    fallbackCopy(text, done);
  }
}

function fallbackCopy(text, onSuccess) {
  const ta = document.createElement('textarea');
  ta.value = text;
  ta.style.position = 'fixed';
  ta.style.left = '-9999px';
  ta.style.top = '0';
  document.body.appendChild(ta);
  ta.focus();
  ta.select();
  try {
    document.execCommand('copy');
    onSuccess();
  } catch (e) {
    showToast('Copy failed');
  }
  document.body.removeChild(ta);
}

function switchTab(name, btn) {
  document.querySelectorAll('.tab').forEach(b => b.classList.remove('active'));
  document.querySelectorAll('.panel').forEach(p => p.classList.remove('active'));
  btn.classList.add('active');
  document.getElementById('panel-' + name).classList.add('active');
  if (name === 'photos') {
    if (!albumsLoadedOnce) loadAlbums();
    if (!photosLoadedOnce) loadPhotos(true);
  }
  if (name === 'drop') loadDrops();
}

async function loadInfo() {
  try {
    const res = await fetch('/api/info');
    if (!res.ok) return;
    const data = await res.json();
    document.getElementById('deviceSub').textContent = `${data.deviceName || 'iPhone'} • iOS ${data.systemVersion} • ${data.ip}:${data.port}`;
    document.getElementById('batteryPill').textContent = `Battery: ${data.batteryPercent}%`;
    document.getElementById('storagePill').textContent = `Free: ${data.freeStorage}`;
  } catch (e) {}
}

async function loadFiles() {
  const list = document.getElementById('fileList');
  try {
    const res = await fetch('/api/files');
    allFiles = await res.json();
    renderFiles();
  } catch (e) {
    list.innerHTML = '<div class="empty">Failed to load files.</div>';
  }
}

function renderFiles() {
  const q = (document.getElementById('fileSearch').value || '').toLowerCase();
  const sortMode = document.getElementById('fileSort').value;
  const list = document.getElementById('fileList');

  let filtered = allFiles.filter(f => f.name.toLowerCase().includes(q));
  if (sortMode === 'name') {
    filtered.sort((a, b) => a.name.localeCompare(b.name));
  } else if (sortMode === 'size') {
    filtered.sort((a, b) => b.sizeBytes - a.sizeBytes);
  } else {
    filtered.sort((a, b) => (b.modifiedTimestamp || 0) - (a.modifiedTimestamp || 0));
  }

  document.getElementById('fileCount').textContent = `(${filtered.length})`;
  if (!filtered.length) {
    list.innerHTML = '<div class="empty">No files yet. Drop files above or add files on your iPhone.</div>';
    return;
  }

  list.innerHTML = filtered.map(f => {
    const cat = f.category || 'file';
    const label = (f.ext || cat).toUpperCase().slice(0, 4);
    const enc = encodeURIComponent(f.name);
    const fileUrl = `/files/${enc}`;
    const canPreview = ['image', 'video', 'audio', 'pdf'].includes(cat);
    const badgeHtml = cat === 'image'
      ? `<div class="file-badge cat-image"><img loading="lazy" src="${fileUrl}?inline=1" alt=""></div>`
      : `<div class="file-badge cat-${cat}">${escapeHtml(label)}</div>`;

    return `
      <div class="file-row">
        <div class="file-left">
          ${badgeHtml}
          <div class="file-meta">
            <div class="file-name" title="${escapeHtml(f.name)}">${escapeHtml(f.name)}</div>
            <div class="file-sub">${escapeHtml(f.sizeFormatted)} &bull; ${escapeHtml(f.modified)}</div>
          </div>
        </div>
        <div class="file-actions">
          ${canPreview ? `<button class="btn btn-secondary" onclick="openPreview('${enc}', '${cat}')">Preview</button>` : ''}
          <a class="btn" href="${fileUrl}">Download</a>
          <button class="btn btn-danger" onclick="deleteFile('${enc}')">Delete</button>
        </div>
      </div>
    `;
  }).join('');
}

function openPreview(encodedName, category) {
  const name = decodeURIComponent(encodedName);
  const url = `/files/${encodedName}?inline=1`;
  document.getElementById('previewTitle').textContent = name;
  const dl = document.getElementById('previewDownload');
  dl.href = `/files/${encodedName}`;

  const body = document.getElementById('previewBody');
  if (category === 'image') {
    body.innerHTML = `<img src="${url}" alt="${escapeHtml(name)}">`;
  } else if (category === 'video') {
    body.innerHTML = `<video src="${url}" controls autoplay></video>`;
  } else if (category === 'audio') {
    body.innerHTML = `<audio src="${url}" controls autoplay style="width:100%"></audio>`;
  } else if (category === 'pdf') {
    body.innerHTML = `<iframe src="${url}"></iframe>`;
  }
  document.getElementById('previewModal').style.display = 'flex';
}

function closePreview() {
  document.getElementById('previewModal').style.display = 'none';
  document.getElementById('previewBody').innerHTML = '';
}

async function deleteFile(encodedName) {
  const name = decodeURIComponent(encodedName);
  if (!confirm(`Delete "${name}" from AirTransfer? (Your original iPhone Photos will not be deleted.)`)) return;
  const res = await fetch(`/api/files?name=${encodedName}`, { method: 'DELETE' });
  if (res.ok) {
    showToast('Deleted ' + name);
    loadFiles();
  }
}

async function cleanAllFiles() {
  if (!allFiles.length) return;
  if (!confirm(`Remove all ${allFiles.length} shared file(s) from AirTransfer storage? Your original iPhone Photos will remain safe.`)) return;
  const res = await fetch('/api/files/all', { method: 'DELETE' });
  if (res.ok) {
    showToast('Cleaned all shared files');
    loadFiles();
  }
}

const dz = document.getElementById('dropzone');
dz.addEventListener('dragover', e => { e.preventDefault(); dz.classList.add('dragover'); });
dz.addEventListener('dragleave', () => dz.classList.remove('dragover'));
dz.addEventListener('drop', e => {
  e.preventDefault();
  dz.classList.remove('dragover');
  if (e.dataTransfer.files.length) handleFiles(e.dataTransfer.files);
});

async function handleFiles(fileList) {
  const wrap = document.getElementById('progressWrap');
  const fill = document.getElementById('progressFill');
  const label = document.getElementById('uploadLabel');
  const pct = document.getElementById('uploadPct');
  wrap.style.display = 'block';

  for (let i = 0; i < fileList.length; i++) {
    const file = fileList[i];
    label.textContent = `Uploading (${i+1}/${fileList.length}): ${file.name}`;
    await uploadSingleFile(file, p => {
      fill.style.width = p + '%';
      pct.textContent = p + '%';
    });
  }
  wrap.style.display = 'none';
  fill.style.width = '0%';
  showToast(`Uploaded ${fileList.length} file(s) to iPhone`);
  loadFiles();
}

function uploadSingleFile(file, onProgress) {
  return new Promise((resolve, reject) => {
    const xhr = new XMLHttpRequest();
    xhr.open('POST', `/api/upload?name=${encodeURIComponent(file.name)}`);
    xhr.upload.onprogress = e => {
      if (e.lengthComputable) onProgress(Math.round((e.loaded / e.total) * 100));
    };
    xhr.onload = () => resolve();
    xhr.onerror = () => reject();
    xhr.send(file);
  });
}

async function loadAlbums() {
  try {
    const res = await fetch('/api/albums');
    const albums = await res.json();
    if (!Array.isArray(albums)) return;
    albumsLoadedOnce = true;
    const sel = document.getElementById('albumSelect');
    sel.innerHTML = '<option value="all">All Albums</option>' + albums.map(a =>
      `<option value="${escapeHtml(a.id)}">${escapeHtml(a.title)} (${a.count})</option>`
    ).join('');
  } catch (e) {}
}

function onAlbumChange() {
  currentAlbumId = document.getElementById('albumSelect').value;
  loadPhotos(true);
}

function setPhotoCategory(cat, btn) {
  currentPhotoCategory = cat;
  document.querySelectorAll('.cat-pill').forEach(p => p.classList.remove('active'));
  btn.classList.add('active');
  loadPhotos(true);
}

async function loadPhotos(reset) {
  const grid = document.getElementById('photoGrid');
  const moreBtn = document.getElementById('loadMorePhotosBtn');
  if (reset) {
    photoOffset = 0;
    grid.innerHTML = '<div class="empty">Loading Photo Library (allow permission on iPhone if prompted)...</div>';
  }
  try {
    const url = `/api/photos?offset=${photoOffset}&limit=40&albumId=${encodeURIComponent(currentAlbumId)}&category=${encodeURIComponent(currentPhotoCategory)}`;
    const res = await fetch(url);
    const data = await res.json();
    photosLoadedOnce = true;
    if (data.error) {
      grid.innerHTML = `<div class="empty">${escapeHtml(data.error)}</div>`;
      moreBtn.style.display = 'none';
      return;
    }
    document.getElementById('photoTotal').textContent = `(${data.totalCount || 0})`;
    if (reset) grid.innerHTML = '';
    if (!data.items.length && reset) {
      grid.innerHTML = '<div class="empty">No photos or videos in this album/category.</div>';
      moreBtn.style.display = 'none';
      return;
    }
    data.items.forEach(item => {
      const card = document.createElement('div');
      card.className = 'photo-card';
      const dlUrl = `/photo/${encodeURIComponent(item.id)}/${encodeURIComponent(item.filename)}`;
      card.innerHTML = `
        <img loading="lazy" src="/api/photo/thumb?id=${encodeURIComponent(item.id)}" alt="${escapeHtml(item.filename)}">
        <a class="photo-dl" href="${dlUrl}">Save</a>
        ${item.isVideo ? `<span class="photo-badge">VIDEO ${escapeHtml(item.duration)}</span>` : ''}
      `;
      grid.appendChild(card);
    });
    photoOffset += data.items.length;
    moreBtn.style.display = data.hasMore ? 'inline-flex' : 'none';
  } catch (e) {
    grid.innerHTML = '<div class="empty">Failed to load photos.</div>';
  }
}

async function readClipboard() {
  const res = await fetch('/api/clipboard');
  const data = await res.json();
  document.getElementById('clipText').value = data.text || '';
  showToast('Read iPhone clipboard');
}

async function sendClipboard() {
  const text = document.getElementById('clipText').value;
  await fetch('/api/clipboard', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ text })
  });
  showToast('Sent to iPhone clipboard');
}

async function loadDrops() {
  const res = await fetch('/api/drops');
  const items = await res.json();
  const el = document.getElementById('dropsList');
  if (!items.length) {
    el.innerHTML = '<div class="empty">No drops yet.</div>';
    return;
  }
  el.innerHTML = items.map((d, idx) => `
    <div class="drop-item">
      <pre id="drop-text-${idx}">${escapeHtml(d.text)}</pre>
      <div style="display:flex;justify-content:space-between;align-items:center;font-size:11px;color:var(--muted);">
        <span>${escapeHtml(d.sender)} &bull; ${escapeHtml(d.time)}</span>
        <button class="btn btn-secondary" style="padding:5px 10px;font-size:11px;" onclick="copyDrop(${idx}, this)">Copy</button>
      </div>
    </div>
  `).join('');
}

function copyDrop(idx, btn) {
  const el = document.getElementById('drop-text-' + idx);
  if (el) copyText(el.textContent, btn);
}

async function sendDrop() {
  const box = document.getElementById('dropText');
  const text = box.value.trim();
  if (!text) return;
  await fetch('/api/drops', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ text, sender: 'PC Browser' })
  });
  box.value = '';
  showToast('Drop sent to iPhone');
  loadDrops();
}

function connectSSE() {
  const dot = document.getElementById('liveDot');
  const label = document.getElementById('liveLabel');
  const es = new EventSource('/api/events');
  es.addEventListener('connected', () => {
    dot.classList.remove('off');
    label.textContent = 'Live Sync';
  });
  es.addEventListener('files', () => loadFiles());
  es.addEventListener('drops', () => loadDrops());
  es.onerror = () => {
    dot.classList.add('off');
    label.textContent = 'Reconnecting...';
  };
}

function escapeHtml(s) {
  return String(s).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
}

loadInfo();
loadFiles();
connectSSE();
setInterval(loadInfo, 10000);
</script>
</body>
</html>
"""#
}
