import Foundation

enum WebDashboardHTML {
    static var content: String {
        template.replacingOccurrences(of: "{{LOGO_DATA_URI}}", with: RocketLogoAsset.dataURI)
    }

    private static let template: String = #"""
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>AirTransfer — Local Wi-Fi</title>
<link rel="icon" type="image/png" href="{{LOGO_DATA_URI}}">
<style>
  :root {
    --bg: #070b10;
    --surface: rgba(16, 22, 30, 0.72);
    --surface-solid: #111822;
    --surface-2: rgba(26, 36, 48, 0.76);
    --border: rgba(255, 255, 255, 0.14);
    --text: #f3f7fa;
    --muted: #b0c0cf;
    --accent: #10d484;
    --accent-2: #06b6d4;
    --accent-dim: rgba(16, 212, 132, 0.18);
    --danger: #ef4444;
    --radius: 18px;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", "SF Pro Text", "Segoe UI", Roboto, Inter, sans-serif;
    background: radial-gradient(circle at top right, rgba(16, 212, 132, 0.14), transparent 45%),
                radial-gradient(circle at bottom left, rgba(6, 182, 212, 0.12), transparent 45%),
                var(--bg);
    color: var(--text);
    min-height: 100vh;
    display: flex;
    flex-direction: column;
    position: relative;
    overflow-x: hidden;
    -webkit-font-smoothing: antialiased;
  }
  .bg-layer {
    position: fixed;
    inset: 0;
    background-size: cover;
    background-position: center;
    opacity: 0;
    transition: opacity 1.5s ease-in-out;
    z-index: -2;
    pointer-events: none;
  }
  .bg-layer.visible { opacity: 0.74; }
  .bg-scrim {
    position: fixed;
    inset: 0;
    background: linear-gradient(180deg, rgba(7, 11, 16, 0.28) 0%, rgba(7, 11, 16, 0.56) 100%);
    z-index: -1;
    pointer-events: none;
  }

  header {
    background: rgba(12, 18, 26, 0.68);
    backdrop-filter: blur(26px) saturate(170%);
    -webkit-backdrop-filter: blur(26px) saturate(170%);
    border-bottom: 1px solid var(--border);
    padding: 12px 24px;
    display: flex;
    align-items: center;
    justify-content: space-between;
    flex-wrap: wrap;
    gap: 12px;
    position: sticky;
    top: 0;
    z-index: 20;
  }
  .brand { display: flex; align-items: center; gap: 12px; }
  .logo-wrap {
    width: 42px; height: 42px; border-radius: 12px;
    background: #ffffff;
    display: grid; place-items: center;
    box-shadow: 0 6px 20px rgba(0, 0, 0, 0.28);
    flex-shrink: 0;
    padding: 6px;
  }
  .logo-wrap img { width: 100%; height: 100%; object-fit: contain; }
  .brand-title { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; }
  .brand h1 {
    font-size: 19px; font-weight: 700; letter-spacing: -0.35px; color: #ffffff;
  }
  .brand-badge {
    font-size: 11px; font-weight: 700;
    padding: 2px 8px; border-radius: 999px;
    background: var(--accent-dim); color: var(--accent);
    border: 1px solid rgba(16, 212, 132, 0.38);
  }
  .brand small { color: var(--muted); font-size: 12px; display: block; margin-top: 2px; }

