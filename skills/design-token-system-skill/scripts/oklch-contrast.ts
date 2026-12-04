/**
 * oklch-contrast.ts — zero-dependency colour maths for theme contrast checks.
 *
 * OKLCH → sRGB, CSS colour parsing, gamma-space alpha compositing and the
 * WCAG 2.2 relative-luminance / contrast-ratio formulas. Node's native type
 * stripping runs this file as-is (Node 22.18+ or 24); there is nothing to install.
 *
 * CLI (spot-check one pair):
 *   node oklch-contrast.ts <foreground> <background> [--floor 4.5]
 * Colours may be hex, rgb(), hsl() or oklch().
 */

import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

/** sRGB colour, gamma-encoded channels in 0..1. */
export interface Rgb {
  r: number;
  g: number;
  b: number;
  a: number;
}

/** OKLCH colour: lightness 0..1, chroma, hue in degrees. */
export interface Oklch {
  l: number;
  c: number;
  h: number;
  a?: number;
}

/** Tolerance for the gamut test: absorbs rounding in published OKLCH values. */
const GAMUT_EPSILON = 1e-4;

const clamp01 = (x: number): number => Math.min(1, Math.max(0, x));

function linearToSrgb(c: number): number {
  const v = clamp01(c);
  return v <= 0.0031308 ? 12.92 * v : 1.055 * Math.pow(v, 1 / 2.4) - 0.055;
}

function srgbToLinear(c: number): number {
  return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
}

/** OKLCH → gamma-encoded sRGB. Out-of-gamut input is clamped and flagged. */
export function oklchToSrgb({ l, c, h, a = 1 }: Oklch): Rgb & { inGamut: boolean } {
  const rad = (h * Math.PI) / 180;
  const aAxis = c * Math.cos(rad);
  const bAxis = c * Math.sin(rad);

  const L = l + 0.3963377774 * aAxis + 0.2158037573 * bAxis;
  const M = l - 0.1055613458 * aAxis - 0.0638541728 * bAxis;
  const S = l - 0.0894841775 * aAxis - 1.291485548 * bAxis;

  const l3 = L * L * L;
  const m3 = M * M * M;
  const s3 = S * S * S;

  // Linear-light sRGB (Björn Ottosson's OKLab → linear sRGB matrix).
  const linR = 4.0767416621 * l3 - 3.3077115913 * m3 + 0.2309699292 * s3;
  const linG = -1.2684380046 * l3 + 2.6097574011 * m3 - 0.3413193965 * s3;
  const linB = -0.0041960863 * l3 - 0.7034186147 * m3 + 1.707614701 * s3;

  const inside = (v: number): boolean => v >= -GAMUT_EPSILON && v <= 1 + GAMUT_EPSILON;

  return {
    r: linearToSrgb(linR),
    g: linearToSrgb(linG),
    b: linearToSrgb(linB),
    a,
    inGamut: inside(linR) && inside(linG) && inside(linB),
  };
}

/**
 * WCAG 2.2 relative luminance of an sRGB colour (0 = black, 1 = white).
 * Alpha is ignored — composite a translucent colour first.
 */
export function relativeLuminance({ r, g, b }: Rgb): number {
  return 0.2126 * srgbToLinear(r) + 0.7152 * srgbToLinear(g) + 0.0722 * srgbToLinear(b);
}

/** WCAG contrast ratio, 1..21, order-independent and UNROUNDED. */
export function contrastRatio(a: Rgb, b: Rgb): number {
  const la = relativeLuminance(a);
  const lb = relativeLuminance(b);
  const [lighter, darker] = la >= lb ? [la, lb] : [lb, la];
  return (lighter + 0.05) / (darker + 0.05);
}

/**
 * Thresholds compare unrounded values: 4.499 fails a 4.5 floor (WCAG 2.2, SC 1.4.3).
 */
export function meetsFloor(ratio: number, floor: number): boolean {
  return ratio >= floor;
}

/**
 * Porter–Duff "over" compositing in gamma-encoded sRGB — the space browsers
 * blend in. `fg` may be translucent; a translucent backdrop is blended too.
 */
export function composite(fg: Rgb, bg: Rgb): Rgb {
  const outA = fg.a + bg.a * (1 - fg.a);
  if (outA === 0) return { r: 0, g: 0, b: 0, a: 0 };
  const over = (f: number, b: number): number => (f * fg.a + b * bg.a * (1 - fg.a)) / outA;
  return { r: over(fg.r, bg.r), g: over(fg.g, bg.g), b: over(fg.b, bg.b), a: outA };
}

const NAMED: Record<string, string> = { transparent: '#0000', black: '#000000', white: '#ffffff' };

function parseHex(hex: string): Rgb | null {
  const m = /^#([0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})$/.exec(hex);
  if (!m) return null;
  let digits = m[1];
  if (digits.length <= 4) digits = [...digits].map((ch) => ch + ch).join('');
  const n = parseInt(digits.slice(0, 6), 16);
  return {
    r: ((n >> 16) & 255) / 255,
    g: ((n >> 8) & 255) / 255,
    b: (n & 255) / 255,
    a: digits.length === 8 ? parseInt(digits.slice(6), 16) / 255 : 1,
  };
}

/** `50%` or `0.5` → 0..1; anything else → null. */
function parseAlpha(token: string): number | null {
  const t = token.trim();
  const m = /^(\d*\.?\d+)(%)?$/.exec(t);
  if (!m) return null;
  return clamp01(parseFloat(m[1]) / (m[2] ? 100 : 1));
}

