// npm test — offline checks of the WordPress theme in theme/impyar (no PHP or WordPress needed).
// 1. every file the live page (then impyar.ir, 2026-12-04; now landing.impyar.ir) loads exists in the theme; exactly 64 scroll frames
// 2. no outside resources (fonts/CDNs) in php/css/js
// 3. style.css header: Theme Name impyar + Version
// 4. compares the theme with tests/theme-1.1.0.md5 (the 1.1.0 files that run on landing.impyar.ir) — prints SAME or what changed
import { fileURLToPath } from 'node:url'; import fs from 'node:fs'; import path from 'node:path'; import crypto from 'node:crypto';
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const T = path.join(root, 'theme/impyar');
let n = 0, bad = 0;
const ok = (c, m) => { n++; if (!c) { bad++; console.log('FAIL', m); } };
const walk = d => fs.readdirSync(d, { withFileTypes: true }).flatMap(e => e.isDirectory() ? walk(path.join(d, e.name)) : [path.join(d, e.name)]);
const files = walk(T).map(f => path.relative(T, f).split(path.sep).join('/')).sort();

// 1. files the live page references
const need = ['style.css', 'functions.php', 'header.php', 'footer.php', 'front-page.php', 'index.php', 'screenshot.png',
  'assets/app.js', 'assets/logo.svg', 'assets/vazirmatn.woff2', 'assets/apple-touch-icon.png', 'assets/icon-192.png',
  'assets/photos/clinic-room.webp', 'assets/photos/implant-hand.webp', 'assets/photos/implant-model.webp', 'assets/photos/tablet-scan.webp',
  'assets/photos/CREDITS.txt'];
for (const f of need) ok(files.includes(f), 'missing ' + f);
const frames = files.filter(f => /^assets\/seq\/f\d{3}\.webp$/.test(f));
ok(frames.length === 64, `64 frames (found ${frames.length})`);
for (let i = 0; i < 64; i++) ok(frames.includes(`assets/seq/f${String(i).padStart(3, '0')}.webp`), 'frame ' + i);

// 2. no outside resources
for (const f of files.filter(f => /\.(php|css|js)$/.test(f))) {
  const t = fs.readFileSync(path.join(T, f), 'utf8');
  ok(!/fonts\.googleapis|gstatic|cdnjs|jsdelivr|unpkg|cloudflare/.test(t), 'outside resource in ' + f);
}

// 3. theme header
const css = fs.readFileSync(path.join(T, 'style.css'), 'utf8');
ok(/Theme Name:\s*impyar/.test(css), 'Theme Name impyar');
const ver = (css.match(/Version:\s*([\d.]+)/) || [])[1];
ok(!!ver, 'Version in style.css');
const fp = fs.readFileSync(path.join(T, 'functions.php'), 'utf8');
const fver = (fp.match(/IMPYAR_VER'\s*,\s*'([\d.]+)'/) || [])[1];
if (fver) ok(fver === ver, `functions.php version ${fver} = style.css ${ver}`);

// 4. compare with 1.1.0 (live)
const ref = new Map(fs.readFileSync(path.join(root, 'tests/theme-1.1.0.md5'), 'utf8').trim().split('\n').map(l => { const [h, ...p] = l.split('  '); return [p.join('  '), h]; }));
const md5 = f => crypto.createHash('md5').update(fs.readFileSync(path.join(T, f))).digest('hex');
const changed = files.filter(f => ref.has(f) && ref.get(f) !== md5(f)), added = files.filter(f => !ref.has(f)), gone = [...ref.keys()].filter(f => !files.includes(f));
console.log(changed.length + added.length + gone.length === 0 ? `theme = live 1.1.0 (landing.impyar.ir): SAME (${files.length} files)`
  : `theme differs from live 1.1.0 (landing.impyar.ir): ${changed.length} changed, ${added.length} added, ${gone.length} removed\n` +
    [...changed.map(f => '  changed ' + f), ...added.map(f => '  added   ' + f), ...gone.map(f => '  removed ' + f)].join('\n'));

console.log(bad ? `\n${bad} of ${n} checks FAILED` : `\nALL OK (${n} checks, theme ${ver})`);
process.exit(bad ? 1 : 0);
