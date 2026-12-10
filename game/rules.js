// Pack Master — pure game rules, no DOM. Original work for ghost-pack-maker.
// Lesson built into the rules: transparent padding wastes texture memory;
// trim it and pack tight to fit one atlas. Seeded RNG lives inside the state,
// so a run is fully reproducible (the idea we studied in Game-Anything).

export const ATLAS = 12; // atlas is ATLAS x ATLAS units

export function mulberry32(seed) {
  let a = seed >>> 0;
  return function () {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

// RNG state is a plain number inside the game state; advance it in place.
function rand(state) {
  state.rng = (state.rng + 0x6d2b79f5) >>> 0;
  let t = state.rng;
  t = Math.imul(t ^ (t >>> 15), t | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}
const int = (state, lo, hi) => lo + Math.floor(rand(state) * (hi - lo + 1));

export function newRun(seed) {
  const s = {
    seed: seed >>> 0,
    rng: Math.imul(seed >>> 0, 2654435761) >>> 0,
    level: 1,
    score: 0,
    status: 'playing', // playing | levelClear | lost
    sprites: [],
    selected: null,
    moves: 0,
    lastEvent: null,
    clearInfo: null,
  };
  makeLevel(s);
  return s;
}

export function makeLevel(s) {
  const count = Math.min(3 + (s.level - 1), 8);
  const budget = Math.floor(ATLAS * ATLAS * 0.5); // core area cap: solvable
  const sprites = [];
  let area = 0;
  for (let i = 0; i < count; i++) {
    let w = int(s, 2, s.level >= 3 ? 5 : 3);
    let h = int(s, 2, s.level >= 3 ? 5 : 3);
    if (area + w * h > budget) {
      w = 2; h = 2; // shrink to stay inside the budget
      if (area + 4 > budget) break;
    }
    area += w * h;
    const padMax = s.level === 1 ? 1 : 2;
    sprites.push({
      id: i,
      coreW: w, coreH: h,
      padL: int(s, 0, padMax), padR: int(s, 0, padMax),
      padT: int(s, 0, padMax), padB: int(s, 0, padMax),
      trimmed: false, rotated: false,
      x: null, y: null,
      hue: int(s, 0, 3),
    });
  }
  s.sprites = sprites;
  s.selected = sprites.length ? sprites[0].id : null;
  s.moves = sprites.length * 6 + 10;
  s.status = 'playing';
  s.clearInfo = null;
}

export function getSprite(s, id) {
  return s.sprites.find((sp) => sp.id === id) || null;
}

// Stored size = what the atlas actually has to hold (padding included
// until you trim it). Rotation swaps width and height.
export function dims(sp) {
  let w = sp.trimmed ? sp.coreW : sp.coreW + sp.padL + sp.padR;
  let h = sp.trimmed ? sp.coreH : sp.coreH + sp.padT + sp.padB;
  if (sp.rotated) { const t = w; w = h; h = t; }
  return { w, h };
}

export function select(s, id) {
  if (s.status !== 'playing') return false;
  const sp = getSprite(s, id);
  if (!sp) return false;
  s.selected = id;
  return true;
}

export function trim(s, id) {
  if (s.status !== 'playing') return false;
  const sp = getSprite(s, id);
  if (!sp || sp.trimmed || sp.x !== null) return false;
  sp.trimmed = true;
  s.lastEvent = { kind: 'trim', id };
  return true;
}

export function rotate(s, id) {
  if (s.status !== 'playing') return false;
  const sp = getSprite(s, id);
  if (!sp || sp.x !== null) return false;
  sp.rotated = !sp.rotated;
  s.lastEvent = { kind: 'rotate', id };
  return true;
}

export function canPlace(s, id, x, y) {
  const sp = getSprite(s, id);
  if (!sp || sp.x !== null) return false;
  const { w, h } = dims(sp);
  if (!Number.isInteger(x) || !Number.isInteger(y)) return false;
  if (x < 0 || y < 0 || x + w > ATLAS || y + h > ATLAS) return false;
  for (const other of s.sprites) {
    if (other.id === id || other.x === null) continue;
    const d = dims(other);
    if (x < other.x + d.w && other.x < x + w &&
        y < other.y + d.h && other.y < y + h) return false;
  }
  return true;
}

function afterMove(s) {
  if (s.sprites.every((sp) => sp.x !== null)) {
    s.clearInfo = levelScore(s);
    s.score += s.clearInfo.points;
    s.status = 'levelClear';
    s.lastEvent = { kind: 'clear' };
  } else if (s.moves <= 0) {
    s.status = 'lost';
    s.lastEvent = { kind: 'lost' };
  }
}

export function place(s, id, x, y) {
  if (s.status !== 'playing' || s.moves <= 0) return false;
  if (!canPlace(s, id, x, y)) {
    s.lastEvent = { kind: 'blocked', id, x, y };
    return false;
  }
  const sp = getSprite(s, id);
  sp.x = x; sp.y = y;
  s.moves -= 1;
  s.lastEvent = { kind: 'place', id };
  const next = s.sprites.find((o) => o.x === null);
  s.selected = next ? next.id : null;
  afterMove(s);
  return true;
}

export function pickup(s, id) {
  if (s.status !== 'playing' || s.moves <= 0) return false;
  const sp = getSprite(s, id);
  if (!sp || sp.x === null) return false;
  sp.x = null; sp.y = null;
  s.moves -= 1;
  s.selected = id;
  s.lastEvent = { kind: 'pickup', id };
  afterMove(s);
  return true;
}

// The lesson, in numbers: efficiency = core pixels / stored pixels.
// Tightness = core pixels / bounding box of everything you placed.
export function levelScore(s) {
  let core = 0, stored = 0;
  let minX = ATLAS, minY = ATLAS, maxX = 0, maxY = 0;
  for (const sp of s.sprites) {
    const d = dims(sp);
    core += sp.coreW * sp.coreH;
    stored += d.w * d.h;
    if (sp.x !== null) {
      minX = Math.min(minX, sp.x); minY = Math.min(minY, sp.y);
      maxX = Math.max(maxX, sp.x + d.w); maxY = Math.max(maxY, sp.y + d.h);
    }
  }
  const efficiency = stored > 0 ? core / stored : 0;
  const boxArea = Math.max(0, (maxX - minX) * (maxY - minY));
  const tightness = boxArea > 0 ? core / boxArea : 0;
  const points = Math.round(100 * efficiency + 50 * tightness);
  return { core, stored, efficiency, tightness, points };
}

export function nextLevel(s) {
  if (s.status !== 'levelClear') return false;
  s.level += 1;
  makeLevel(s);
  return true;
}
