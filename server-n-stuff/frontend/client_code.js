// ---------- config ----------
// API base: ?api=https://example.com overrides; file:// falls back to local server; otherwise same origin as the page.
const params = new URLSearchParams(location.search);
const API_URL = (params.get("api") ||
    (location.protocol === "file:" ? "http://167.172.193.63:8888" : location.origin)).replace(/\/?$/, "/");

// Ask "A to confirm" before a vote is sent (votes are locked in, so taps shouldn't be accidents).
const CONFIRM_VOTE = true;

// Option name (as sent in all_options) -> image. Replace these paths when the final art arrives.
// Any option without an entry (or with a broken image) gets a generated colour card showing its name.
const OPTION_IMAGES = {
    "Acapella of Time": "assets/Acapella of Time.png",
    "Dolphin Shoals Remixed": "assets/Dolphin Shoals Remixed.png",
    "Flutennis": "assets/Flutennis.png",
    "Freaky Guitars": "assets/Freaky Guitars.png",
    "Geometry Dash Advanced": "assets/Geometry Dash Advanced.png",
    "JRPG Melody": "assets/JRPG Melody.png",
    "Project Sekai": "assets/Project Sekai.png",
    "Rhythm Builder": "assets/Rhythm Builder.png",
    "Rhythm Remix": "assets/Rhythm Remix.png",
    "Rooftop Smash": "assets/Rooftop Smash.png",
    "Santas Minecraft Ride": "assets/Santas Minecraft Ride.png",
};

// ---------- identity ----------
function randomId() {
    return (window.crypto && crypto.randomUUID)
        ? crypto.randomUUID()
        : "v" + Date.now().toString(36) + Math.random().toString(36).slice(2, 10);
}
function getVoterId() {
    try {
        let id = localStorage.getItem("voter_id");
        if (!id) { id = randomId(); localStorage.setItem("voter_id", id); }
        return id;
    } catch (e) { return randomId(); }
}
const voterId = getVoterId();

// ---------- state ----------
const state = {
    mode: "idle",
    voting: false,
    encore: false,
    session: null,
    options: [],
    eliminated: [],   // indices into options (names also accepted)
    index: 0,
    voted: null,      // option name once this session's vote is locked in
    confirming: false,
    submitting: false,
    flash: null,
};

const $ = id => document.getElementById(id);
const el = {
    art: $("art"), card: $("card"), hud: $("hud"), dots: $("dots"),
    round: $("hudRound"), pos: $("hudPos"),
    navL: $("navL"), navR: $("navR"),
    msg: $("msg"), title: $("msgTitle"), sub: $("msgSub"), led: $("led"),
};

const isOut = i => state.eliminated.includes(i) || state.eliminated.includes(state.options[i]);
const available = () => state.options.map((_, i) => i).filter(i => !isOut(i));
const canAct = () => state.voting && !state.voted && !state.submitting && available().length > 0;

function votedKey(session) { return "voted:" + session; }
function loadVoted(session) { try { return localStorage.getItem(votedKey(session)); } catch (e) { return null; } }
function saveVoted(session, option) { try { localStorage.setItem(votedKey(session), option); } catch (e) {} }

// ---------- server state ----------
// Expected SSE payload: { voting_status: bool, session_num: int, all_options: [str], eliminated_options: [int] }
function applyServerState(data) {
    const wasVoting = state.voting;
    const prevSession = state.session;
    const prevOptions = JSON.stringify(state.options);

    state.mode = data.mode || (data.encore_status ? "encore" : data.voting_status ? "voting" : "idle");
    state.voting = state.mode === "voting" && !!data.voting_status;
    state.encore = state.mode === "encore" && !!data.encore_status;

    if (state.voting) {
        // If the server doesn't send session_num, count rounds locally (lock won't survive a refresh).
        state.session = data.session_num ?? (wasVoting ? state.session : (state.session || 0) + 1);
        state.options = data.all_options || [];
        state.eliminated = data.eliminated_options || [];

        const fresh = !wasVoting || state.session !== prevSession || JSON.stringify(state.options) !== prevOptions;
        if (fresh) {
            state.voted = loadVoted(state.session);
            state.confirming = false;
            const a = available();
            state.index = a.length ? a[0] : 0;
        } else if (isOut(state.index)) {
            const a = available();
            if (a.length) state.index = a[0];
            state.confirming = false;
        }
    } else {
        state.confirming = false;
    }
    render();
}

// ---------- rendering ----------
function hashColor(str) {
    let h = 0;
    for (const c of str) h = (h * 31 + c.charCodeAt(0)) % 360;
    return `hsl(${h} 60% 45%)`;
}

function renderArt(option) {
    const src = OPTION_IMAGES[option];
    el.card.classList.add("hidden");
    el.art.classList.add("hidden");
    const showCard = () => {
        el.art.classList.add("hidden");
        el.card.textContent = option;
        el.card.style.background = hashColor(String(option));
        el.card.classList.remove("hidden");
    };
    if (src) {
        el.art.onerror = showCard;
        el.art.onload = () => el.art.classList.remove("hidden");
        el.art.alt = "Option " + option;
        if (el.art.getAttribute("src") !== src) el.art.src = src;
        else el.art.classList.remove("hidden");
    } else {
        showCard();
    }
}

function setMsg(title, sub, idle) {
    el.title.textContent = title;
    el.sub.textContent = sub || "";
    el.msg.classList.toggle("idle", !!idle);
    el.msg.classList.remove("hidden");
}

