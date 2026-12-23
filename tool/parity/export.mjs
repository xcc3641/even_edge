// Runs the original Good Rag engine on fixed word widths and records what it
// decides, so test/parity_test.dart can hold the Dart port to it.
//
//   node tool/parity/export.mjs <good-rag clone> <paragraphs.json> > test/fixtures/parity.json
//
// The engine normally measures with a browser canvas. Here a stand-in canvas
// adds up glyph advances (advances.json), so both sides see the same numbers.
import { readFileSync } from 'node:fs';
import { execFileSync } from 'node:child_process';

const [clone, paragraphsPath] = process.argv.slice(2);
const read = (p) => readFileSync(p, 'utf8');
const here = new URL('.', import.meta.url).pathname;
const advances = JSON.parse(read(here + 'advances.json'));

const context = {
  font: '',
  measureText(s) {
    const [, size, family] = /([\d.]+)px (.+)$/.exec(this.font);
    let w = 0;
    for (const c of s) w += (advances[family][c] ?? 0.5) * size;
    return { width: w };
  },
};
const document = { createElement: () => ({ getContext: () => context }) };
const source = ['rag-core.jsxinc', 'runtime.js'].map((f) => read(`${clone}/src/${f}`)).join('\n')
  + '\nvar AutoRag = createAutoRag(false);\n'
  + ['hyph-en.js', 'hyph.js', 'engine.js'].map((f) => read(`${clone}/src/${f}`)).join('\n')
  + '\nreturn GoodRagEngine;';
const engine = new Function('document', 'module', source)(document, undefined);

const paragraphs = [...JSON.parse(read(paragraphsPath)), ...JSON.parse(read(here + 'edge_cases.json'))];
const fonts = [['Georgia', 18], ['Arial', 16]];
const measures = [280, 345, 560];
const settings = [
  { level: 'meticulous' },
  { level: 'natural' },
  { level: 'meticulous', track: 8, space: 12 },
];

const out = {
  source: 'https://github.com/jeanxcrj/good-rag @ '
    + execFileSync('git', ['-C', clone, 'rev-parse', '--short', 'HEAD']).toString().trim(),
  paragraphs: paragraphs.map((p, i) => {
    const [family, em] = fonts[i % fonts.length];
    const font = (width, extra) => ({ font: `normal 400 ${em}px ${family}`, size: em + 'px', letter: '0px', word: 0, width, k: 1, indent: 0, ...extra });
    let tokens, widths;
    const cases = [];
    const run = (S, measure, extra) => {
      const p2 = engine.plan(null, S, font(measure, extra), p.text, 1);
      if (!p2) return;
      tokens = p2.tk; 
      cases.push({
        ...S, measure, ...extra,
        edge: p2.r.edge,
        cost: p2.r.cost,
        costs: p2.r.costs.map((c) => (c === Infinity ? null : c)),
        ends: p2.r.lines.map((l) => l[1]),
        ls: p2.r.fit.map((f) => f.ls),
        ws: p2.r.fit.map((f) => f.ws),
        widths: p2.r.fit.map((f) => f.Leff),
      });
    };
    for (const measure of measures) for (const S of settings) run(S, measure);
    run(settings[0], 345, { indent: em * 1.5 });
    run(settings[0], 345, { pick: 3 });
    context.font = font(0).font;
    widths = tokens.pieces.map((w) => context.measureText(w).width);
    return { source: p.source, text: p.text, font: family, em, space: context.measureText(' ').width,
      pieces: tokens.pieces, joints: tokens.gl, widths, cases };
  }),
};
process.stdout.write(JSON.stringify(out));
