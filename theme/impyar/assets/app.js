/* impyar sales site: scroll-driven implant scene + request form */
(function () {
  'use strict';
  var $ = function (s, r) { return (r || document).querySelector(s); };
  var $$ = function (s, r) { return Array.prototype.slice.call((r || document).querySelectorAll(s)); };

  /* ---------- scroll scene ---------- */
  var journey = $('#journey');
  var reduce = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  /* panel i is shown while BOUNDS[i] <= p < BOUNDS[i+1] */
  var BOUNDS = [0, 0.12, 0.30, 0.50, 0.66, 0.82, 1.0001];

  function clamp(x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
  function seg(p, a, b) { return clamp((p - a) / (b - a)); }

  if (journey) {
    /* the picture sequence: one rendered frame per scroll position, cross-faded for smooth motion */
    var cv = document.getElementById('seq');
    var ctx = cv && cv.getContext ? cv.getContext('2d') : null;
    var SEQ = window.IMPYAR || {};
    var NF = SEQ.n || 0;
    var frames = [];
    var lastP = 0;
    var pad = function (i) { return ('00' + i).slice(-3); };
    var nearest = function (i) {            /* closest frame that has arrived */
      for (var d = 0; d < NF; d++) {
        if (frames[i - d] && frames[i - d].ok) return frames[i - d];
        if (frames[i + d] && frames[i + d].ok) return frames[i + d];
      }
      return null;
    };
    var paint = function (p) {
      if (!ctx || !NF) return;
      var f = p * (NF - 1), i = Math.floor(f), a = f - i;
      var A = nearest(i);
      if (!A) return;
      ctx.clearRect(0, 0, cv.width, cv.height);
      ctx.globalAlpha = 1; ctx.drawImage(A.img, 0, 0, cv.width, cv.height);
      var B = frames[i + 1];
      if (a > 0.02 && B && B.ok && A === frames[i]) { ctx.globalAlpha = a; ctx.drawImage(B.img, 0, 0, cv.width, cv.height); ctx.globalAlpha = 1; }
      cv.setAttribute('data-frame', String(Math.round(f)));
      cv.setAttribute('data-drawn', String(A.i));
    };
    var load = function (i, done) {
      var im = new Image(); frames[i] = { img: im, ok: false, i: i };
      im.onload = function () { frames[i].ok = true; paint(lastP); if (done) done(); };
      im.onerror = function () { if (done) done(); };
      im.src = SEQ.seq + 'f' + pad(i) + '.webp';
    };
    var loadAll = function (first) {
      /* the frame on screen first, then every 4th for a quick rough pass, then the rest */
      var order = [first], seen = {}; seen[first] = 1;
      [8, 4, 2, 1].forEach(function (st) { for (var i = 0; i < NF; i += st) if (!seen[i]) { seen[i] = 1; order.push(i); } });
      var k = 0, run = function () { if (k < order.length) load(order[k++], run); };
      for (var w = 0; w < 4; w++) run();
    };
    var panels = $$('.panel', journey);
    var stops = $$('.gauge button', journey);
    var fill = $('.gauge-fill i', journey);
    var narrow = window.matchMedia('(max-width: 860px)');
    var lastIdx = -1;

    var draw = function (p) {
      lastP = p;
      paint(p);

      var idx = 0;
      for (var i = 0; i < BOUNDS.length - 1; i++) if (p >= BOUNDS[i]) idx = i;
      if (idx !== lastIdx) {
        panels.forEach(function (pn, i) {
          pn.classList.toggle('is-on', i === idx);
          pn.classList.toggle('is-past', i < idx);
        });
        stops.forEach(function (b, i) {
          b.classList.toggle('is-on', i + 1 === idx);
          b.classList.toggle('is-done', i + 1 < idx);
          if (i + 1 === idx) b.setAttribute('aria-current', 'step'); else b.removeAttribute('aria-current');
        });
        lastIdx = idx;
      }
      if (fill) {
        /* the fill reaches stop n exactly when step n begins */
        var g = 0;
        for (var j = 1; j <= 5; j++) {
          if (p >= BOUNDS[j]) g = (j - 1) / 4 + seg(p, BOUNDS[j], BOUNDS[j + 1]) * (j < 5 ? 0.25 : 0);
        }
        fill.style.transform = (narrow.matches ? 'scaleX(' : 'scaleY(') + clamp(g).toFixed(4) + ')';
      }
    };

    if (reduce) {
      loadAll(NF - 1);
      draw(1);
      panels.forEach(function (pn) { pn.classList.remove('is-past'); });
    } else {
      var ticking = false;
      var progress = function () {
        var r = journey.getBoundingClientRect();
        var span = r.height - window.innerHeight;
        return span > 0 ? clamp(-r.top / span) : 0;
      };
      var onScroll = function () {
        if (ticking) return;
        ticking = true;
        requestAnimationFrame(function () { ticking = false; draw(progress()); });
      };
      window.addEventListener('scroll', onScroll, { passive: true });
      window.addEventListener('resize', onScroll);
      draw(progress());
      loadAll(Math.round(progress() * (NF - 1)));

      stops.forEach(function (b) {
        b.addEventListener('click', function () {
          var n = +b.getAttribute('data-go');
          var r = journey.getBoundingClientRect();
          var span = r.height - window.innerHeight;
          /* land a little inside the step so its motion has started */
          var target = BOUNDS[n] + (BOUNDS[n + 1] - BOUNDS[n]) * 0.55;
          window.scrollTo({ top: window.pageYOffset + r.top + span * target, behavior: 'smooth' });
        });
      });
    }
  }

  /* ---------- copy the number (Eitaa / Bale) ---------- */
  $$('.copy').forEach(function (b) {
    b.addEventListener('click', function () {
      var v = b.getAttribute('data-copy');
      var s = $('span', b);
      var done = function () { if (s) s.textContent = 'شماره کپی شد: ' + v; };
      if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(v).then(done, done);
      else { if (s) s.textContent = v; }
    });
  });

  /* ---------- request form ---------- */
  var form = $('#leadForm');
  if (form && window.IMPYAR) {
    var msg = $('#leadMsg');
    var say = function (t, ok) { msg.textContent = t; msg.className = 'form-msg ' + (ok ? 'is-ok' : 'is-err'); };
    var en = function (s) {
      return String(s).replace(/[۰-۹]/g, function (d) { return '۰۱۲۳۴۵۶۷۸۹'.indexOf(d); }).replace(/[٠-٩]/g, function (d) { return '٠١٢٣٤٥٦٧٨٩'.indexOf(d); });
    };
    form.addEventListener('submit', function (e) {
      e.preventDefault();
      var f = form.elements;
      var name = f.name.value.trim();
      var phone = en(f.phone.value).replace(/[^\d+]/g, '');
      f.name.classList.toggle('is-bad', name.length < 3);
      f.phone.classList.toggle('is-bad', !/^\+?\d{10,14}$/.test(phone));
      if (name.length < 3) { say('نام و نام خانوادگی را بنویسید.'); f.name.focus(); return; }
      if (!/^\+?\d{10,14}$/.test(phone)) { say('شماره‌ی موبایل را کامل بنویسید؛ مثل 09121234567.'); f.phone.focus(); return; }
      var btn = $('button[type=submit]', form);
      btn.disabled = true; btn.textContent = 'در حال ثبت…'; say('', true);
      fetch(IMPYAR.api, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name: name, phone: phone, clinic: f.clinic.value, city: f.city.value, note: f.note.value, website: f.website.value, t: IMPYAR.t, k: IMPYAR.k })
      }).then(function (r) { return r.json().catch(function () { return { ok: false }; }); })
        .then(function (d) {
          if (d && d.ok) { form.classList.add('is-sent'); say(d.msg || 'درخواست شما ثبت شد. به‌زودی با شما تماس می‌گیریم.', true); }
          else { btn.disabled = false; btn.textContent = 'ثبت درخواست'; say((d && d.msg) || 'ثبت نشد. دوباره امتحان کنید یا تماس بگیرید.'); }
        })
        .catch(function () { btn.disabled = false; btn.textContent = 'ثبت درخواست'; say('اتصال برقرار نشد. دوباره امتحان کنید یا تماس بگیرید.'); });
    });
  }
})();
