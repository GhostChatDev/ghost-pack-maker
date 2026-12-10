// Pack Master — view and input. All rules live in rules.js.
import {
  ATLAS, newRun, dims, select, trim, rotate, canPlace, place, pickup,
  nextLevel, getSprite,
} from './rules.js';

const $ = (id) => document.getElementById(id);
const canvas = $('atlas'), ctx = canvas.getContext('2d');
const HUES = ['#2DD4BF', '#E879F9', '#F59E0B', '#60A5FA'];
const CELL = canvas.width / ATLAS;
const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;

let S = newRun(Date.now() & 0xffff);
let phase = 'start'; // start | play | paused | clear | lost
let best = Number(localStorage.getItem('packmaster.best') || 0);
let muted = localStorage.getItem('packmaster.muted') === '1';
let hover = null; // {x,y} atlas cell under the pointer
let flash = 0, shake = 0;

// --- sound: tiny WebAudio blips, started only after a user gesture ---
let ac = null;
function beep(freq, dur, type) {
  if (muted) return;
  try {
    ac = ac || new (window.AudioContext || window.webkitAudioContext)();
    if (ac.state === 'suspended') ac.resume();
    const o = ac.createOscillator(), g = ac.createGain();
    o.type = type || 'square'; o.frequency.value = freq;
    g.gain.setValueAtTime(0.08, ac.currentTime);
    g.gain.exponentialRampToValueAtTime(0.001, ac.currentTime + dur);
    o.connect(g).connect(ac.destination);
    o.start(); o.stop(ac.currentTime + dur);
  } catch (e) { /* audio unavailable: play silent */ }
}

function saveBest() {
  if (S.score > best) { best = S.score; localStorage.setItem('packmaster.best', String(best)); }
}

// --- drawing ---------------------------------------------------------
function drawSprite(g, sp, x, y, w, h, alpha) {
  g.globalAlpha = alpha == null ? 1 : alpha;
  const col = HUES[sp.hue];
  if (!sp.trimmed) { // padding shown as a faint hatched margin
    g.fillStyle = col; g.globalAlpha = (alpha == null ? 1 : alpha) * 0.18;
    g.fillRect(x, y, w, h);
    g.globalAlpha = alpha == null ? 1 : alpha;
    const pl = sp.rotated ? sp.padT : sp.padL, pt = sp.rotated ? sp.padL : sp.padT;
    const cw = sp.rotated ? sp.coreH : sp.coreW, ch = sp.rotated ? sp.coreW : sp.coreH;
    const s = w / (sp.rotated ? sp.coreH + sp.padT + sp.padB : sp.coreW + sp.padL + sp.padR);
    g.fillStyle = col;
    g.fillRect(x + pl * s, y + pt * s, cw * s, ch * s);
  } else {
    g.fillStyle = col; g.fillRect(x, y, w, h);
  }
  // pixel detail: darker checker so it reads as a sprite, not a plain box
  g.fillStyle = 'rgba(0,0,0,.22)';
  const step = Math.max(4, Math.min(w, h) / 4);
  for (let yy = y; yy < y + h - 1; yy += step * 2)
    for (let xx = x + ((Math.round((yy - y) / step) % 2) ? step : 0); xx < x + w - 1; xx += step * 2)
      g.fillRect(xx, yy, Math.min(step, x + w - xx), Math.min(step, y + h - yy));
  g.globalAlpha = 1;
}

function draw() {
  const t = performance.now();
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.clearRect(0, 0, canvas.width, canvas.height);
  if (shake > 0 && !reduced) {
    const m = shake * shake * 6;
    ctx.translate((Math.random() * 2 - 1) * m, (Math.random() * 2 - 1) * m);
    shake = Math.max(0, shake - 0.05);
  }
  ctx.strokeStyle = '#2A3350'; ctx.lineWidth = 1;
  for (let i = 0; i <= ATLAS; i++) {
    ctx.beginPath(); ctx.moveTo(i * CELL + .5, 0); ctx.lineTo(i * CELL + .5, canvas.height); ctx.stroke();
    ctx.beginPath(); ctx.moveTo(0, i * CELL + .5); ctx.lineTo(canvas.width, i * CELL + .5); ctx.stroke();
  }
  for (const sp of S.sprites) {
    if (sp.x === null) continue;
    const d = dims(sp);
    drawSprite(ctx, sp, sp.x * CELL, sp.y * CELL, d.w * CELL, d.h * CELL, 1);
  }
  const sel = S.selected != null ? getSprite(S, S.selected) : null;
  if (phase === 'play' && sel && sel.x === null && hover) {
    const d = dims(sel);
    const ok = canPlace(S, sel.id, hover.x, hover.y);
    drawSprite(ctx, sel, hover.x * CELL, hover.y * CELL, d.w * CELL, d.h * CELL, 0.55);
    ctx.strokeStyle = ok ? '#2DD4BF' : '#F87171';
    ctx.lineWidth = 3;
    ctx.strokeRect(hover.x * CELL + 1.5, hover.y * CELL + 1.5, d.w * CELL - 3, d.h * CELL - 3);
    if (!ok) { // outline X so danger is not colour alone
      ctx.beginPath();
      ctx.moveTo(hover.x * CELL + 6, hover.y * CELL + 6);
      ctx.lineTo((hover.x + d.w) * CELL - 6, (hover.y + d.h) * CELL - 6);
      ctx.moveTo((hover.x + d.w) * CELL - 6, hover.y * CELL + 6);
      ctx.lineTo(hover.x * CELL + 6, (hover.y + d.h) * CELL - 6);
      ctx.stroke();
    }
  }
  if (flash > 0 && !reduced) {
    ctx.fillStyle = 'rgba(45,212,191,' + (flash * 0.25) + ')';
    ctx.fillRect(0, 0, canvas.width, canvas.height);
    flash = Math.max(0, flash - 0.06);
  }
  requestAnimationFrame(draw);
}

