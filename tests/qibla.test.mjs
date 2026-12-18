import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';

const src = fs.readFileSync(new URL('../js/app.js', import.meta.url), 'utf8');
const block = src.slice(src.indexOf('/* qibla-core:start */'), src.indexOf('/* qibla-core:end */'));
const q = new Function(block + 'return { calcQiblaAngle, qiblaDistanceKm, shortestTurn, headingFromEvent };')();

test('angle Qibla depuis Tunis (~112°)', () => assert.ok(Math.abs(q.calcQiblaAngle(36.8, 10.18) - 112) < 2));
test('distance Tunis - La Mecque (~3300 km)', () => assert.ok(Math.abs(q.qiblaDistanceKm(36.8, 10.18) - 3300) < 150));
test('rotation par le chemin le plus court', () => {
  assert.equal(q.shortestTurn(350, 10), 20);
  assert.equal(q.shortestTurn(10, 350), -20);
});
test('cap iPhone', () => assert.equal(q.headingFromEvent({ webkitCompassHeading: 0 }, 0), 0));
test('cap Android absolu, corrigé si l\'écran est tourné', () => {
  assert.equal(q.headingFromEvent({ absolute: true, alpha: 90 }, 0), 270);
  assert.equal(q.headingFromEvent({ absolute: true, alpha: 90 }, 90), 0);
});
test('capteur relatif ou vide : ignoré', () => {
  assert.equal(q.headingFromEvent({ absolute: false, alpha: 90 }, 0), null);
  assert.equal(q.headingFromEvent({ absolute: true, alpha: null }, 0), null);
});
