/* Masrouf desktop shell (Windows). Mirrors the Android shell: the page runs in a window, and this file gives it
   file storage, photos, the API key, in-app page updates, reminders and network access through one bridge. */
const { app, BrowserWindow, protocol, ipcMain, shell, dialog, Notification, Menu, Tray, safeStorage, nativeImage, session } = require("electron");
const path = require("path");
const fs = require("fs");
const crypto = require("crypto");

const SCHEME = "masrouf";
const START_URL = SCHEME + "://app/index.html";
const SHELL_VERSION = require("./package.json").masroufVersion;
protocol.registerSchemesAsPrivileged([{ scheme: SCHEME, privileges: { standard: true, secure: true, supportFetchAPI: true } }]);

/* ---------- files ---------- */
const U = () => app.getPath("userData");
const dataFile = () => path.join(U(), "data.json");
const photosDir = () => { const d = path.join(U(), "photos"); fs.mkdirSync(d, { recursive: true }); return d; };
const webDir = () => path.join(U(), "web");
const keyFile = () => path.join(U(), "apikey.bin");
const prefsFile = () => path.join(U(), "updates.json");
const bundledDir = () => path.join(__dirname, "web");

function safeName(name) {
  const n = String(name).split("/").pop().split("\\").pop().replace(/[^A-Za-z0-9._-]/g, "_");
  if (!n || n === "." || n === "..") throw new Error("Bad file name");
  return n;
}
function atomicWrite(target, data) {
  fs.mkdirSync(path.dirname(target), { recursive: true });
  const tmp = target + ".tmp";
  fs.writeFileSync(tmp, data);
  fs.renameSync(tmp, target);
}
const readText = f => { try { return fs.readFileSync(f, "utf8"); } catch (e) { return null; } };

/* ---------- in-app page updates (same rules as the Android shell) ---------- */
function compare(a, b) {
  const x = String(a).split("."), y = String(b).split(".");
  for (let i = 0; i < Math.max(x.length, y.length); i++) { const d = (parseInt(x[i], 10) || 0) - (parseInt(y[i], 10) || 0); if (d) return d; }
  return 0;
}
const bundledVersion = () => (readText(path.join(bundledDir(), "version.txt")) || "0").trim();
const downloadedVersion = () => { const v = readText(path.join(webDir(), "version.txt")); return v ? v.trim() : null; };
function activeFile() {
  const v = downloadedVersion(), f = path.join(webDir(), "index.html");
  return v && fs.existsSync(f) && compare(v, bundledVersion()) > 0 ? f : null;
}
const activeVersion = () => (activeFile() ? downloadedVersion() : bundledVersion());
const getPrefs = () => { try { return JSON.parse(readText(prefsFile()) || "{}"); } catch (e) { return {}; } };
const setPrefs = p => atomicWrite(prefsFile(), JSON.stringify(p));
function installUpdate(html, version, sha256) {
  const digest = crypto.createHash("sha256").update(Buffer.from(html, "utf8")).digest("hex");
  if (!sha256 || digest.toLowerCase() !== String(sha256).toLowerCase()) throw new Error("the download was damaged (checksum mismatch)");
  if (!html.includes(`const APP_VERSION="${version}"`)) throw new Error(`the downloaded file is not version ${version}`);
  if (compare(version, bundledVersion()) <= 0) throw new Error("it is not newer than the built-in version");
  atomicWrite(path.join(webDir(), "index.html"), html);
  atomicWrite(path.join(webDir(), "version.txt"), version);
  setPrefs({ confirmed: false, launches: 0 });
  return true;
}
function resetUpdate() { fs.rmSync(webDir(), { recursive: true, force: true }); setPrefs({ confirmed: true, launches: 0 }); }
function confirmUpdate() { setPrefs({ confirmed: true, launches: 0 }); }
function checkRollback() {
  if (!activeFile()) return;
  const p = getPrefs();
  if (p.confirmed !== false) return;
  const n = (p.launches || 0) + 1;
  if (n > 2) resetUpdate(); else setPrefs({ confirmed: false, launches: n });
}