// --- tray ------------------------------------------------------------
// Slot buttons persist for the whole level: only their look is updated,
// so a click never lands on a button that was just thrown away.
let trayIds = '';
function renderTray() {
  const slots = $('slots');
  const ids = S.sprites.map((sp) => sp.id).join(',');
  if (ids !== trayIds) {
    trayIds = ids;
    slots.textContent = '';
    for (const sp of S.sprites) {
      const b = document.createElement('button');
      b.type = 'button';
      b.dataset.sprite = String(sp.id);
      b.setAttribute('aria-label', 'Sprite ' + (sp.id + 1));
      b.appendChild(document.createElement('canvas'));
      b.addEventListener('click', () => {
        if (phase !== 'play') { $('hint').textContent = 'Press RESUME or START first.'; return; }
        const cur = getSprite(S, sp.id);
        if (cur.x !== null) { if (pickup(S, sp.id)) { beep(220, .08); shake = .4; refresh(); } }
        else { select(S, sp.id); beep(440, .05); refresh(); }
      });
      slots.appendChild(b);
    }
  }
  for (const b of slots.children) {
    const sp = getSprite(S, Number(b.dataset.sprite));
    b.className = 'slot' + (sp.id === S.selected ? ' selected' : '') + (sp.x !== null ? ' placed' : '');
    const d = dims(sp);
    const c = b.firstChild;
    const scale = Math.min(44 / d.w, 44 / d.h);
    c.width = Math.max(8, Math.round(d.w * scale));
    c.height = Math.max(8, Math.round(d.h * scale));
    drawSprite(c.getContext('2d'), sp, 0, 0, c.width, c.height, 1);
  }
  const sel = S.selected != null ? getSprite(S, S.selected) : null;
  const canEdit = phase === 'play' && sel && sel.x === null;
  $('trimBtn').classList.toggle('inactive', !(canEdit && !sel.trimmed));
  $('rotateBtn').classList.toggle('inactive', !canEdit);
}

function refresh() {
  $('levelLabel').textContent = 'LEVEL ' + S.level;
  $('scoreLabel').textContent = String(S.score);
  $('bestLabel').textContent = 'BEST ' + best;
  $('movesLabel').textContent = 'MOVES ' + S.moves;
  renderTray();
  const ev = S.lastEvent;
  if (ev && ev.kind === 'blocked') { $('hint').textContent = 'No room there — it must fit inside the grid with no overlap.'; shake = .6; beep(110, .12, 'sawtooth'); }
  else if (S.status === 'levelClear') onClear();
  else if (S.status === 'lost') onLost();
}

// --- overlays --------------------------------------------------------
function overlay(title, text, btn, fn) {
  $('overlayTitle').textContent = title;
  $('overlayText').textContent = text;
  $('overlayBtn').textContent = btn;
  $('overlayBtn').onclick = () => { beep(660, .07); fn(); };
  $('overlay').classList.remove('hidden');
}
const hideOverlay = () => $('overlay').classList.add('hidden');

