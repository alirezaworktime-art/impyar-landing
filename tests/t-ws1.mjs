// t-ws1: sales site (WordPress theme impyar) — page, scroll scene, request form, admin list
import { chromium } from 'playwright-core';
import { execFileSync } from 'node:child_process';
const U = process.env.SITE || 'http://127.0.0.1:8090';
let n = 0, bad = 0;
const ok = (c, m) => { n++; if (!c) { bad++; console.log('FAIL', m); } };
const php = code => execFileSync('php', ['-r', `define('WP_USE_THEMES',false); require '/home/claude/ws/wp/wp-load.php'; ${code}`], { encoding: 'utf8' });
const st = async u => { for (let i = 0; i < 3; i++) { try { const r = await fetch(u, { headers: { Connection: 'close' } }); await r.arrayBuffer(); return r.status; } catch (e) { await new Promise(r => setTimeout(r, 300)); } } return -1; };
const b = await chromium.launch({ executablePath: '/usr/bin/google-chrome', args: ['--no-sandbox'] });
const errs = [];
const page = async vp => { const c = await b.newContext({ viewport: vp }); const p = await c.newPage(); p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); }); await p.goto(U + '/', { waitUntil: 'networkidle' }); return p; };

// --- page
const html = await (await fetch(U + '/')).text();
ok(html.includes('dir="rtl"'), 'rtl');
ok(html.includes('tel:+989124390969'), 'tel link');
ok(html.includes('آی ام پی یار') && !html.includes('ایمپ‌یار'), 'brand name');
for (const ph of ['clinic-room', 'tablet-scan', 'implant-model', 'implant-hand']) ok(html.includes('/assets/photos/' + ph + '.webp') && (await st(U + '/wp-content/themes/impyar/assets/photos/' + ph + '.webp')) === 200, 'photo ' + ph);
for (const fr of ['f000', 'f031', 'f063']) ok((await st(U + '/wp-content/themes/impyar/assets/seq/' + fr + '.webp')) === 200, 'frame ' + fr);
ok((await st(U + '/wp-content/themes/impyar/assets/seq/f064.webp')) === 404, 'exactly 64 frames');
ok(html.includes('https://wa.me/989124390969'), 'whatsapp link');
ok(html.includes('https://t.me/+989124390969'), 'telegram link');
ok((html.match(/data-copy="09124390969"/g) || []).length === 2, 'eitaa + bale copy buttons');
ok(!/fonts\.googleapis|cdn\.|cloudflare|gstatic/.test(html), 'no outside resources');
ok(!html.includes('name="generator"'), 'no generator tag');
ok((html.match(/class="panel[ "]/g) || []).length === 6, '6 panels');
for (const a of ['/wp-content/themes/impyar/assets/vazirmatn.woff2', '/wp-content/themes/impyar/assets/app.js', '/wp-content/themes/impyar/assets/logo.svg', '/wp-content/themes/impyar/style.css']) ok((await st(U + a)) === 200, 'asset ' + a);