/** A channel that may be a number, a percentage, or `none` (→ 0). */
function parseChannel(token: string): number | null {
  const t = token.trim();
  if (t === 'none') return 0;
  const m = /^(-?\d*\.?\d+)(%)?$/.exec(t);
  if (!m) return null;
  return parseFloat(m[1]) / (m[2] ? 100 : 1);
}

/**
 * Parse a CSS colour into gamma-encoded sRGB. Supported: `#rgb`, `#rgba`,
 * `#rrggbb`, `#rrggbbaa`, `rgb()` / `rgba()`, `hsl()` / `hsla()`,
 * `oklch()`, and `transparent` / `black` / `white`. Returns null for anything
 * else (`var()`, `color-mix()`, relative colours, other spaces) so callers can
 * fail closed instead of guessing.
 */
export function parseColor(input: string): Rgb | null {
  const s = input.trim().toLowerCase();
  if (Object.hasOwn(NAMED, s)) return parseHex(NAMED[s]);
  if (s.startsWith('#')) return parseHex(s);

  const fn = /^([a-z]+)\((.*)\)$/.exec(s);
  if (!fn) return null;
  const [, name, body] = fn;
  // Modern syntax separates alpha with "/" (spaces optional): rgb(0 0 0/50%).
  const [colorPart, alphaPart] = body.split(/\s*\/\s*/);
  const tokens = colorPart.trim().split(/[\s,]+/).filter(Boolean);
  // Legacy comma syntax carries alpha as a fourth argument: rgba(r, g, b, a).
  const legacyAlpha = alphaPart === undefined && tokens.length === 4 ? tokens.pop() : undefined;
  const alphaText = alphaPart ?? legacyAlpha;
  const a = alphaText === undefined ? 1 : parseAlpha(alphaText);
  if (a === null || tokens.length !== 3) return null;

  switch (name) {
    case 'rgb':
    case 'rgba': {
      const [r, g, b] = tokens.map(parseChannel);
      if (r === null || g === null || b === null) return null;
      return { r: clamp01(r), g: clamp01(g), b: clamp01(b), a };
    }
    case 'hsl':
    case 'hsla': {
      const h = parseChannel(tokens[0]);
      const sat = clamp01(parseChannel(tokens[1]) ?? NaN);
      const lig = clamp01(parseChannel(tokens[2]) ?? NaN);
      if (h === null || Number.isNaN(sat) || Number.isNaN(lig)) return null;
      const chroma = (1 - Math.abs(2 * lig - 1)) * sat;
      const hue = (((h % 360) + 360) % 360) / 60;
      const x = chroma * (1 - Math.abs((hue % 2) - 1));
      const m = lig - chroma / 2;
      const sector = Math.floor(hue);
      const [rp, gp, bp] =
        sector === 0 ? [chroma, x, 0] :
        sector === 1 ? [x, chroma, 0] :
        sector === 2 ? [0, chroma, x] :
        sector === 3 ? [0, x, chroma] :
        sector === 4 ? [x, 0, chroma] : [chroma, 0, x];
      return { r: rp + m, g: gp + m, b: bp + m, a };
    }
    case 'oklch': {
      const [l, c, h] = tokens.map(parseChannel);
      if (l === null || c === null || h === null) return null;
      return oklchToSrgb({ l, c, h, a });
    }
    default:
      return null;
  }
}

/** `#rrggbb` for reports and messages. */
export function toHex({ r, g, b }: Rgb): string {
  const part = (v: number): string => Math.round(clamp01(v) * 255).toString(16).padStart(2, '0');
  return `#${part(r)}${part(g)}${part(b)}`;
}

/** CLI entry: `node oklch-contrast.ts <fg> <bg> [--floor 4.5]` — options may come in any order. */
function main(argv: string[]): number {
  const positional: string[] = [];
  let floor = NaN;
  let floorGiven = false;
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--floor') {
      floorGiven = true;
      floor = parseFloat(argv[++i]);
    } else if (arg.startsWith('--floor=')) {
      floorGiven = true;
      floor = parseFloat(arg.slice('--floor='.length));
    } else positional.push(arg);
  }
  const [fgText, bgText] = positional;
  // A floor flag without a usable value is a usage error, never a silent pass.
  if (!fgText || !bgText || (floorGiven && Number.isNaN(floor))) {
    console.error('usage: node oklch-contrast.ts <foreground> <background> [--floor 4.5]');
    return 2;
  }
  const fg = parseColor(fgText);
  const bg = parseColor(bgText);
  if (!fg || !bg) {
    console.error(`cannot parse "${!fg ? fgText : bgText}" — use hex, rgb(), hsl() or oklch()`);
    return 2;
  }
  const flattened = composite(fg, bg);
  const ratio = contrastRatio(flattened, bg);
  const checked = floorGiven;
  const pass = !checked || meetsFloor(ratio, floor);
  const verdict = checked ? `  ${pass ? 'PASS' : 'FAIL'} (floor ${floor})` : '';
  console.log(`${ratio.toFixed(2)}:1${verdict}  ${fgText} on ${bgText}${fg.a < 1 ? ` → ${toHex(flattened)}` : ''}`);
  return pass ? 0 : 1;
}

/** True when run as `node oklch-contrast.ts …`, false when imported (e.g. by the unit check). */
const entry = process.argv[1];
const isDirectRun = entry !== undefined && resolve(entry) === fileURLToPath(import.meta.url);

if (isDirectRun) process.exitCode = main(process.argv.slice(2));
