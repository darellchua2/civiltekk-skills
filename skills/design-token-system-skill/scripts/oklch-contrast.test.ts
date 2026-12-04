/**
 * Unit check for scripts/oklch-contrast.ts — `node --test` + `node:assert`, no
 * dependencies. Run: node --test skills/design-token-system-skill/scripts/
 */

import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

import { composite, contrastRatio, meetsFloor, oklchToSrgb, parseColor, relativeLuminance, toHex, type Rgb } from './oklch-contrast.ts';

const WHITE: Rgb = { r: 1, g: 1, b: 1, a: 1 };
const BLACK: Rgb = { r: 0, g: 0, b: 0, a: 1 };

/** [r, g, b, a] rounded to 4 decimals, for shape-insensitive comparisons. */
const channels = (c: Rgb | null): number[] => {
  assert.ok(c, 'colour must parse');
  return [c.r, c.g, c.b, c.a].map((v) => Number(v.toFixed(4)));
};

const bytes = (c: Rgb): number[] => [c.r, c.g, c.b].map((v) => Math.round(v * 255));

test('white on black is 21:1 — the top of the WCAG scale', () => {
  assert.equal(contrastRatio(WHITE, BLACK), 21);
  assert.equal(contrastRatio(BLACK, WHITE), 21, 'the ratio is order-independent');
});

test('a colour on itself is 1:1 — the bottom of the scale', () => {
  const grey = parseColor('#6b7280');
  assert.ok(grey);
  assert.equal(contrastRatio(grey, grey), 1);
  assert.equal(contrastRatio(WHITE, WHITE), 1);
});

test('alpha compositing happens in gamma space: 50 % black over white is a 3.98:1 grey', () => {
  const halfBlack = parseColor('rgb(0 0 0 / 50%)');
  assert.ok(halfBlack);
  const flattened = composite(halfBlack, WHITE);
  assert.deepEqual(channels(flattened), [0.5, 0.5, 0.5, 1], 'the blended channel is the plain average, not a linear-light mix');
  assert.ok(Math.abs(contrastRatio(flattened, WHITE) - 3.98) < 0.01);
});

test('compositing keeps opaque colours and passes alpha through the chain', () => {
  const red = { r: 1, g: 0, b: 0, a: 1 };
  assert.deepEqual(composite(red, WHITE), red);
  const quarter = composite({ r: 1, g: 0, b: 0, a: 0.25 }, WHITE);
  assert.deepEqual(channels(quarter), [1, 0.75, 0.75, 1]);
  const stacked = composite({ r: 0, g: 0, b: 0, a: 0.5 }, { r: 1, g: 0, b: 0, a: 0.5 });
  assert.deepEqual(channels(stacked), [0.3333, 0, 0, 0.75]);
});

test('relative luminance follows WCAG 2.2 (0.04045 threshold)', () => {
  assert.equal(relativeLuminance(WHITE), 1);
  assert.equal(relativeLuminance(BLACK), 0);
  const grey = parseColor('#808080');
  assert.ok(grey);
  assert.ok(Math.abs(relativeLuminance(grey) - 0.2159) < 0.001);
});

test('OKLCH → sRGB matches published reference pairs', () => {
  assert.deepEqual(bytes(oklchToSrgb({ l: 1, c: 0, h: 0, a: 1 })), [255, 255, 255]);
  assert.deepEqual(bytes(oklchToSrgb({ l: 0, c: 0, h: 0, a: 1 })), [0, 0, 0]);
  // sRGB red in OKLCH, to five decimals (Björn Ottosson's reference values).
  assert.deepEqual(bytes(oklchToSrgb({ l: 0.62796, c: 0.25768, h: 29.234, a: 1 })), [255, 0, 0]);
  // The same table rounded to three decimals: green and blue land within a few
  // bytes of their sRGB targets — the precision those inputs carry.
  const near = (actual: Rgb, target: number[]): boolean =>
    [actual.r, actual.g, actual.b].every((v, i) => Math.abs(v * 255 - target[i]) <= 6);
  assert.ok(near(oklchToSrgb({ l: 0.523, c: 0.176, h: 142.5, a: 1 }), [0, 128, 0]), 'sRGB green');
  assert.ok(near(oklchToSrgb({ l: 0.452, c: 0.313, h: 264.05, a: 1 }), [0, 0, 255]), 'sRGB blue');
});