// --- scroll scene (desktop + mobile)
for (const vp of [{ width: 1366, height: 768 }, { width: 390, height: 780 }]) {
  const p = await page(vp);
  ok(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), 'no sideways scroll ' + vp.width);
  const span = await p.evaluate(() => document.getElementById('journey').offsetHeight - innerHeight);
  const at = async f => { await p.evaluate(y => scrollTo({ top: y, behavior: 'instant' }), Math.round(span * f)); await p.waitForTimeout(450);
    return p.evaluate(() => { const cv = document.getElementById('seq'); const d = cv.getContext('2d').getImageData(0, 0, cv.width, cv.height).data; let lit = 0; for (let i = 3; i < d.length; i += 4000) if (d[i] > 0) lit++;
      return { on: [...document.querySelectorAll('.panel')].findIndex(x => x.classList.contains('is-on')), ons: document.querySelectorAll('.panel.is-on').length, frame: +cv.getAttribute('data-frame'), lit,
      stop: [...document.querySelectorAll('.gauge button')].findIndex(x => x.classList.contains('is-on')), sticky: Math.round(document.querySelector('.stage').getBoundingClientRect().top) }; }); };
  await p.waitForFunction(() => document.getElementById('seq').getAttribute('data-frame') !== null, null, { timeout: 15000 });
  let s = await at(0); ok(s.on === 0 && s.ons === 1 && s.frame === 0 && s.lit > 50 && s.stop === -1, 'start state ' + vp.width + ' ' + JSON.stringify(s));
  s = await at(0.2); ok(s.on === 1 && s.frame === 13 && s.stop === 0, 'step 1 plan ' + vp.width);
  s = await at(0.49); ok(s.on === 2 && s.frame === 31 && s.sticky === 0, 'step 2 fixture ' + vp.width);
  s = await at(0.6); ok(s.on === 3 && s.frame === 38, 'step 3 healing ' + vp.width);
  s = await at(0.8); ok(s.on === 4 && s.frame === 50, 'step 4 abutment ' + vp.width);
  s = await at(1); ok(s.on === 5 && s.frame === 63 && s.lit > 50 && s.stop === 4, 'step 5 crown ' + vp.width);
  await p.waitForFunction(() => document.getElementById('seq').getAttribute('data-drawn') === '63', null, { timeout: 20000 }).then(() => ok(true, 'x'), () => ok(false, 'last frame really drawn ' + vp.width));
  s = await at(0.2); ok(s.on === 1 && s.frame === 13, 'scrolling back undoes it ' + vp.width);
  // gauge button jumps to its step
  await p.click('.gauge button[data-go="4"]'); await p.waitForTimeout(1800);
  ok(await p.evaluate(() => document.querySelector('.panel[data-i="4"]').classList.contains('is-on')), 'gauge jump ' + vp.width);
  // header button goes to the form
  await p.click('.top .btn'); await p.waitForTimeout(1800);
  ok(await p.evaluate(() => { const r = document.getElementById('order').getBoundingClientRect(); return r.top < innerHeight / 2 && r.bottom > 0; }), 'request button reaches form ' + vp.width);
  await p.context().close();
}

// --- reduced motion: everything readable, final state drawn
{ const c = await b.newContext({ viewport: { width: 1366, height: 768 }, reducedMotion: 'reduce' }); const p = await c.newPage(); await p.goto(U + '/', { waitUntil: 'networkidle' }); await p.waitForTimeout(800);
  const r = await p.evaluate(() => ({ vis: [...document.querySelectorAll('.panel')].filter(x => getComputedStyle(x).opacity === '1' && getComputedStyle(x).visibility === 'visible').length, pos: getComputedStyle(document.querySelector('.stage')).position, crown: document.getElementById('seq').getAttribute('data-frame') }));
  ok(r.vis === 6 && r.pos === 'static' && r.crown === '63', 'reduced motion ' + JSON.stringify(r)); await c.close(); }
// --- no script: all text present
{ const c = await b.newContext({ javaScriptEnabled: false }); const p = await c.newPage(); await p.goto(U + '/');
  ok(await p.evaluate(() => [...document.querySelectorAll('.panel')].every(x => x.getBoundingClientRect().height > 0)), 'no-js panels visible'); await c.close(); }

