var state = { hasGame: false, save: null, installed: "", repo: "" };
var statusEl = document.getElementById("status");
var modal = document.getElementById("modal");

function say(text) { statusEl.textContent = text; }

function bar(id, nId, pct) {
  document.getElementById(id).style.width = pct + "%";
  document.getElementById(nId).textContent = pct + "%";
}

function paint() {
  var save = state.save;
  document.getElementById("slot").textContent = save ? save.slot : "SAVE FILE";
  document.getElementById("place").textContent = save ? save.place : "No notebook yet";
  document.getElementById("where").textContent = save ? save.name : "The hall is quiet";
  document.getElementById("time").textContent = save ? save.playtime : "0 h 0 m";
  bar("math", "math-n", save ? save.math : 0);
  bar("phys", "phys-n", save ? save.physics : 0);
  bar("chem", "chem-n", save ? save.chemistry : 0);
  if (!state.hasGame) say("No build yet. PLAY will look for a release on GitHub.");
  else if (state.installed) say("Installed " + state.installed + ". PLAY checks for a newer one.");
  else say("Ready.");
}

function openModal(title, html) {
  document.getElementById("modal-title").textContent = title;
  document.getElementById("modal-body").innerHTML = html;
  modal.hidden = false;
}

function closeModal() { modal.hidden = true; }

async function refresh() {
  var res = await fetch("/api/state");
  state = await res.json();
  paint();
}

async function play() {
  var buttons = document.querySelectorAll("button");
  buttons.forEach(function (b) { b.disabled = true; });
  say("Checking GitHub…");
  try {
    var res = await fetch("/api/play", { method: "POST" });
    var data = await res.json();
    say(data.message || (data.ok ? "Game started." : "Could not start."));
    await refresh();
  } catch (err) {
    say("The launcher stopped answering.");
  }
  buttons.forEach(function (b) { b.disabled = false; });
}

async function quit() {
  say("Closing…");
  try { await fetch("/api/quit", { method: "POST" }); } catch (err) { /* window is going away */ }
  window.close();
}

document.getElementById("menu").addEventListener("click", function (ev) {
  var btn = ev.target.closest("button");
  if (!btn) return;
  document.querySelectorAll(".menu button").forEach(function (b) { b.classList.remove("on"); });
  btn.classList.add("on");
  var act = btn.getAttribute("data-act");
  if (act === "play" || act === "continue") {
    if (act === "continue" && !state.save) {
      say("No notebook yet. PLAY starts a new adventure.");
      return;
    }
    play();
  } else if (act === "multi") {
    openModal("MULTIPLAYER", "<p>Not in this build. Later, friends will sit the same lecture: one shared hall, the same enemy, separate souls.</p><p>The button stays here so the window is ready for that.</p>");
  } else if (act === "chapters") {
    openModal("CHAPTERS", "<ul><li>University — the hall you walk</li><li>Math Dimension — analysis, algebra, chance</li><li>Physics and chemistry wings are still being built</li></ul>");
  } else if (act === "guide") {
    window.open("/guide", "mathpath-guide");
  } else if (act === "settings") {
    openModal("SETTINGS", "<p>Release: " + (state.installed || "none") + "</p><p>Repo: " + state.repo + "</p><p>PLAY downloads Mathpath-windows.zip from the latest GitHub release and starts Mathpath.exe.</p>");
  } else if (act === "quit") {
    quit();
  }
});

document.getElementById("start").addEventListener("click", play);
document.getElementById("quit-x").addEventListener("click", quit);
document.getElementById("modal-close").addEventListener("click", closeModal);

refresh().catch(function () { say("Open this window from Play-Mathpath.bat."); });
setInterval(function () { fetch("/api/ping").catch(function () {}); }, 2000);