  .device-pills { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; }
  .pill {
    background: rgba(255, 255, 255, 0.08);
    backdrop-filter: blur(12px);
    border: 1px solid var(--border);
    padding: 6px 12px;
    border-radius: 999px;
    font-size: 12px;
    font-weight: 500;
    color: var(--text);
    display: inline-flex; align-items: center; gap: 6px;
  }
  .pill-wifi {
    background: rgba(16, 212, 132, 0.16);
    border-color: rgba(16, 212, 132, 0.36);
    color: #a7f3d0;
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
    padding: 22px 18px 48px;
    flex: 1;
  }
  .tabs {
    display: inline-flex;
    gap: 6px;
    margin-bottom: 18px;
    flex-wrap: wrap;
    background: rgba(16, 22, 30, 0.68);
    backdrop-filter: blur(20px);
    padding: 5px;
    border-radius: 14px;
    border: 1px solid var(--border);
  }
  .tab {
    background: transparent;
    border: none;
    color: var(--muted);
    padding: 9px 16px;
    border-radius: 10px;
    cursor: pointer;
    font-weight: 600;
    font-size: 13.5px;
    transition: all .15s ease;
  }
  .tab:hover { color: #ffffff; }
  .tab.active {
    background: rgba(255, 255, 255, 0.14);
    color: #ffffff;
    box-shadow: 0 2px 10px rgba(0, 0, 0, 0.25);
  }
  .panel { display: none; }
  .panel.active { display: block; }

  .card {
    background: var(--surface);
    backdrop-filter: blur(24px) saturate(160%);
    -webkit-backdrop-filter: blur(24px) saturate(160%);
    border: 1px solid var(--border);
    border-radius: var(--radius);
    padding: 20px;
    margin-bottom: 16px;
    box-shadow: 0 14px 36px rgba(0, 0, 0, 0.26);
  }
  .dropzone {
    border: 2px dashed rgba(255,255,255,0.22);
    border-radius: 14px;
    padding: 28px 18px;
    text-align: center;
    cursor: pointer;
    transition: all .15s ease;
    background: rgba(255, 255, 255, 0.04);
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
    padding: 8px 14px;
    border-radius: 10px;
    font-weight: 700;
    font-size: 13px;
    cursor: pointer;
    display: inline-flex; align-items: center; justify-content: center; gap: 6px;
    text-decoration: none;
    transition: all .15s ease;
  }
  .btn:hover { filter: brightness(1.08); }
  .btn:active { transform: scale(0.97); }
  .btn-secondary {
    background: rgba(255, 255, 255, 0.10);
    color: #ffffff;
    border: 1px solid var(--border);
  }
  .btn-copied {
    background: rgba(16, 212, 132, 0.24) !important;
    color: #6ee7b7 !important;
    border: 1px solid var(--accent) !important;
  }
  .btn-danger {
    background: rgba(239, 68, 68, 0.18);
    color: #fecaca;
    border: 1px solid rgba(239, 68, 68, 0.40);
  }

  .toolbar {
    display: flex; justify-content: space-between; align-items: center;
    gap: 12px; margin-bottom: 14px; flex-wrap: wrap;
  }
  input[type="text"], input[type="email"], select, textarea {
    background: rgba(12, 18, 26, 0.65);
    border: 1px solid var(--border);
    color: var(--text);
    border-radius: 10px;
    padding: 9px 12px;
    font-size: 13px;
    outline: none;
  }
  input:focus, select:focus, textarea:focus { border-color: var(--accent); }

  .cat-bar { display: flex; gap: 8px; flex-wrap: wrap; margin-bottom: 14px; align-items: center; }
  .cat-pill {
    background: rgba(255, 255, 255, 0.08); border: 1px solid var(--border); color: var(--muted);
    padding: 6px 14px; border-radius: 999px; font-size: 12px; font-weight: 600; cursor: pointer;
  }
  .cat-pill.active { background: var(--accent-dim); border-color: var(--accent); color: var(--accent); }

  .file-list { display: flex; flex-direction: column; gap: 9px; }
  .file-row {
    display: flex; align-items: center; justify-content: space-between; gap: 14px;
    padding: 12px 14px; background: var(--surface-2);
    border: 1px solid var(--border); border-radius: 12px;
  }
  .file-left { display: flex; align-items: center; gap: 12px; min-width: 0; flex: 1; }
  .file-badge {
    width: 44px; height: 44px; border-radius: 10px;
    display: grid; place-items: center; font-size: 11px; font-weight: 800;
    flex-shrink: 0; overflow: hidden; background: rgba(255,255,255,0.08);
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
  .file-name { font-weight: 600; font-size: 14px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .file-sub { font-size: 12px; color: var(--muted); margin-top: 3px; }
  .file-actions { display: flex; gap: 8px; flex-shrink: 0; flex-wrap: wrap; }

  .progress-wrap { margin-top: 12px; display: none; }
  .progress-bar { height: 8px; background: rgba(255,255,255,0.1); border-radius: 999px; overflow: hidden; margin-top: 6px; }
  .progress-fill {
    height: 100%; width: 0%;
    background: linear-gradient(90deg, var(--accent), var(--accent-2));
    transition: width .12s linear;
  }

  .photo-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(156px, 1fr)); gap: 12px; }
  .photo-card {
    background: var(--surface-2); border: 1px solid var(--border); border-radius: 13px;
    overflow: hidden; position: relative; aspect-ratio: 1 / 1; cursor: pointer;
    transition: transform .15s ease;
  }
  .photo-card:hover { transform: translateY(-2px); }
  .photo-card img { width: 100%; height: 100%; object-fit: cover; display: block; }
  .photo-badge {
    position: absolute; bottom: 8px; left: 8px; background: rgba(0,0,0,0.75);
    color: #fff; font-size: 11px; padding: 3px 7px; border-radius: 6px;
  }
  .photo-actions {
    position: absolute; top: 8px; right: 8px; display: flex; gap: 5px;
  }
  .photo-pill {
    background: rgba(11, 17, 22, 0.85); color: #fff;
    border: 1px solid var(--border); border-radius: 8px;
    padding: 4px 8px; font-size: 11px; font-weight: 700; text-decoration: none;
    cursor: pointer;
  }
  .photo-pill.save { color: var(--accent); }

  .grid-2 { display: grid; grid-template-columns: repeat(auto-fit, minmax(280px, 1fr)); gap: 16px; }
  .drop-item {
    background: var(--surface-2); border: 1px solid var(--border);
    border-radius: 10px; padding: 12px; margin-top: 10px;
  }
  .drop-item pre { white-space: pre-wrap; word-break: break-word; font-family: inherit; font-size: 14px; margin-bottom: 8px; }

  .contact-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 12px; }
  .contact-card {
    background: var(--surface-2); border: 1px solid var(--border);
    border-radius: 13px; padding: 14px; display: flex; flex-direction: column; gap: 6px;
  }
  .contact-name { font-weight: 700; font-size: 15px; }
  .contact-detail { font-size: 12px; color: var(--muted); word-break: break-all; }