/* ---------- API key (encrypted with the Windows account when possible) ---------- */
function getKey() {
  try {
    const b = fs.readFileSync(keyFile());
    if (b[0] === 0x45 && safeStorage.isEncryptionAvailable()) return safeStorage.decryptString(b.subarray(1));
    if (b[0] === 0x50) return b.subarray(1).toString("utf8");
  } catch (e) {}
  return null;
}
function setKey(v) {
  v = String(v || "");
  if (!v) { try { fs.unlinkSync(keyFile()); } catch (e) {} return true; }
  const enc = safeStorage.isEncryptionAvailable();
  atomicWrite(keyFile(), Buffer.concat([Buffer.from(enc ? "E" : "P"), enc ? safeStorage.encryptString(v) : Buffer.from(v, "utf8")]));
  return true;
}

/* ---------- reminders (shown while the app is running; closing the window keeps it in the tray) ---------- */
let reminders = [];
const fired = new Set();
function tickReminders() {
  const now = Date.now();
  for (const r of reminders) {
    const k = r.id + ":" + r.at;
    if (r.at <= now && now - r.at < 24 * 3600e3 && !fired.has(k) && Notification.isSupported()) {
      fired.add(k);
      const n = new Notification({ title: String(r.title || "Masrouf"), body: String(r.body || ""), icon: iconImage() });
      n.on("click", showWindow);
      n.show();
    }
  }
}

