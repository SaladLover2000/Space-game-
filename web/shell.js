"use strict";
(() => {
  const appName = "Little Orbit";
  const takeoff = document.getElementById("launch");
  const status = document.getElementById("status");
  const canvas = document.getElementById("canvas");
  const panel = document.getElementById("flight-check");
  let timerCallback;
  let phase = "ready";
  let titleEndsAt = 0;
  let lastRemaining = 0;
  let finished = false;
  const saveKey = "little-orbit:state:v1";
  function readSave(backup) {
    try {
      const entry = JSON.parse(localStorage.getItem(saveKey) || "{}");
      return (backup ? entry.backup : entry.current) || "";
    } catch {
      return "";
    }
  }
  function writeSave(current, backup) {
    // One synchronous write holds both snapshots, so a reload cannot
    // outrun IndexedDB's delayed virtual-file flush.
    try {
      localStorage.setItem(saveKey, JSON.stringify({current, backup}));
      return true;
    } catch {
      try {
        localStorage.setItem(saveKey, JSON.stringify({current}));
        return true;
      } catch {
        return false;
      }
    }
  }

  function format(ms) {
    const seconds = Math.ceil(Math.max(0, ms) / 1000);
    return String(Math.floor(seconds / 60)).padStart(2, "0") + ":" + String(seconds % 60).padStart(2, "0");
  }
  function syncTitle() {
    if (phase === "running") document.title = format(titleEndsAt - performance.now()) + " Focus | " + appName;
    else if (phase === "paused") document.title = format(lastRemaining) + " Paused | " + appName;
    else if (phase === "saving") document.title = "Saving session | " + appName;
    else document.title = finished ? "Focus complete | " + appName : appName;
  }
  function tick(kind) {
    if (timerCallback) timerCallback(kind);
    syncTitle();
  }
  window.LittleOrbitWeb = Object.freeze({
    readSave, writeSave,
    install(callback) { timerCallback = callback; },
    update(remaining, state) {
      if (state !== "ready") finished = false;
      phase = state;
      lastRemaining = remaining;
      titleEndsAt = performance.now() + remaining;
      syncTitle();
    },
    completed() { finished = true; syncTitle(); },
    async wasmResponse(url) {
      const payload = await fetch(url);
      if (!payload.ok || !payload.body) throw new Error("Could not load the flight computer.");
      return new Response(payload.body.pipeThrough(new DecompressionStream("gzip")), {
        headers: { "Content-Type": "application/wasm" }
      });
    }
  });
  setInterval(() => tick("tick"), 1000);
  document.addEventListener("visibilitychange", () => tick(document.hidden ? "hidden" : "visible"));
  window.addEventListener("pageshow", () => tick("visible"));
  window.addEventListener("pagehide", () => tick("pagehide"));

  async function packFromParts(parts) {
    const out = new Uint8Array(parts.reduce((sum, part) => sum + part.bytes, 0));
    let offset = 0;
    for (let i = 0; i < parts.length; i++) {
      status.textContent = "Loading ship systems… " + Math.floor(100 * i / parts.length) + "%";
      const part = parts[i];
      const response = await fetch(part.path);
      if (!response.ok) throw new Error("Could not load the ship systems.");
      const bytes = new Uint8Array(await response.arrayBuffer());
      if (bytes.byteLength !== part.bytes) throw new Error("The ship download was incomplete.");
      out.set(bytes, offset);
      offset += bytes.byteLength;
    }
    return out.buffer;
  }
  async function boot() {
    const missing = Engine.getMissingFeatures({threads: false});
    if (missing.length) throw new Error("Chrome needs these features: " + missing.join(", ") + ".");
    const response = await fetch("release.json", {cache:"no-store"});
    if (!response.ok) throw new Error("Could not load the latest release.");
    const release = await response.json();
    const engine = new Engine({canvas, executable:release.base, canvasResizePolicy:2, focusCanvas:true});
    // Observe init errors even if Godot's internal promise doesn't propagate a failed download.
    let failure;
    const initialError = new Promise((_, reject) => { failure = reject; });
    window.addEventListener("unhandledrejection", event => failure(event.reason), {once:true});
    const initialization = Promise.all([engine.init(release.base), packFromParts(release.parts)]);
    let timeout;
    const watchdog = new Promise((_, reject) => {
      timeout = setTimeout(() => reject(new Error("The game took too long to load. Refresh to try again.")), 120000);
    });
    let pack;
    try { [, pack] = await Promise.race([initialization, initialError, watchdog]); }
    finally { clearTimeout(timeout); }
    await engine.preloadFile(pack, "game.pck");
    await engine.start({args:["--main-pack","game.pck"]});
    panel.hidden = true;
    canvas.focus();
  }
  function reportFailure(err) {
    console.error(err);
    panel.hidden = false;
    status.textContent = "Couldn't start Little Orbit. " + (err && err.message || "Refresh to try again.");
    takeoff.textContent = "Reload game";
    takeoff.disabled = false;
    takeoff.onclick = () => location.reload();
  }
  takeoff.onclick = () => {
    takeoff.disabled = true;
    status.textContent = "Preparing the bridge…";
    if (navigator.locks) {
      navigator.locks.request("little-orbit-save", {ifAvailable:true}, async lock => {
        if (!lock) {
          status.textContent = "Little Orbit is already open in another tab. Use that tab, or close it and try again.";
          takeoff.disabled = false;
          return;
        }
        await boot();
        return new Promise(() => {}); // The gameplay tab keeps exclusive access to its save.
      }).catch(reportFailure);
    } else {
      boot().catch(reportFailure);
    }
  };
})();
