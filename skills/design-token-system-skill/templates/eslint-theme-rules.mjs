// Theme lint rules — an ESLint flat-config fragment (ESLint 9+), zero dependencies.
//
// Bans the three escapes a token-based design system must not have:
//   no-hex-color        hex colours outside the base layer
//   no-arbitrary-scale  one-off `text-[13px]` and `z-[1000]` values
//   no-dark-variant     `dark:` outside the base layer — a component takes a tone
//                       or variant, the theme resolves the colour
//
// Usage — merge into `eslint.config.mjs`:
//
//   import { themeRules } from './eslint-theme-rules.mjs'
//
//   export default [
//     // …the existing config (parser, plugins, rules)…
//     ...themeRules({
//       files: ['src/**/*.{ts,tsx}'],
//       baseLayer: ['src/app/globals.css', 'src/components/ui/**'], // raw values and `dark:` live here
//       allow: ['src/components/theme-toggle.tsx'],                // reasoned exceptions
//     }),
//   ]
//
// A single line may opt out with a reason:
//   // eslint-disable-next-line design-tokens/no-hex-color -- brand mark, not a theme colour
//
// (Line comments on purpose: a `/* */` block cannot quote a `**/` glob.)

const HEX_COLOR = /(?<![\w&-])#(?:[0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})(?![0-9a-f])/gi

const ARBITRARY_SCALE =
  /(?<![\w-])(?:text-\[(?:\d+(?:\.\d+)?|\$\{[^}]*\})(?:px|rem|em|pt)\]|z-\[(?:\d+|\$\{[^}]*\})\])(?![\w-])/g

const DARK_VARIANT = /(?<![\w-])dark:(?=[a-z-])/g

const MESSAGES = {
  noHexColor: 'Use a design token instead of a hex colour; raw values belong in the base layer.',
  noArbitraryScale: 'Use a scale token (a text role or a z-index token) instead of a one-off value.',
  noDarkVariant: 'Do not patch per theme; give the component a tone or variant and let the theme resolve it.',
}

/** Report every string literal — or template with its chunks joined — whose raw text matches `pattern`. */
function textRule(pattern, messageId) {
  return {
    meta: { type: 'problem', schema: [], messages: { [messageId]: MESSAGES[messageId] } },
    create(context) {
      const source = context.sourceCode
      const report = (node, text, locate) => {
        for (const match of text.matchAll(pattern)) context.report({ node, loc: locate(node, match.index), messageId })
      }
      return {
        // `text-[13px]` sits entirely inside one literal.
        Literal: (node) =>
          report(node, source.text.slice(node.range[0], node.range[1]), (n, index) => source.getLocFromIndex(n.range[0] + index)),
        // `text-[${size}px]` is split into chunks around the expression; join them with a marker.
        TemplateLiteral: (node) =>
          report(
            node,
            node.quasis.map((quasi) => quasi.value.raw).join('${}'),
            (n) => n.loc.start,
          ),
      }
    },
  }
}

/**
 * @param {object} [options]
 * @param {string[]} [options.files]     Files the rules apply to.
 * @param {string[]} [options.baseLayer] Globs allowed to hold raw colours, scales and `dark:`.
 * @param {string[]} [options.allow]     Reasoned per-file exceptions.
 * @returns {import('eslint').Linter.Config[]}  Spread into `eslint.config.mjs`.
 */
export function themeRules({
  files = ['src/**/*.{js,jsx,mjs,cjs,ts,tsx,mts,cts}'],
  baseLayer = [],
  allow = [],
} = {}) {
  return [
    {
      name: 'design-token-system/theme-rules',
      files,
      ignores: [...baseLayer, ...allow],
      plugins: {
        'design-tokens': {
          rules: {
            'no-hex-color': textRule(HEX_COLOR, 'noHexColor'),
            'no-arbitrary-scale': textRule(ARBITRARY_SCALE, 'noArbitraryScale'),
            'no-dark-variant': textRule(DARK_VARIANT, 'noDarkVariant'),
          },
        },
      },
      rules: {
        'design-tokens/no-hex-color': 'error',
        'design-tokens/no-arbitrary-scale': 'error',
        'design-tokens/no-dark-variant': 'error',
      },
    },
  ]
}
