// Mehrspieler über WebRTC (PeerJS). Der Ersteller des Raums verteilt die Daten an alle.
// Läuft bewusst außerhalb von Godot: So bleibt der Raum offen, wenn der Host-Tab im Hintergrund ist.
(() => {
  const PREFIX = "lowpoly-tree-island-";
  const LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  const MAX_PLAYERS = 12;
  const TIMEOUT = 20000;

  let peer = null, isHost = false, ready = false, joinTimer = 0;
  let conns = new Map();   // Host: alle Mitspieler. Gast: nur der Host.
  let events = [];
  let states = new Map();  // je Spieler nur der neueste Stand

  const emit = (e) => { events.push(e); };
  const tx = (c, msg) => { if (c.open) c.send(msg); };
  const others = (id, msg) => { for (const [k, c] of conns) if (k !== id) tx(c, msg); };

  function reset() {
    clearTimeout(joinTimer);
    const old = peer;
    peer = null; ready = false; isHost = false;
    conns = new Map(); states = new Map(); events = [];
    Net.room = "";
    if (old) old.destroy();
  }

  function fail(text) { reset(); emit({ t: "error", text }); }

  function drop(id) {
    const c = conns.get(id);
    if (!c) return;
    conns.delete(id); states.delete(id);
    c.close();
    emit({ t: "leave", id });
    others(id, { t: "leave", id });
  }

  function errorText(err) {
    if (err.type === "peer-unavailable") return "Diesen Raum gibt es nicht (mehr).";
    if (err.type === "browser-incompatible") return "Dieser Browser unterstützt kein WebRTC.";
    return "Verbindung fehlgeschlagen. Bitte noch einmal versuchen.";
  }

  function open(id, onOpen) {
    const p = peer = id ? new Peer(id) : new Peer();
    let opened = false;
    p.on("open", () => { if (p === peer && !opened) { opened = true; onOpen(p); } });
    // Vermittlungsserver weg: laufende Verbindungen bleiben, neue Gäste brauchen ihn wieder.
    p.on("disconnected", () => {
      setTimeout(() => { if (p === peer && !p.destroyed && p.disconnected) p.reconnect(); }, 3000);
    });
    return p;
  }

  function enter(code) {
    clearTimeout(joinTimer);
    ready = true; Net.room = code;
    history.replaceState(null, "", "?room=" + code);
    emit({ t: "ready" });
  }

  function onGuest(c) {
    c.on("open", () => {
      if (!isHost) return;
      if (conns.size >= MAX_PLAYERS - 1) {
        c.send({ t: "full" });
        setTimeout(() => c.close(), 500);
        return;
      }
      c.seen = Date.now();
      conns.set(c.peer, c);
      tx(c, { t: "welcome" });
    });
    c.on("data", (m) => {
      if (!m || conns.get(c.peer) !== c) return;
      c.seen = Date.now();
      if (m.t === "ping") tx(c, { t: "pong", at: m.at });
      else if (m.t === "state") {
        states.set(c.peer, m.s);
        others(c.peer, { t: "state", id: c.peer, s: m.s });
      }
    });
    c.on("close", () => { if (conns.get(c.peer) === c) drop(c.peer); });
  }

  const Net = window.Net = {
    room: "",

    host() {
      reset();
      isHost = true;
      let code = "";
      for (const n of crypto.getRandomValues(new Uint8Array(4))) code += LETTERS[n % LETTERS.length];
      const p = open(PREFIX + code, () => enter(code));
      p.on("connection", onGuest);
      p.on("error", (err) => {
        if (p !== peer) return;
        if (!ready && err.type === "unavailable-id") Net.host();
        else if (!ready) fail(errorText(err));
      });
    },

    join(code) {
      reset();
      const p = open(null, () => {
        const c = p.connect(PREFIX + code, { reliable: true, serialization: "json" });
        c.on("data", (m) => {
          if (p !== peer || !m) return;
          c.seen = Date.now();
          if (m.t === "welcome" && !ready) { conns.set("host", c); enter(code); }
          else if (m.t === "full") fail("Der Raum ist voll.");
          else if (m.t === "state") states.set(m.id || "host", m.s);
          else if (m.t === "leave") { states.delete(m.id); emit({ t: "leave", id: m.id }); }
          else if (m.t === "pong") emit({ t: "ping", ms: Math.round(performance.now() - m.at) });
        });
        c.on("close", () => { if (p === peer) fail("Der Raum wurde geschlossen."); });
      });
      p.on("error", (err) => { if (p === peer && !ready) fail(errorText(err)); });
      joinTimer = setTimeout(() => {
        if (p === peer && !ready) fail("Keine Verbindung zum Raum. Eventuell blockiert ein Netzwerk die Direktverbindung.");
      }, 20000);
    },

    send(json) {
      if (!ready) return;
      others(null, { t: "state", s: JSON.parse(json) });
    },

    // Godot holt einmal pro Bild alles Neue ab.
    poll() {
      const out = events;
      for (const [id, s] of states) out.push({ t: "state", id, s });
      events = []; states.clear();
      return JSON.stringify(out);
    },

    roomFromUrl() {
      const r = (new URLSearchParams(location.search).get("room") || "").toUpperCase();
      return /^[A-Z0-9]{4}$/.test(r) ? r : "";
    },

    copyLink() {
      navigator.clipboard?.writeText(location.origin + location.pathname + "?room=" + Net.room).catch(() => {});
    },
  };

  setInterval(() => {
    if (!ready) return;
    for (const [id, c] of [...conns]) {
      if (Date.now() - c.seen > TIMEOUT) {
        if (isHost) drop(id); else fail("Verbindung zum Raum verloren.");
      } else if (!isHost) tx(c, { t: "ping", at: performance.now() });
    }
  }, 2000);
  addEventListener("pagehide", reset);
})();