function render() {
    document.querySelector(".gb").classList.toggle("encore-mode", state.encore);

    if (state.encore) {
        el.art.classList.add("hidden"); el.card.classList.add("hidden"); el.hud.classList.add("hidden");
        el.navL.classList.add("hidden"); el.navR.classList.add("hidden");
        el.msg.classList.add("hidden");
        return;
    }

    // Nothing to show: idle LCD
    if (!state.voting || !state.options.length) {
        el.art.classList.add("hidden"); el.card.classList.add("hidden"); el.hud.classList.add("hidden");
        el.navL.classList.add("hidden"); el.navR.classList.add("hidden");
        setMsg("WAITING", "for the next round", true);
        return;
    }

    const option = state.options[state.index];
    renderArt(state.voted || option);

    // HUD
    el.hud.classList.remove("hidden");
    el.round.textContent = "ROUND " + state.session;
    const a = available();
    el.pos.textContent = (a.indexOf(state.index) + 1) + "/" + a.length;
    el.dots.innerHTML = "";
    state.options.forEach((_, i) => {
        const d = document.createElement("i");
        d.className = "dot" + (i === state.index ? " cur" : "") + (isOut(i) ? " out" : "");
        el.dots.appendChild(d);
    });

    // Overlays
    if (state.flash) setMsg(state.flash.title, state.flash.sub);
    else if (state.voted) setMsg("VOTE LOCKED", "you chose " + state.voted + " - wait for results");
    else if (state.confirming) setMsg("VOTE " + option + "?", "A = yes   < > = change");
    else el.msg.classList.add("hidden");

    // Side arrows: only while the player can actually switch options
    const showNav = canAct() && !state.confirming && !state.flash && a.length > 1;
    el.navL.classList.toggle("hidden", !showNav);
    el.navR.classList.toggle("hidden", !showNav);
}

function flash(title, sub) {
    state.flash = { title, sub };
    render();
    setTimeout(() => { state.flash = null; render(); }, 1800);
}

// ---------- controls ----------
function move(dir) {
    if (!canAct()) return;
    state.confirming = false;   // moving away cancels a pending confirmation
    const a = available();
    if (a.length < 2) return;
    const pos = a.indexOf(state.index);
    state.index = a[(pos + dir + a.length) % a.length];
    render();
}

async function submitVote() {
    const option = state.options[state.index];
    state.submitting = true;
    try {
        const response = await fetch(API_URL + "submit_vote", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ session_num: state.session, vote: option, voter_id: voterId }),
        });
        if (!response.ok) throw new Error("status " + response.status);
        state.voted = option;
        saveVoted(state.session, option);
    } catch (error) {
        console.error("Vote failed:", error);
        flash("NOT SENT", "press A to try again");
    } finally {
        state.submitting = false;
        state.confirming = false;
        render();
    }
}

function pressA() {
    if (!canAct()) return;
    if (CONFIRM_VOTE && !state.confirming) { state.confirming = true; render(); return; }
    submitVote();
}

function handleKey(key) {
    if (navigator.vibrate) navigator.vibrate(12);
    if (key === "left") move(-1);
    else if (key === "right") move(1);
    else if (key === "a") pressA();
}

document.querySelectorAll("[data-key]").forEach(btn => {
    btn.addEventListener("pointerdown", e => {
        e.preventDefault();
        btn.classList.add("down");
        handleKey(btn.dataset.key);
    });
    ["pointerup", "pointerleave", "pointercancel"].forEach(ev =>
        btn.addEventListener(ev, () => btn.classList.remove("down")));
});

// Keyboard, for testing on a desktop
document.addEventListener("keydown", e => {
    const map = { ArrowLeft: "left", ArrowRight: "right", Enter: "a", " ": "a" };
    if (map[e.key]) { e.preventDefault(); handleKey(map[e.key]); }
});

// ---------- encore (clap) ----------
// Each tap sends one POST to /encore, fire-and-forget so you can spam it.
// Body mirrors submit_vote so the endpoint can reuse the same model (extra fields are ignored by pydantic).
const clapBtn = $("clap"), clapPops = $("clapPops");
const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
let encoreWarned = false;

function sendClap() {
    fetch(API_URL + "encore", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ session_num: state.session ?? 0, vote: "encore", voter_id: voterId }),
    }).then(r => {
        if (!r.ok && !encoreWarned) { encoreWarned = true; console.warn("Encore endpoint returned", r.status); }
    }).catch(err => {
        if (!encoreWarned) { encoreWarned = true; console.error("Encore request failed:", err); }
    });
}

function popClap() {
    if (reduceMotion || clapPops.childElementCount > 20) return;
    const s = document.createElement("span");
    s.className = "pop";
    s.textContent = "\u{1F44F}";
    s.style.setProperty("--dx", (Math.random() * 90 - 45) + "px");
    s.addEventListener("animationend", () => s.remove());
    clapPops.appendChild(s);
}

function clap() {
    if (!state.encore) return;
    sendClap();
    popClap();
    if (navigator.vibrate) navigator.vibrate(8);
}

clapBtn.addEventListener("pointerdown", e => { e.preventDefault(); clapBtn.classList.add("down"); clap(); });
["pointerup", "pointerleave", "pointercancel"].forEach(ev =>
    clapBtn.addEventListener(ev, () => clapBtn.classList.remove("down")));
clapBtn.addEventListener("contextmenu", e => e.preventDefault());
document.addEventListener("keydown", e => { if (e.key === "c") clap(); });   // desktop testing

// ---------- live updates ----------
const events = new EventSource(API_URL + "events");
events.onopen = () => { el.led.classList.add("on"); console.log("Connected to server"); };
events.onerror = error => { el.led.classList.remove("on"); console.log("SSE connection error. Retrying", error); };
events.onmessage = event => {
    try {
        const data = JSON.parse(event.data);
        console.log("Server update:", data);
        applyServerState(data);
    } catch (e) { console.error("Bad server message:", event.data, e); }
};

render();