function onClear() {
  phase = 'clear'; saveBest(); flash = 1; beep(880, .15); setTimeout(() => beep(1320, .2), 120);
  const i = S.clearInfo;
  overlay('ATLAS PACKED',
    'Stored ' + i.stored + ' units, only ' + i.core + ' are real pixels.\n' +
    'Efficiency ' + Math.round(i.efficiency * 100) + '% · tightness ' + Math.round(i.tightness * 100) + '%\n' +
    '+' + i.points + ' points · total ' + S.score,
    'NEXT LEVEL', () => { nextLevel(S); phase = 'play'; hideOverlay(); refresh(); });
}
function onLost() {
  phase = 'lost'; saveBest(); shake = 1; beep(90, .4, 'sawtooth');
  overlay('OUT OF MOVES', 'Score ' + S.score + ' · best ' + best +
    '\nTrim before you place: padding you keep is memory you waste.',
    'RESTART', restart);
}
function restart() {
  S = newRun((Date.now() ^ (Math.random() * 0xffff)) & 0xffff);
  phase = 'play'; hideOverlay(); refresh();
}

// --- input -----------------------------------------------------------
function cellFromEvent(e) {
  const r = canvas.getBoundingClientRect();
  return {
    x: Math.floor((e.clientX - r.left) / r.width * ATLAS),
    y: Math.floor((e.clientY - r.top) / r.height * ATLAS),
  };
}
canvas.addEventListener('pointermove', (e) => { hover = cellFromEvent(e); });
canvas.addEventListener('pointerleave', () => { hover = null; });
canvas.addEventListener('pointercancel', () => { hover = null; });
canvas.addEventListener('pointerdown', (e) => {
  e.preventDefault();
  if (phase !== 'play') return;
  const c = cellFromEvent(e); hover = c;
  const hit = S.sprites.find((sp) => {
    if (sp.x === null) return false;
    const d = dims(sp);
    return c.x >= sp.x && c.x < sp.x + d.w && c.y >= sp.y && c.y < sp.y + d.h;
  });
  if (hit) { if (pickup(S, hit.id)) { beep(220, .08); refresh(); } return; }
  const sel = S.selected != null ? getSprite(S, S.selected) : null;
  if (sel && sel.x === null && place(S, sel.id, c.x, c.y)) {
    beep(520, .07); flash = .5; refresh();
  } else refresh();
});
$('trimBtn').addEventListener('click', () => {
  if (phase !== 'play') { $('hint').textContent = 'Press START (or RESUME) first.'; return; }
  if (S.selected != null && trim(S, S.selected)) { beep(760, .06); $('hint').textContent = 'Padding gone — the atlas stores only real pixels now.'; refresh(); }
  else $('hint').textContent = 'Nothing to trim: pick an unplaced sprite with padding from the tray.';
});
$('rotateBtn').addEventListener('click', () => {
  if (phase !== 'play') { $('hint').textContent = 'Press START (or RESUME) first.'; return; }
  if (S.selected != null && rotate(S, S.selected)) { beep(600, .05); $('hint').textContent = 'Rotated — width and height swapped.'; refresh(); }
  else $('hint').textContent = 'Nothing to rotate: pick a sprite that is still in the tray.';
});
$('pauseBtn').addEventListener('click', () => {
  if (phase === 'play') {
    phase = 'paused';
    overlay('PAUSED', 'Score ' + S.score + ' · level ' + S.level, 'RESUME',
      () => { phase = 'play'; hideOverlay(); });
  } else if (phase === 'paused') { phase = 'play'; hideOverlay(); }
  else {
    $('hint').textContent = phase === 'start'
      ? 'Nothing to pause yet — press START.'
      : 'The round is over — press ' + $('overlayBtn').textContent + ' to keep going.';
  }
});
$('muteBtn').addEventListener('click', () => {
  muted = !muted;
  localStorage.setItem('packmaster.muted', muted ? '1' : '0');
  $('muteBtn').textContent = muted ? 'SOUND OFF' : 'SOUND ON';
});
document.addEventListener('keydown', (e) => {
  if (e.key === 't' || e.key === 'T') $('trimBtn').click();
  if (e.key === 'r' || e.key === 'R') { if (phase === 'lost') restart(); else $('rotateBtn').click(); }
  if (e.key === 'p' || e.key === 'P' || e.key === 'Escape') { if (phase === 'play') $('pauseBtn').click(); }
  if ((e.key === ' ' || e.key === 'Enter') && !$('overlay').classList.contains('hidden')) { e.preventDefault(); $('overlayBtn').click(); }
});
document.addEventListener('visibilitychange', () => {
  if (document.hidden && phase === 'play') $('pauseBtn').click();
});

// --- boot ------------------------------------------------------------
$('muteBtn').textContent = muted ? 'SOUND OFF' : 'SOUND ON';
overlay('PACK MASTER',
  'Every sprite ships with transparent padding — wasted texture memory.\n' +
  'TRIM the fat, ROTATE to fit, tap the grid to place. Pick a sprite back up by tapping it.\n' +
  'Pack them all before your moves run out. Tighter packing = more points.',
  'START', () => { phase = 'play'; hideOverlay(); refresh(); });
refresh();
requestAnimationFrame(draw);
