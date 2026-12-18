import Foundation

enum WebDashboardHTML {
    static let content: String = #"""
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>AirShare — Local Wi-Fi Transfer</title>
<style>
  :root {
    --bg: #0b1116;
    --surface: #121b22;
    --surface-2: #19252e;
    --border: #243442;
    --text: #e8f0f5;
    --muted: #8fa3b3;
    --accent: #10c77f;
    --accent-dim: rgba(16, 199, 127, 0.14);
    --danger: #ef4444;
    --radius: 14px;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Inter, sans-serif;
    background: var(--bg);
    color: var(--text);
    min-height: 100vh;
    display: flex;
    flex-direction: column;
  }
  header {
    background: var(--surface);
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
  .brand {
    display: flex;
    align-items: center;
    gap: 12px;
  }
  .logo {
    width: 38px; height: 38px;
    border-radius: 10px;
    background: linear-gradient(135deg, #10c77f, #059669);
    display: grid; place-items: center;
    font-weight: 800; color: #052e16; font-size: 18px;
  }
  .brand h1 { font-size: 18px; font-weight: 700; }
  .brand small { color: var(--muted); font-size: 12px; display: block; }
  .device-pills {
    display: flex;
    align-items: center;
    gap: 10px;
    flex-wrap: wrap;
  }
  .pill {
    background: var(--surface-2);
    border: 1px solid var(--border);
    padding: 6px 12px;
    border-radius: 999px;
    font-size: 12px;
    color: var(--muted);
    display: inline-flex;
    align-items: center;
    gap: 6px;
  }
  .dot {
    width: 8px; height: 8px; border-radius: 50%;
    background: var(--accent);
    box-shadow: 0 0 8px var(--accent);
  }
  .layout {
    max-width: 1180px;
    width: 100%;
    margin: 0 auto;
    padding: 22px 20px 40px;
    flex: 1;
  }
  .tabs {
    display: flex;
    gap: 8px;
    margin-bottom: 20px;
    flex-wrap: wrap;
  }
  .tab {
    background: var(--surface);
    border: 1px solid var(--border);
    color: var(--muted);
    padding: 10px 18px;
    border-radius: 10px;
    cursor: pointer;
    font-weight: 600;
    font-size: 14px;
    transition: all .15s;
  }
  .tab:hover { color: var(--text); border-color: #354b5e; }
  .tab.active {
    background: var(--accent-dim);
    border-color: var(--accent);
    color: var(--accent);
  }
  .panel { display: none; }
  .panel.active { display: block; }

  .card {
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: var(--radius);
    padding: 20px;
    margin-bottom: 18px;
  }
  .dropzone {
    border: 2px dashed #2e4354;
    border-radius: var(--radius);
    padding: 34px 20px;
    text-align: center;
    cursor: pointer;
    transition: all .15s;
    background: rgba(25, 37, 46, 0.45);
  }
  .dropzone.dragover {
    border-color: var(--accent);
    background: var(--accent-dim);
  }
  .dropzone h3 { font-size: 16px; margin-bottom: 6px; }
  .dropzone p { color: var(--muted); font-size: 13px; }
  .btn {
    background: var(--accent);
    color: #052e16;
    border: none;
    padding: 9px 16px;
    border-radius: 9px;
    font-weight: 700;
    font-size: 13px;
    cursor: pointer;
    display: inline-flex;
    align-items: center;
    gap: 6px;
    text-decoration: none;
  }
  .btn:hover { filter: brightness(1.08); }
  .btn-secondary {
    background: var(--surface-2);
    color: var(--text);
    border: 1px solid var(--border);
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
    margin-bottom: 14px;
    flex-wrap: wrap;
  }
  input[type="text"], textarea {
    background: var(--surface-2);
    border: 1px solid var(--border);
    color: var(--text);
    border-radius: 9px;
    padding: 9px 12px;
    font-size: 14px;
    outline: none;
  }
  input[type="text"]:focus, textarea:focus { border-color: var(--accent); }
  .file-list {
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .file-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding: 12px 14px;
    background: var(--surface-2);
    border: 1px solid var(--border);
    border-radius: 10px;
  }
  .file-meta { min-width: 0; flex: 1; }
  .file-name {
    font-weight: 600; font-size: 14px;
    white-space: nowrap; overflow: hidden; text-overflow: ellipsis;
  }
  .file-sub { font-size: 12px; color: var(--muted); margin-top: 2px; }
  .file-actions { display: flex; gap: 8px; flex-shrink: 0; }

  .progress-wrap {
    margin-top: 14px;
    display: none;
  }
  .progress-bar {
    height: 8px;
    background: var(--surface-2);
    border-radius: 999px;
    overflow: hidden;
    margin-top: 6px;
  }
  .progress-fill {
    height: 100%;
    width: 0%;
    background: var(--accent);
    transition: width .1s;
  }

  .photo-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(150px, 1fr));
    gap: 12px;
  }
  .photo-card {
    background: var(--surface-2);
    border: 1px solid var(--border);
    border-radius: 10px;
    overflow: hidden;
    position: relative;
    aspect-ratio: 1 / 1;
    cursor: pointer;
  }
  .photo-card img {
    width: 100%; height: 100%; object-fit: cover; display: block;
  }
  .photo-badge {
    position: absolute;
    bottom: 6px; right: 6px;
    background: rgba(0,0,0,0.7);
    color: #fff;
    font-size: 11px;
    padding: 2px 6px;
    border-radius: 6px;
  }
  .photo-dl {
    position: absolute;
    top: 6px; right: 6px;
    background: rgba(11, 17, 22, 0.8);
    color: var(--accent);
    border: 1px solid var(--border);
    border-radius: 7px;
    padding: 4px 8px;
    font-size: 11px;
    font-weight: 700;
    text-decoration: none;
  }

  .grid-2 {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
    gap: 16px;
  }
  .drop-item {
    background: var(--surface-2);
    border: 1px solid var(--border);
    border-radius: 10px;
    padding: 12px;
    margin-top: 10px;
  }
  .drop-item pre {
    white-space: pre-wrap;
    word-break: break-word;
    font-family: inherit;
    font-size: 14px;
    margin-bottom: 8px;
  }
  .empty {
    text-align: center;
    padding: 36px 16px;
    color: var(--muted);
    font-size: 14px;
  }
  .toast {
    position: fixed;
    bottom: 20px; right: 20px;
    background: var(--surface-2);
    border: 1px solid var(--accent);
    color: var(--text);
    padding: 10px 16px;
    border-radius: 10px;
    font-size: 13px;
    display: none;
    z-index: 50;
  }
</style>
</head>
<body>
<header>
  <div class="brand">
    <div class="logo">A</div>
    <div>
      <h1 id="deviceName">iPhone</h1>
      <small id="deviceSub">Connecting to AirShare...</small>
    </div>
  </div>
  <div class="device-pills">
    <span class="pill"><span class="dot"></span> Local Wi-Fi</span>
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
        <p>Or click to choose files from your PC</p>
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
        <h3 style="font-size:16px;">iPhone Shared Files</h3>
        <div style="display:flex;gap:8px;align-items:center;">
          <input id="fileSearch" type="text" placeholder="Search files..." oninput="renderFiles()">
          <button class="btn btn-secondary" onclick="loadFiles()">Refresh</button>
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
          <h3 style="font-size:16px;">iPhone Photo Library</h3>
          <small style="color:var(--muted)">Click download on any photo or video to save to PC</small>
        </div>
        <button class="btn btn-secondary" onclick="loadPhotos(true)">Refresh Photos</button>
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

<div id="toast" class="toast"></div>

<script>
let allFiles = [];
let photoOffset = 0;
let photosLoadedOnce = false;

function showToast(msg) {
  const t = document.getElementById('toast');
  t.textContent = msg;
  t.style.display = 'block';
  clearTimeout(window._toastTimer);
  window._toastTimer = setTimeout(() => t.style.display = 'none', 2800);
}

function switchTab(name, btn) {
  document.querySelectorAll('.tab').forEach(b => b.classList.remove('active'));
  document.querySelectorAll('.panel').forEach(p => p.classList.remove('active'));
  btn.classList.add('active');
  document.getElementById('panel-' + name).classList.add('active');
  if (name === 'photos' && !photosLoadedOnce) {
    loadPhotos(true);
  }
  if (name === 'drop') {
    loadDrops();
  }
}

async function loadInfo() {
  try {
    const res = await fetch('/api/info');
    const data = await res.json();
    document.getElementById('deviceName').textContent = data.deviceName || 'iPhone';
    document.getElementById('deviceSub').textContent = `iOS ${data.systemVersion} • ${data.ip}:${data.port}`;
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
  const list = document.getElementById('fileList');
  const filtered = allFiles.filter(f => f.name.toLowerCase().includes(q));
  if (!filtered.length) {
    list.innerHTML = '<div class="empty">No files yet. Drop files above or add files in the iPhone app.</div>';
    return;
  }
  list.innerHTML = filtered.map(f => `
    <div class="file-row">
      <div class="file-meta">
        <div class="file-name">${escapeHtml(f.name)}</div>
        <div class="file-sub">${escapeHtml(f.sizeFormatted)} • ${escapeHtml(f.modified)}</div>
      </div>
      <div class="file-actions">
        <a class="btn btn-secondary" href="/api/download?name=${encodeURIComponent(f.name)}" download>Download</a>
        <button class="btn btn-danger" onclick="deleteFile('${encodeURIComponent(f.name)}')">Delete</button>
      </div>
    </div>
  `).join('');
}

async function deleteFile(encodedName) {
  const name = decodeURIComponent(encodedName);
  if (!confirm(`Delete "${name}" from iPhone?`)) return;
  const res = await fetch(`/api/files?name=${encodedName}`, { method: 'DELETE' });
  if (res.ok) {
    showToast('Deleted ' + name);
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

async function loadPhotos(reset) {
  const grid = document.getElementById('photoGrid');
  const moreBtn = document.getElementById('loadMorePhotosBtn');
  if (reset) {
    photoOffset = 0;
    grid.innerHTML = '<div class="empty">Loading Photo Library (allow permission on iPhone if prompted)...</div>';
  }
  try {
    const res = await fetch(`/api/photos?offset=${photoOffset}&limit=40`);
    const data = await res.json();
    photosLoadedOnce = true;
    if (data.error) {
      grid.innerHTML = `<div class="empty">${escapeHtml(data.error)}</div>`;
      moreBtn.style.display = 'none';
      return;
    }
    if (reset) grid.innerHTML = '';
    if (!data.items.length && reset) {
      grid.innerHTML = '<div class="empty">No photos found.</div>';
      moreBtn.style.display = 'none';
      return;
    }
    data.items.forEach(item => {
      const card = document.createElement('div');
      card.className = 'photo-card';
      card.innerHTML = `
        <img loading="lazy" src="/api/photo/thumb?id=${encodeURIComponent(item.id)}" alt="photo">
        <a class="photo-dl" href="/api/photo/full?id=${encodeURIComponent(item.id)}" download="${escapeHtml(item.filename)}">Save</a>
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
  el.innerHTML = items.map(d => `
    <div class="drop-item">
      <pre>${escapeHtml(d.text)}</pre>
      <div style="display:flex;justify-content:space-between;align-items:center;font-size:11px;color:var(--muted);">
        <span>${escapeHtml(d.sender)} • ${escapeHtml(d.time)}</span>
        <button class="btn btn-secondary" style="padding:4px 8px;font-size:11px;" onclick="navigator.clipboard.writeText(${JSON.stringify(d.text)});showToast('Copied')">Copy</button>
      </div>
    </div>
  `).join('');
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

function escapeHtml(s) {
  return String(s).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
}

loadInfo();
loadFiles();
setInterval(loadInfo, 10000);
</script>
</body>
</html>
"""#
}