  .about-hero {
    display: flex; align-items: center; gap: 18px; flex-wrap: wrap; margin-bottom: 18px;
  }
  .about-logo {
    width: 72px; height: 72px; border-radius: 18px; background: #ffffff;
    padding: 12px; display: grid; place-items: center;
    box-shadow: 0 10px 28px rgba(0, 0, 0, 0.3);
  }
  .about-logo img { width: 100%; height: 100%; object-fit: contain; }
  .about-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 12px; margin-top: 16px; }
  .about-tile {
    background: rgba(255,255,255,0.05); border: 1px solid var(--border);
    border-radius: 12px; padding: 14px;
  }
  .about-tile h4 { font-size: 14px; margin-bottom: 4px; color: #fff; }
  .about-tile p { font-size: 12.5px; color: var(--muted); line-height: 1.5; }

  .empty { text-align: center; padding: 36px 16px; color: var(--muted); font-size: 14px; }
  .toast {
    position: fixed; bottom: 20px; right: 20px; background: var(--surface-solid);
    border: 1px solid var(--accent); color: var(--text); padding: 10px 16px;
    border-radius: 10px; font-size: 13px; display: none; z-index: 60;
    box-shadow: 0 12px 30px rgba(0,0,0,0.4);
  }
  .modal-bg {
    position: fixed; inset: 0; background: rgba(0,0,0,0.82); backdrop-filter: blur(10px);
    display: none; align-items: center; justify-content: center; padding: 16px; z-index: 50;
  }
  .modal-box {
    background: var(--surface-solid); border: 1px solid var(--border); border-radius: 18px;
    max-width: 900px; width: 100%; max-height: 90vh; display: flex; flex-direction: column; overflow: hidden;
  }
  .modal-head {
    padding: 14px 18px; border-bottom: 1px solid var(--border);
    display: flex; justify-content: space-between; align-items: center; gap: 12px;
  }
  .modal-body { padding: 16px; overflow: auto; }
  .modal-body img, .modal-body video { max-width: 100%; max-height: 72vh; border-radius: 10px; display: block; margin: auto; }
  .modal-body iframe { width: 100%; height: 68vh; border: none; border-radius: 8px; background: #fff; }
  .form-stack { display: flex; flex-direction: column; gap: 10px; }

  @media (max-width: 720px) {
    header { padding: 12px 14px; }
    .layout { padding: 14px 12px 36px; }
    .tabs { width: 100%; justify-content: space-between; }
    .tab { flex: 1; text-align: center; padding: 8px 10px; font-size: 12.5px; }
    .file-row { flex-direction: column; align-items: stretch; }
    .file-actions { justify-content: flex-end; }
    .toolbar > div { width: 100%; }
    .photo-grid { grid-template-columns: repeat(auto-fill, minmax(112px, 1fr)); gap: 8px; }
  }
</style>
</head>
<body>
<div id="bgA" class="bg-layer"></div>
<div id="bgB" class="bg-layer"></div>
<div class="bg-scrim"></div>

<header>
  <div class="brand">
    <div class="logo-wrap">
      <img src="{{LOGO_DATA_URI}}" alt="AirTransfer">
    </div>
    <div>
      <div class="brand-title">
        <h1>AirTransfer</h1>
        <span class="brand-badge" id="appVerBadge">v1.2.0</span>
      </div>
      <small id="deviceSub">Connecting to iPhone...</small>
    </div>
  </div>
  <div class="device-pills">
    <span class="pill pill-wifi">
      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
        <path d="M5 12.55a11 11 0 0 1 14.08 0"/><path d="M1.42 9a16 16 0 0 1 21.16 0"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><line x1="12" y1="20" x2="12.01" y2="20"/>
      </svg>
      Local Wi-Fi Mode
    </span>
    <span class="pill"><span id="liveDot" class="dot"></span> <span id="liveLabel">Live Sync</span></span>
    <span class="pill" id="batteryPill">Battery: --</span>
    <span class="pill" id="storagePill">Free: --</span>
  </div>
</header>

<div class="layout">
  <div class="tabs">
    <button class="tab active" onclick="switchTab('files', this)">Files</button>
    <button class="tab" onclick="switchTab('photos', this)">Photos &amp; Videos</button>
    <button class="tab" onclick="switchTab('contacts', this)">Contacts</button>
    <button class="tab" onclick="switchTab('drop', this)">Clipboard &amp; Drop</button>
    <button class="tab" onclick="switchTab('about', this)">About</button>
  </div>

  <!-- FILES PANEL -->
  <div id="panel-files" class="panel active">
    <div class="card">
      <div id="dropzone" class="dropzone" onclick="document.getElementById('fileInput').click()">
        <h3>Drop files here to send to iPhone</h3>
        <p id="saveFolderHint">Zero-lag streaming upload &bull; Click or drag multiple files</p>
        <input id="fileInput" type="file" multiple style="display:none" onchange="handleFiles(this.files)">
      </div>
      <div id="progressWrap" class="progress-wrap">
        <div style="display:flex;justify-content:space-between;font-size:12px;color:var(--muted);">
          <span id="uploadLabel">Working...</span>
          <span id="uploadPct">0%</span>
        </div>
        <div class="progress-bar"><div id="progressFill" class="progress-fill"></div></div>
      </div>
    </div>

    <div class="card">
      <div class="toolbar">
        <div>
          <h3 style="font-size:16px;">Shared Files <span id="fileCount" style="color:var(--muted);font-weight:500;font-size:13px;"></span></h3>
          <small style="color:var(--muted)">Stored in On My iPhone &rarr; AirTransfer (deleting here will not delete your iPhone Photos)</small>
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
      <div id="cleanProgressWrap" class="progress-wrap" style="margin-bottom:12px;">
        <div style="display:flex;justify-content:space-between;font-size:12px;color:#fecaca;">
          <span>Cleaning files...</span>
          <span id="cleanPct">0%</span>
        </div>
        <div class="progress-bar"><div id="cleanFill" class="progress-fill" style="background:var(--danger)"></div></div>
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
          <small style="color:var(--muted)">Click any photo or video to preview, or tap Save for full resolution</small>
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

  <!-- CONTACTS PANEL -->
  <div id="panel-contacts" class="panel">
    <div class="card">
      <div class="toolbar">
        <div>
          <h3 style="font-size:16px;">iPhone Contacts <span id="contactCount" style="color:var(--muted);font-weight:500;font-size:13px;"></span></h3>
          <small style="color:var(--muted)">View, add, edit, or delete iPhone contacts over Wi-Fi</small>
        </div>
        <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
          <input id="contactSearch" type="text" placeholder="Search contacts..." oninput="renderContacts()">
          <button class="btn" onclick="openContactModal()">+ Add Contact</button>
          <button class="btn btn-secondary" onclick="loadContacts()">Refresh</button>
        </div>
      </div>
      <div id="contactGrid" class="contact-grid">
        <div class="empty">Click Contacts tab to load iPhone contacts...</div>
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

  <!-- ABOUT PANEL -->
  <div id="panel-about" class="panel">
    <div class="card">
      <div class="about-hero">
        <div class="about-logo">
          <img src="{{LOGO_DATA_URI}}" alt="AirTransfer">
        </div>
        <div>
          <h2 style="font-size:22px;font-weight:800;letter-spacing:-0.4px;">AirTransfer</h2>
          <p style="color:var(--muted);font-size:14px;margin-top:3px;">Developed by <strong style="color:#fff;">Bearfly Company</strong></p>
          <div style="margin-top:10px;">
            <a class="btn" href="https://airtransfer.in" target="_blank" rel="noopener">Visit airtransfer.in</a>
          </div>
        </div>
      </div>
      <p style="color:var(--muted);font-size:14px;line-height:1.6;">
        AirTransfer is a private, high-speed local Wi-Fi bridge built by Bearfly Company. Share files, browse iPhone Photo albums, manage contacts, and sync your clipboard directly with any desktop or mobile browser — with zero cloud uploads, zero cables, and complete privacy on your own network.
      </p>
      <div class="about-grid">
        <div class="about-tile">
          <h4>Zero-Lag Local Wi-Fi</h4>
          <p>Transfers happen directly between your iPhone and PC over your local router at full Wi-Fi speed.</p>
        </div>
        <div class="about-tile">
          <h4>Private &amp; Secure</h4>
          <p>Protected by optional Username/Password and Crypto Token links so only authorized devices connect.</p>
        </div>
        <div class="about-tile">
          <h4>Bearfly Company</h4>
          <p>Official product website: <a href="https://airtransfer.in" target="_blank" rel="noopener" style="color:var(--accent);text-decoration:none;">airtransfer.in</a></p>
        </div>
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

<!-- CONTACT MODAL -->
<div id="contactModal" class="modal-bg" onclick="if(event.target===this) closeContactModal()">
  <div class="modal-box" style="max-width:460px;">
    <div class="modal-head">
      <strong id="contactModalTitle">Add Contact</strong>
      <button class="btn btn-secondary" onclick="closeContactModal()">Close</button>
    </div>
    <div class="modal-body">
      <div class="form-stack">
        <input id="cId" type="hidden">
        <input id="cGiven" type="text" placeholder="First Name">
        <input id="cFamily" type="text" placeholder="Last Name">
        <input id="cPhone" type="text" placeholder="Phone Number">
        <input id="cEmail" type="email" placeholder="Email">
        <input id="cOrg" type="text" placeholder="Company / Organization">
        <button class="btn" onclick="saveContact()">Save Contact</button>
      </div>
    </div>
  </div>
</div>

<div id="toast" class="toast"></div>

<script>
let allFiles = [];
let allContacts = [];
let photoOffset = 0;
let photosLoadedOnce = false;
let albumsLoadedOnce = false;
let contactsLoadedOnce = false;
let currentAlbumId = 'all';
let currentPhotoCategory = 'all';

const unsplashUrls = [
  'https://images.unsplash.com/photo-1518709268805-4e9042af9f23?auto=format&fit=crop&w=1800&q=80',
  'https://images.unsplash.com/photo-1451187580459-43490279c0fa?auto=format&fit=crop&w=1800&q=80',
  'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=1800&q=80',
  'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&w=1800&q=80',
  'https://images.unsplash.com/photo-1534796636912-3b95b3ab5986?auto=format&fit=crop&w=1800&q=80',
  'https://images.unsplash.com/photo-1519681393784-d120267933ba?auto=format&fit=crop&w=1800&q=80'
];
let bgIdx = 0;
let activeBg = 'bgA';

function rotateBackground() {
  if (!navigator.onLine) return;
  const url = unsplashUrls[bgIdx % unsplashUrls.length];
  bgIdx++;
  const img = new Image();
  img.onload = () => {
    const nextId = activeBg === 'bgA' ? 'bgB' : 'bgA';
    const nextEl = document.getElementById(nextId);
    const currEl = document.getElementById(activeBg);
    nextEl.style.backgroundImage = `url("${url}")`;
    nextEl.classList.add('visible');
    currEl.classList.remove('visible');
    activeBg = nextId;
  };
  img.src = url;
}
rotateBackground();
setInterval(rotateBackground, 22000);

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
  document.body.appendChild(ta);
  ta.focus();
  ta.select();
  try {
    document.execCommand('copy');
    onSuccess();
  } catch (e) { showToast('Copy failed'); }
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
  if (name === 'contacts' && !contactsLoadedOnce) loadContacts();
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
    if (data.appVersion) document.getElementById('appVerBadge').textContent = 'v' + data.appVersion;
    if (data.defaultSaveFolder) {
      document.getElementById('saveFolderHint').textContent = `Saving uploads to folder: ${data.defaultSaveFolder}`;
    }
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
  if (sortMode === 'name') filtered.sort((a, b) => a.name.localeCompare(b.name));
  else if (sortMode === 'size') filtered.sort((a, b) => b.sizeBytes - a.sizeBytes);
  else filtered.sort((a, b) => (b.modifiedTimestamp || 0) - (a.modifiedTimestamp || 0));

  document.getElementById('fileCount').textContent = `(${filtered.length})`;
  if (!filtered.length) {
    list.innerHTML = '<div class="empty">No files yet. Drop files above or add files on your iPhone.</div>';
    return;
  }

  list.innerHTML = filtered.map(f => {
    const cat = f.category || 'file';
    const label = (f.ext || cat).toUpperCase().slice(0, 4);
    const enc = f.name.split('/').map(encodeURIComponent).join('/');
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
          <button class="btn btn-danger" onclick="deleteFile('${encodeURIComponent(f.name)}')">Delete</button>
        </div>
      </div>
    `;
  }).join('');
}

function openPreview(encodedPath, category) {
  const name = encodedPath.split('/').map(decodeURIComponent).join('/');
  const url = `/files/${encodedPath}?inline=1`;
  document.getElementById('previewTitle').textContent = name;
  document.getElementById('previewDownload').href = `/files/${encodedPath}`;

  const body = document.getElementById('previewBody');
  if (category === 'image') body.innerHTML = `<img src="${url}" alt="${escapeHtml(name)}">`;
  else if (category === 'video') body.innerHTML = `<video src="${url}" controls autoplay></video>`;
  else if (category === 'audio') body.innerHTML = `<audio src="${url}" controls autoplay style="width:100%"></audio>`;
  else if (category === 'pdf') body.innerHTML = `<iframe src="${url}"></iframe>`;
  document.getElementById('previewModal').style.display = 'flex';
}

function openPhotoPreview(encodedId, encodedFilename, isVideo) {
  const name = decodeURIComponent(encodedFilename);
  const fullUrl = `/photo/${encodedId}/${encodedFilename}`;
  const inlineUrl = `${fullUrl}?inline=1`;
  document.getElementById('previewTitle').textContent = name;
  document.getElementById('previewDownload').href = fullUrl;

  const body = document.getElementById('previewBody');
  if (isVideo) {
    body.innerHTML = `<video src="${inlineUrl}" controls autoplay playsinline></video>`;
  } else {
    body.innerHTML = `<img src="${inlineUrl}" alt="${escapeHtml(name)}">`;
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
  const wrap = document.getElementById('cleanProgressWrap');
  const fill = document.getElementById('cleanFill');
  const pct = document.getElementById('cleanPct');
  wrap.style.display = 'block';
  fill.style.width = '45%';
  pct.textContent = '45%';

  const res = await fetch(`/api/files?name=${encodedName}`, { method: 'DELETE' });
  fill.style.width = '100%';
  pct.textContent = '100%';
  setTimeout(() => { wrap.style.display = 'none'; fill.style.width = '0%'; }, 350);
  if (res.ok) {
    showToast('Deleted ' + name);
    loadFiles();
  }
}

async function cleanAllFiles() {
  if (!allFiles.length) return;
  if (!confirm(`Remove all ${allFiles.length} shared file(s) from AirTransfer storage? Your original iPhone Photos will remain safe.`)) return;
  const wrap = document.getElementById('cleanProgressWrap');
  const fill = document.getElementById('cleanFill');
  const pct = document.getElementById('cleanPct');
  wrap.style.display = 'block';
  fill.style.width = '30%';
  pct.textContent = '30%';

  const res = await fetch('/api/files/all', { method: 'DELETE' });
  fill.style.width = '100%';
  pct.textContent = '100%';
  setTimeout(() => { wrap.style.display = 'none'; fill.style.width = '0%'; }, 400);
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
      const encId = encodeURIComponent(item.id);
      const encName = encodeURIComponent(item.filename);
      const dlUrl = `/photo/${encId}/${encName}`;
      card.onclick = (e) => {
        if (e.target.closest('a')) return;
        openPhotoPreview(encId, encName, item.isVideo);
      };
      card.innerHTML = `
        <img loading="lazy" src="/api/photo/thumb?id=${encId}" alt="${escapeHtml(item.filename)}">
        <div class="photo-actions">
          <button type="button" class="photo-pill">Preview</button>
          <a class="photo-pill save" href="${dlUrl}">Save</a>
        </div>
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

async function loadContacts() {
  const grid = document.getElementById('contactGrid');
  grid.innerHTML = '<div class="empty">Loading Contacts (allow permission on iPhone if prompted)...</div>';
  try {
    const res = await fetch('/api/contacts');
    const data = await res.json();
    contactsLoadedOnce = true;
    if (data.error) {
      grid.innerHTML = `<div class="empty">${escapeHtml(data.error)}</div>`;
      return;
    }
    allContacts = data;
    renderContacts();
  } catch (e) {
    grid.innerHTML = '<div class="empty">Failed to load contacts.</div>';
  }
}

function renderContacts() {
  const q = (document.getElementById('contactSearch').value || '').toLowerCase();
  const filtered = allContacts.filter(c =>
    `${c.fullName} ${c.phone} ${c.email} ${c.organization}`.toLowerCase().includes(q)
  );
  document.getElementById('contactCount').textContent = `(${filtered.length})`;
  const grid = document.getElementById('contactGrid');
  if (!filtered.length) {
    grid.innerHTML = '<div class="empty">No contacts found.</div>';
    return;
  }
  grid.innerHTML = filtered.map((c, idx) => `
    <div class="contact-card">
      <div class="contact-name">${escapeHtml(c.fullName || 'No Name')}</div>
      ${c.phone ? `<div class="contact-detail">Phone: ${escapeHtml(c.phone)}</div>` : ''}
      ${c.email ? `<div class="contact-detail">Email: ${escapeHtml(c.email)}</div>` : ''}
      ${c.organization ? `<div class="contact-detail">Org: ${escapeHtml(c.organization)}</div>` : ''}
      <div style="display:flex;gap:8px;margin-top:8px;">
        <button class="btn btn-secondary" style="padding:5px 10px;font-size:11px;" onclick="editContact(${idx})">Edit</button>
        <button class="btn btn-danger" style="padding:5px 10px;font-size:11px;" onclick="deleteContact('${encodeURIComponent(c.id)}')">Delete</button>
      </div>
    </div>
  `).join('');
}

function openContactModal(contact) {
  document.getElementById('contactModalTitle').textContent = contact ? 'Edit Contact' : 'Add Contact';
  document.getElementById('cId').value = contact ? contact.id : '';
  document.getElementById('cGiven').value = contact ? contact.givenName : '';
  document.getElementById('cFamily').value = contact ? contact.familyName : '';
  document.getElementById('cPhone').value = contact ? contact.phone : '';
  document.getElementById('cEmail').value = contact ? contact.email : '';
  document.getElementById('cOrg').value = contact ? contact.organization : '';
  document.getElementById('contactModal').style.display = 'flex';
}

function editContact(idx) {
  const q = (document.getElementById('contactSearch').value || '').toLowerCase();
  const filtered = allContacts.filter(c =>
    `${c.fullName} ${c.phone} ${c.email} ${c.organization}`.toLowerCase().includes(q)
  );
  if (filtered[idx]) openContactModal(filtered[idx]);
}

function closeContactModal() {
  document.getElementById('contactModal').style.display = 'none';
}

async function saveContact() {
  const id = document.getElementById('cId').value;
  const payload = {
    id,
    givenName: document.getElementById('cGiven').value,
    familyName: document.getElementById('cFamily').value,
    phone: document.getElementById('cPhone').value,
    email: document.getElementById('cEmail').value,
    organization: document.getElementById('cOrg').value
  };
  const res = await fetch('/api/contacts', {
    method: id ? 'PUT' : 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(payload)
  });
  const data = await res.json();
  if (data.error) { showToast(data.error); return; }
  closeContactModal();
  showToast(id ? 'Contact updated' : 'Contact added');
  loadContacts();
}

async function deleteContact(encodedId) {
  if (!confirm('Delete this contact from iPhone?')) return;
  const res = await fetch(`/api/contacts?id=${encodedId}`, { method: 'DELETE' });
  const data = await res.json();
  if (data.error) { showToast(data.error); return; }
  showToast('Contact deleted');
  loadContacts();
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