// --- request form
const count = () => +php(`echo wp_count_posts('impyar_lead')->private;`);
php(`global $wpdb; $wpdb->query("DELETE FROM $wpdb->options WHERE option_name LIKE '%impyar_rl_%'"); wp_cache_flush();`);
const c0 = count();
{ const p = await page({ width: 1366, height: 768 });
  await p.evaluate(() => document.getElementById('order').scrollIntoView());
  await p.click('#leadForm button[type=submit]');
  ok((await p.textContent('#leadMsg')).includes('نام'), 'empty name refused');
  await p.fill('[name=name]', 'دکتر آزمایشی'); await p.fill('[name=phone]', '123');
  await p.click('#leadForm button[type=submit]');
  ok((await p.textContent('#leadMsg')).includes('موبایل'), 'short phone refused');
  ok(count() === c0, 'nothing saved yet');
  await p.fill('[name=phone]', '۰۹۱۲ ۱۲۳ ۴۵۶۷'); await p.fill('[name=clinic]', 'کلینیک نمونه'); await p.fill('[name=city]', 'تهران'); await p.fill('[name=note]', 'سه یونیت <script>alert(1)</script>');
  await p.waitForTimeout(3200);
  await p.click('#leadForm button[type=submit]'); await p.waitForSelector('#leadForm.is-sent', { timeout: 8000 });
  ok((await p.textContent('#leadMsg')).includes('ثبت شد'), 'success message');
  ok(count() === c0 + 1, 'request saved');
  const row = JSON.parse(php(`$q=get_posts(array('post_type'=>'impyar_lead','post_status'=>'private','numberposts'=>1)); $p=$q[0]; echo json_encode(array('t'=>$p->post_title,'ph'=>get_post_meta($p->ID,'_impyar_phone',true),'c'=>get_post_meta($p->ID,'_impyar_city',true),'n'=>get_post_meta($p->ID,'_impyar_note',true)));`));
  ok(row.t === 'دکتر آزمایشی — کلینیک نمونه' && row.ph === '09121234567' && row.c === 'تهران', 'saved fields ' + JSON.stringify(row));
  ok(!row.n.includes('<script'), 'note cleaned');
  await p.context().close(); }
// --- API guards
const post = async body => { const r = await fetch(U + '/wp-json/impyar/v1/lead', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) }); return { s: r.status, j: await r.json() }; };
let r = await post({ name: 'ربات', phone: '09121234567' }); ok(r.s === 400 && !r.j.ok, 'no token refused');
r = await post({ name: 'ربات', phone: '09121234567', t: 1, k: 'x' }); ok(r.s === 400, 'bad token refused');
const tk = JSON.parse(html.match(/var IMPYAR = (\{.*?\});/)[1]);
r = await post({ name: 'ربات', phone: '09121234567', t: tk.t, k: tk.k, website: 'http://spam' }); ok(r.j.ok === true && count() === c0 + 1, 'honeypot: accepted but not saved');
// rate limit: 5 per hour per address (1 used above)
let last; for (let i = 0; i < 6; i++) last = await post({ name: 'تست تکرار', phone: '09121234567', t: tk.t, k: tk.k });
ok(last.s === 429 && count() === c0 + 5, 'rate limit after 5 (' + (count() - c0) + ')');
// --- privacy: requests are not public
ok((await st(U + '/wp-json/wp/v2/impyar_lead')) === 404, 'requests not in public API');
ok((await st(U + '/wp-json/wp/v2/users')) === 404, 'users not listed');
ok((await st(U + '/?post_type=impyar_lead')) !== 200 || !(await (await fetch(U + '/?post_type=impyar_lead')).text()).includes('دکتر آزمایشی'), 'requests not on site');
ok(!(await (await fetch(U + '/?s=' + encodeURIComponent('آزمایشی'))).text()).includes('09121234567'), 'requests not in search');
// --- admin: list columns
const adm = php(`wp_set_current_user(1); $c=apply_filters('manage_impyar_lead_posts_columns',array('cb'=>'x')); echo implode(',',array_keys($c)); ob_start(); $q=get_posts(array('post_type'=>'impyar_lead','post_status'=>'private','numberposts'=>1,'order'=>'ASC')); do_action('manage_impyar_lead_posts_custom_column','l_phone',$q[0]->ID); echo '|'.ob_get_clean();`);
ok(adm.includes('l_phone') && adm.includes('09121234567'), 'admin columns');
ok(php(`echo post_type_exists('impyar_lead') && !get_post_type_object('impyar_lead')->public ? 'y':'n';`) === 'y', 'lead type private');
// --- 404 + plain page
ok((await st(U + '/nothing-here/')) === 404, '404 status');
ok(errs.length === 0, 'console errors: ' + errs.join(' | '));
await b.close();
console.log(bad ? `t-ws1: ${bad} FAILED of ${n}` : `t-ws1: ALL OK (${n} checks)`);
process.exit(bad ? 1 : 0);