test('out-of-gamut OKLCH is clamped and flagged', () => {
  const outside = oklchToSrgb({ l: 0.95, c: 0.3, h: 120, a: 1 });
  assert.equal(outside.inGamut, false);
  assert.ok([outside.r, outside.g, outside.b].every((v) => v >= 0 && v <= 1));
  assert.equal(oklchToSrgb({ l: 1, c: 0, h: 0, a: 1 }).inGamut, true);
});

test('the parser covers the notations a theme file uses', () => {
  assert.deepEqual(channels(parseColor('#fff')), [1, 1, 1, 1]);
  assert.deepEqual(channels(parseColor('#FFF')), [1, 1, 1, 1]);
  assert.deepEqual(channels(parseColor('#00000000')), [0, 0, 0, 0]);
  assert.deepEqual(channels(parseColor('rgb(255 0 0 / 50%)')), [1, 0, 0, 0.5]);
  assert.deepEqual(channels(parseColor('rgb(255 0 0/50%)')), [1, 0, 0, 0.5], 'the slash may hug its neighbours');
  assert.deepEqual(channels(parseColor('rgba(255, 0, 0, 0.25)')), [1, 0, 0, 0.25], 'legacy comma syntax');
  assert.deepEqual(channels(parseColor('hsla(240, 100%, 50%, 0.5)')), [0, 0, 1, 0.5]);
  assert.deepEqual(channels(parseColor('hsl(0 100% 50%)')), [1, 0, 0, 1]);
  assert.deepEqual(channels(parseColor('hsl(240, 100%, 50%)')), [0, 0, 1, 1]);
  assert.deepEqual(channels(parseColor('oklch(1 0 0)')), [1, 1, 1, 1]);
  assert.deepEqual(channels(parseColor('oklch(100% 0 0 / 0.5)')), [1, 1, 1, 0.5]);
  assert.deepEqual(channels(parseColor('transparent')), [0, 0, 0, 0]);
});

test('the parser fails closed on anything it cannot resolve exactly', () => {
  for (const unsupported of [
    'var(--primary)',
    'var(--primary, #fff)',
    'color-mix(in oklab, red, white)',
    'oklch(from var(--brand) l c h)',
    'okhsl(0.9 0.1 200)',
    'rgb(255 0)',
    '#12',
    'hsl(0.5turn 100% 50%)',
    '',
  ]) {
    assert.equal(parseColor(unsupported), null, `expected null for ${unsupported}`);
  }
});

test('floors compare unrounded ratios', () => {
  assert.equal(meetsFloor(4.5, 4.5), true);
  assert.equal(meetsFloor(4.4999, 4.5), false, '4.499:1 does not meet 4.5:1 (WCAG 2.2, SC 1.4.3)');
  const midGrey = parseColor('#767676');
  const lightGrey = parseColor('#777777');
  assert.ok(midGrey && lightGrey);
  assert.equal(meetsFloor(contrastRatio(midGrey, WHITE), 4.5), true, '#767676 is the lightest AA grey on white');
  assert.equal(meetsFloor(contrastRatio(lightGrey, WHITE), 4.5), false);
});

test('toHex rounds to the nearest byte', () => {
  assert.equal(toHex(composite({ r: 0, g: 0, b: 0, a: 0.5 }, WHITE)), '#808080');
  assert.equal(toHex(WHITE), '#ffffff');
});

test('the CLI exits 0 on a pass, 1 on a floor miss and 2 on a usage error', () => {
  const script = fileURLToPath(new URL('./oklch-contrast.ts', import.meta.url));
  const cli = (...args: string[]): { code: number | null; out: string } => {
    const result = spawnSync(process.execPath, [script, ...args], { encoding: 'utf8' });
    return { code: result.status, out: result.stdout.trim() };
  };
  assert.equal(cli('#ffffff', '#000000').out, '21.00:1  #ffffff on #000000');
  assert.equal(cli('#ffffff', '#000000', '--floor', '21').code, 0);
  assert.equal(cli('#ffffff', '#000000', '--floor', '22').code, 1);
  assert.equal(cli('--floor', '4.5', '#767676', '#ffffff').code, 0, 'options may precede the colours');
  // A floor flag without a usable value must not turn the check off.
  assert.equal(cli('--floor', 'abc', '#ffffff', '#000000').code, 2);
  assert.equal(cli('#ffffff', '#000000', '--floor').code, 2);
  assert.equal(cli('var(--x)', '#ffffff').code, 2);
  assert.equal(cli('#ffffff').code, 2);
});
