// @vitest-environment node
/**
 * The ONE contrast test: every colour pair the design system promises, checked
 * against its floor for every theme. Copy this file into the app (for example
 * `src/app/__tests__/theme-contrast.test.ts`), then:
 *   1. Point `./oklch-contrast.ts` at the design-token-system-skill copy of
 *      `scripts/oklch-contrast.ts`, or copy that file next to this test.
 *   2. Set THEME_CSS (or the default path) and list every theme block in THEMES.
 *   3. Edit PAIRS to the tokens the app actually renders — add pairs here,
 *      never write a second contrast test per component.
 * Run with `npx vitest run theme-contrast`.
 */

import { readFileSync } from 'node:fs'
import { resolve } from 'node:path'
import { describe, expect, it } from 'vitest'

import { composite, contrastRatio, parseColor, type Rgb } from './oklch-contrast.ts'

/** The stylesheet that holds the theme blocks. Override with THEME_CSS=<path>. */
const THEME_CSS = process.env.THEME_CSS ?? resolve(process.cwd(), 'src/app/globals.css')

/** One entry per theme block. Add `[data-theme="…"]` selectors when they exist. */
const THEMES = [':root', '.dark']

/** The page background; translucent tokens are flattened over it before measuring. */
const PAGE = '--background'

/** WCAG 2.2: 4.5:1 for text (SC 1.4.3), 3:1 for UI parts and boundaries (SC 1.4.11). */
const FLOORS = { text: 4.5, ui: 3 }

interface Pair {
  /** Shown in the failure message. */
  name: string
  /** Token (or literal colour) used as the foreground. */
  fg: string
  /** Token (or literal colour) used as the background. */
  bg: string
  /** Minimum contrast ratio, compared unrounded. */
  min: number
}

/** Every pair the UI may render. Add the tones and tokens the app defines. */
const PAIRS: Pair[] = [
  { name: 'body text', fg: '--foreground', bg: PAGE, min: FLOORS.text },
  { name: 'muted text', fg: '--muted-foreground', bg: PAGE, min: FLOORS.text },
  { name: 'primary button label', fg: '--primary-foreground', bg: '--primary', min: FLOORS.text },
  { name: 'destructive button label', fg: '--destructive-foreground', bg: '--destructive', min: FLOORS.text },
  { name: 'input border', fg: '--input', bg: PAGE, min: FLOORS.ui },
  { name: 'focus ring', fg: '--ring', bg: PAGE, min: FLOORS.ui },
  // Five roles per status tone.
  ...['success', 'warning', 'danger', 'info', 'running', 'neutral'].flatMap((tone): Pair[] => [
    { name: `${tone} text on page`, fg: `--tone-${tone}-text`, bg: PAGE, min: FLOORS.text },
    { name: `${tone} text on subtle`, fg: `--tone-${tone}-text`, bg: `--tone-${tone}-subtle`, min: FLOORS.text },
    { name: `${tone} label on solid`, fg: `--tone-${tone}-on-solid`, bg: `--tone-${tone}-solid`, min: FLOORS.text },
    { name: `${tone} solid vs page`, fg: `--tone-${tone}-solid`, bg: PAGE, min: FLOORS.ui },
    { name: `${tone} border vs page`, fg: `--tone-${tone}-border`, bg: PAGE, min: FLOORS.ui },
  ]),
]

type Theme = Map<string, string>

/** Declarations of every listed top-level block. Anything missing is simply absent. */
function readThemes(css: string, selectors: readonly string[]): Record<string, Theme> {
  const source = css.replace(/\/\*[\s\S]*?\*\//g, '')
  const themes: Record<string, Theme> = {}
  // Innermost `{ … }` blocks only: a theme block holds declarations, not nested rules.
  for (const [, rawSelector, body] of source.matchAll(/([^{}]+)\{([^{}]*)\}/g)) {
    // The captured text runs back to the previous brace or at-rule; the selector is its last statement.
    const name = rawSelector.split(/[;}]/).pop()?.trim() ?? ''
    if (!selectors.includes(name)) continue
    const theme = (themes[name] ??= new Map<string, string>())
    for (const [, token, value] of body.matchAll(/(--[\w-]+)\s*:\s*([^;]+);/g)) theme.set(token, value.trim())
  }
  return themes
}

/** A theme is its own declarations layered over the first (base) theme's — CSS inheritance. */
function themeOf(selector: string): Theme {
  const theme = themes[selector]
  if (!theme) throw new Error(`${selector} block not found in ${THEME_CSS}`)
  const [base] = THEMES
  if (selector === base) return theme
  const merged = new Map(themes[base])
  for (const [token, value] of theme) merged.set(token, value)
  return merged
}

/** Resolve a token to a colour, following `var()` chains inside the theme. Fails loudly. */
function colorOf(token: string, theme: Theme, seen = new Set<string>()): Rgb {
  if (seen.has(token)) throw new Error(`circular var() reference at ${token}`)
  if (!token.startsWith('--')) {
    const literal = parseColor(token)
    if (!literal) throw new Error(`cannot parse colour "${token}"`)
    return literal
  }
  const raw = theme.get(token)
  if (raw === undefined) throw new Error(`${token} is not defined in this theme block`)
  const ref = /^var\(\s*(--[\w-]+)\s*(?:,\s*(.*?)\s*)?\)$/.exec(raw)
  if (ref) return colorOf(theme.has(ref[1]) ? ref[1] : (ref[2] ?? ''), theme, new Set(seen).add(token))
  const color = parseColor(raw)
  if (!color) {
    throw new Error(`${token}: cannot resolve "${raw}" — only hex, rgb(), hsl(), oklch() and var() chains are supported`)
  }
  return color
}

/** Contrast of a foreground over its background, both flattened over the page. */
function ratioOf(fgToken: string, bgToken: string, theme: Theme): number {
  const bg = composite(colorOf(bgToken, theme), colorOf(PAGE, theme))
  return contrastRatio(composite(colorOf(fgToken, theme), bg), bg)
}

const themes = readThemes(readFileSync(THEME_CSS, 'utf8'), THEMES)

for (const selector of THEMES) {
  describe(`${selector} theme`, () => {
    it('is present in the stylesheet', () => {
      expect(() => themeOf(selector), `${selector} block not found in ${THEME_CSS}`).not.toThrow()
    })

    for (const { name, fg, bg, min } of PAIRS) {
      it(`${name} reaches ${min}:1`, () => {
        const theme = themeOf(selector)
        const ratio = ratioOf(fg, bg, theme)
        expect(
          ratio,
          `${selector} · ${name}: ${ratio.toFixed(2)}:1 (needs ≥ ${min}:1) — ${fg} on ${bg}`,
        ).toBeGreaterThanOrEqual(min)
      })
    }
  })
}