/* ---------- window, tray, menu ---------- */
let win = null, tray = null, quitting = false;
const iconImage = () => nativeImage.createFromPath(path.join(__dirname, "build", "icon.png"));
function showWindow() { if (!win) createWindow(); else { if (win.isMinimized()) win.restore(); win.show(); win.focus(); } }
function ensureTray() {
  if (tray) return;
  tray = new Tray(iconImage().resize({ width: 24, height: 24 }));
  tray.setToolTip("Masrouf — reminders are on");
  tray.setContextMenu(Menu.buildFromTemplate([
    { label: "Open Masrouf", click: showWindow },
    { label: "Quit", click: () => { quitting = true; app.quit(); } }
  ]));
  tray.on("click", showWindow);
}
function createWindow() {
  win = new BrowserWindow({
    width: 1180, height: 820, minWidth: 420, minHeight: 600, backgroundColor: "#fff7ea", title: "Masrouf",
    icon: iconImage(), autoHideMenuBar: true,
    webPreferences: { preload: path.join(__dirname, "preload.js"), contextIsolation: true, sandbox: true, nodeIntegration: false, webSecurity: true }
  });
  win.webContents.setWindowOpenHandler(({ url }) => { if (/^https:\/\//.test(url)) shell.openExternal(url); return { action: "deny" }; });
  win.webContents.on("will-navigate", (e, url) => { if (!url.startsWith(SCHEME + "://app/")) { e.preventDefault(); if (/^https:\/\//.test(url)) shell.openExternal(url); } });
  win.on("close", e => {
    if (!quitting && reminders.some(r => r.at > Date.now())) { e.preventDefault(); win.hide(); ensureTray(); }
  });
  win.on("closed", () => { win = null; });
  win.loadURL(START_URL);
}

/* ---------- the bridge: same commands as the Android app ---------- */
async function handle(cmd, a) {
  switch (cmd) {
    case "info": return { platform: "desktop", shellVersion: SHELL_VERSION, bundledVersion: bundledVersion(), activeVersion: activeVersion() };
    case "loadData": return readText(dataFile());
    case "saveData": atomicWrite(dataFile(), String(a.json)); return true;
    case "savePhoto": { const n = safeName(a.name); atomicWrite(path.join(photosDir(), n), Buffer.from(String(a.base64), "base64")); return "photos/" + n; }
    case "deletePhoto": try { fs.unlinkSync(path.join(photosDir(), safeName(a.name))); return true; } catch (e) { return false; }
    case "getKey": return getKey();
    case "setKey": return setKey(a.value);
    case "installUpdate": return installUpdate(String(a.html), String(a.version), String(a.sha256 || ""));
    case "resetUpdate": resetUpdate(); return true;
    case "appReady": confirmUpdate(); return true;
    case "reload": setImmediate(() => { if (win) win.loadURL(START_URL); }); return true;
    case "openUrl": if (!/^https:\/\//.test(String(a.url))) throw new Error("Only https links can be opened"); shell.openExternal(a.url); return true;
    case "notifPermission": return Notification.isSupported() ? "granted" : "denied";
    case "scheduleReminders": reminders = (Array.isArray(a.items) ? a.items : []).map(i => ({ id: i.id, at: Number(i.at), title: i.title, body: i.body })); tickReminders(); return true;
    case "shareText": {
      const r = await dialog.showSaveDialog(win, { title: "Save backup", defaultPath: safeName(a.name || "masrouf-backup.json"), filters: [{ name: "Backup", extensions: ["json"] }] });
      if (r.canceled || !r.filePath) return false;
      fs.writeFileSync(r.filePath, String(a.text), "utf8"); return true;
    }
    case "shareFile": {
      const r = await dialog.showSaveDialog(win, { title: "Save report", defaultPath: safeName(a.name || "masrouf-report.pdf"), filters: [{ name: "PDF", extensions: ["pdf"] }] });
      if (r.canceled || !r.filePath) return false;
      fs.writeFileSync(r.filePath, Buffer.from(String(a.b64), "base64")); return true;
    }
    case "http": {
      const url = String(a.url);
      if (!/^https:\/\//.test(url)) throw new Error("Only https requests are allowed");
      const method = String(a.method || "GET").toUpperCase();
      const ctl = new AbortController(), t = setTimeout(() => ctl.abort(), 90000);
      try {
        const res = await fetch(url, { method, headers: a.headers || {}, body: method === "GET" || method === "HEAD" || a.body == null || a.body === "" ? undefined : a.body, signal: ctl.signal });
        return { status: res.status, text: await res.text() };
      } finally { clearTimeout(t); }
    }
    default: throw new Error("Unknown command: " + cmd);
  }
}

const MIME = { ".html": "text/html; charset=utf-8", ".png": "image/png", ".jpg": "image/jpeg", ".json": "application/json", ".webmanifest": "application/manifest+json" };
const CSP = "default-src 'none'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src https://fonts.gstatic.com data:; img-src 'self' data: blob:; connect-src 'self' data: blob:; base-uri 'none'; form-action 'none'";

function serve(req) {
  const u = new URL(req.url);
  if (u.host !== "app") return new Response("Not found", { status: 404 });
  const p = decodeURIComponent(u.pathname).replace(/^\/+/, "");
  const send = (buf, type, extra = {}) => new Response(buf, { headers: { "content-type": type, "cache-control": "no-cache", ...extra } });
  try {
    if (p === "" || p === "index.html") {
      const f = activeFile() || path.join(bundledDir(), "index.html");
      return send(fs.readFileSync(f), MIME[".html"], { "content-security-policy": CSP });
    }
    if (p.startsWith("photos/")) {
      const f = path.join(photosDir(), safeName(p.slice(7)));
      return fs.existsSync(f) ? send(fs.readFileSync(f), "image/jpeg") : new Response("Not found", { status: 404 });
    }
    const ext = path.extname(p).toLowerCase();
    const f = path.join(bundledDir(), safeName(p));
    if (MIME[ext] && ext !== ".html" && fs.existsSync(f)) return send(fs.readFileSync(f), MIME[ext]);
  } catch (e) {}
  return new Response("Not found", { status: 404 });
}

/* ---------- start ---------- */
if (!app.requestSingleInstanceLock()) { app.quit(); }
else {
  app.on("second-instance", showWindow);
  app.setAppUserModelId("com.masrouf.desktop");
  app.whenReady().then(() => {
    protocol.handle(SCHEME, serve);
    session.defaultSession.setPermissionRequestHandler((wc, perm, cb) => cb(false));
    ipcMain.handle("masrouf", async (e, cmd, args) => {
      try {
        if (!e.senderFrame || !String(e.senderFrame.url).startsWith(SCHEME + "://app/")) throw new Error("Blocked");
        return { ok: true, value: (await handle(cmd, args || {})) ?? null };
      } catch (err) { return { ok: false, error: (err && err.message) || String(err) }; }
    });
    Menu.setApplicationMenu(Menu.buildFromTemplate([
      { role: "editMenu" },
      { label: "View", submenu: [{ role: "resetZoom" }, { role: "zoomIn" }, { role: "zoomOut" }, { type: "separator" }, { role: "togglefullscreen" }] },
      { label: "Help", submenu: [{ label: "Masrouf on GitHub", click: () => shell.openExternal("https://github.com/MalekW96/masrouf") }] }
    ]));
    checkRollback();
    createWindow();
    setInterval(tickReminders, 30000);
  });
  app.on("before-quit", () => { quitting = true; });
  app.on("window-all-closed", () => { app.quit(); });
}
