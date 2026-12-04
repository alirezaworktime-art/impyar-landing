// npm run build — packs theme/impyar into dist/impyar-theme-<version>.zip (the file WordPress takes in
// "Appearance → Themes → Add → Upload") and prints its md5. Uses `zip` if present, else bsdtar (Windows tar.exe).
import { fileURLToPath } from 'node:url'; import { execFileSync } from 'node:child_process'; import fs from 'node:fs'; import path from 'node:path'; import crypto from 'node:crypto';
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const ver = (fs.readFileSync(path.join(root, 'theme/impyar/style.css'), 'utf8').match(/Version:\s*([\d.]+)/) || [])[1] || '0';
const dist = path.join(root, 'dist'); fs.mkdirSync(dist, { recursive: true });
const out = path.join(dist, `impyar-theme-${ver}.zip`); fs.rmSync(out, { force: true });
const cwd = path.join(root, 'theme');
const tries = [['zip', ['-qrX', out, 'impyar']], [process.platform === 'win32' ? 'C:\\Windows\\System32\\tar.exe' : 'bsdtar', ['-a', '-cf', out, 'impyar']]];
let done = false;
for (const [cmd, args] of tries) { try { execFileSync(cmd, args, { cwd, stdio: 'ignore' }); done = fs.existsSync(out); if (done) break; } catch (e) { } }
if (!done) { console.log('no zip tool found (need zip or bsdtar)'); process.exit(1); }
console.log(path.relative(root, out), fs.statSync(out).size, 'bytes, md5', crypto.createHash('md5').update(fs.readFileSync(out)).digest('hex'));
