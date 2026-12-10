// Node test for Pack Master rules: node --test game/rules.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  ATLAS, newRun, dims, select, trim, rotate, canPlace, place, pickup,
  levelScore, nextLevel, getSprite,
} from './rules.js';

test('same seed makes the same run', () => {
  const a = newRun(12345), b = newRun(12345), c = newRun(54321);
  assert.deepEqual(a.sprites, b.sprites);
  assert.notDeepEqual(a.sprites, c.sprites);
});

test('trim removes padding and never grows a sprite', () => {
  const s = newRun(7);
  const sp = s.sprites[0];
  sp.padL = 1; sp.padR = 1; sp.padT = 1; sp.padB = 1;
  const before = dims(sp);
  assert.equal(trim(s, sp.id), true);
  const after = dims(sp);
  assert.equal(after.w, sp.coreW);
  assert.equal(after.h, sp.coreH);
  assert.ok(after.w <= before.w && after.h <= before.h);
  assert.equal(trim(s, sp.id), false); // already trimmed
});

test('rotate swaps width and height', () => {
  const s = newRun(9);
  const sp = s.sprites.find((o) => o.coreW !== o.coreH) || s.sprites[0];
  const d0 = dims(sp);
  assert.equal(rotate(s, sp.id), true);
  const d1 = dims(sp);
  assert.equal(d1.w, d0.h);
  assert.equal(d1.h, d0.w);
});

test('cannot place outside the atlas or on top of another sprite', () => {
  const s = newRun(3);
  const sp = s.sprites[0];
  trim(s, sp.id);
  const d = dims(sp);
  assert.equal(canPlace(s, sp.id, ATLAS - d.w + 1, 0), false);
  assert.equal(canPlace(s, sp.id, -1, 0), false);
  assert.equal(place(s, sp.id, 0, 0), true);
  const other = s.sprites[1];
  trim(s, other.id);
  assert.equal(canPlace(s, other.id, 0, 0), false); // overlap
  assert.equal(place(s, other.id, 0, 0), false);
  assert.equal(other.x, null);
});

test('placed sprites cannot be trimmed or rotated, but can be picked up', () => {
  const s = newRun(3);
  const sp = s.sprites[0];
  place(s, sp.id, 0, 0);
  assert.equal(trim(s, sp.id), false);
  assert.equal(rotate(s, sp.id), false);
  const moves = s.moves;
  assert.equal(pickup(s, sp.id), true);
  assert.equal(sp.x, null);
  assert.equal(s.moves, moves - 1);
  assert.equal(s.selected, sp.id);
});

test('level clears when every sprite is placed, score rewards trimming', () => {
  const packAll = (seed, doTrim) => {
    const s = newRun(seed);
    let y = 0;
    for (const sp of s.sprites) {
      if (doTrim) trim(s, sp.id);
      const d = dims(sp);
      assert.equal(place(s, sp.id, 0, y), true, `seed ${seed} place`);
      y += d.h;
      assert.ok(y <= ATLAS, 'level must be solvable in one column');
    }
    return s;
  };
  const trimmed = packAll(42, true);
  assert.equal(trimmed.status, 'levelClear');
  assert.equal(trimmed.clearInfo.efficiency, 1);
  assert.ok(trimmed.score > 0);
  assert.equal(nextLevel(trimmed), true);
  assert.equal(trimmed.level, 2);
  assert.equal(trimmed.status, 'playing');
  assert.ok(trimmed.sprites.every((sp) => sp.x === null));
});

test('running out of moves loses the run', () => {
  const s = newRun(5);
  s.moves = 1;
  const sp = s.sprites[0];
  place(s, sp.id, 0, 0);
  assert.equal(s.status, 'lost');
  assert.equal(place(s, s.sprites[1].id, 6, 6), false);
});

test('untrimmed padding lowers efficiency and points', () => {
  const s = newRun(11);
  let y = 0;
  for (const sp of s.sprites) {
    const d = dims(sp);
    assert.equal(place(s, sp.id, 0, y), true);
    y += d.h;
  }
  const info = levelScore(s);
  assert.ok(info.stored > info.core, 'this seed must have padding');
  assert.ok(info.efficiency < 1);
  assert.ok(info.points < 150);
});

test('select only picks real sprites while playing', () => {
  const s = newRun(2);
  assert.equal(select(s, s.sprites[0].id), true);
  assert.equal(select(s, 999), false);
  s.status = 'lost';
  assert.equal(select(s, s.sprites[0].id), false);
});
