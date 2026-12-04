<?php if (!defined('ABSPATH')) exit; get_header();
$ph   = impyar_opt('phone');
$intl = impyar_intl($ph);
$tg   = impyar_opt('telegram');
$ei   = impyar_opt('eitaa');
$ba   = impyar_opt('bale');
?>
<main>
<section class="journey" id="journey" aria-label="مسیر درمان ایمپلنت در آی ام پی یار">
  <div class="stage">
    <div class="stage-in wrap">

      <div class="panels">
        <div class="panel is-on" data-i="0">
          <h1><?php echo esc_html(impyar_opt('hero_title')); ?></h1>
          <p class="lead"><?php echo esc_html(impyar_opt('hero_text')); ?></p>
          <p class="cta">
            <a class="btn btn-mint" href="#order">ثبت درخواست</a>
            <a class="btn btn-line" href="tel:+<?php echo esc_attr($intl); ?>">تماس با ما</a>
          </p>
          <p class="hint" aria-hidden="true"><i></i><?php echo esc_html(impyar_opt('hero_hint')); ?></p>
        </div>
        <?php for ($i = 1; $i <= 5; $i++) : ?>
        <div class="panel" data-i="<?php echo $i; ?>">
          <span class="num" aria-hidden="true"><?php echo esc_html(impyar_fa($i)); ?></span>
          <h2><?php echo esc_html(impyar_opt('s' . $i . '_title')); ?></h2>
          <p class="lead"><?php echo esc_html(impyar_opt('s' . $i . '_text')); ?></p>
          <?php if ($i === 5) : ?><p class="cta"><a class="btn btn-mint" href="#order">ثبت درخواست</a></p><?php endif; ?>
        </div>
        <?php endfor; ?>
      </div>

      <ol class="gauge" aria-label="مرحله‌ها">
        <li class="gauge-fill" aria-hidden="true"><i></i></li>
        <?php for ($i = 1; $i <= 5; $i++) : ?>
        <li><button type="button" data-go="<?php echo $i; ?>" aria-label="<?php echo esc_attr(impyar_opt('s' . $i . '_title')); ?>"><?php echo esc_html(impyar_fa($i)); ?></button></li>
        <?php endfor; ?>
      </ol>

      <div class="scene" aria-hidden="true">
        <canvas id="seq" width="640" height="720"></canvas>
        <img class="poster" src="<?php echo esc_url(get_template_directory_uri() . '/assets/seq/f' . sprintf('%03d', IMPYAR_FRAMES - 1) . '.webp'); ?>" width="640" height="720" alt="" loading="lazy">
      </div>
    </div>
  </div>
</section>

<?php $ph_dir = get_template_directory_uri() . '/assets/photos/'; ?>
<section class="roles">
  <div class="wrap roles-in">
    <figure class="shot shot-tall"><img src="<?php echo esc_url($ph_dir . 'clinic-room.webp'); ?>" width="1200" height="800" alt="اتاق درمان یک کلینیک دندان‌پزشکی" loading="lazy"></figure>
    <div>
      <h2>هر نقش، کارتابل خودش را دارد</h2>
      <p class="sec-lead">هر کس با رمز خودش وارد می‌شود و فقط کار خودش را می‌بیند. کار که تمام شد، بیمار خودکار به کارتابل نفر بعد می‌رود.</p>
      <dl class="role-list">
        <div><dt>منشی و پذیرش</dt><dd>ثبت بیمار، نوبت‌ها، پیگیری کارهای عقب‌افتاده و کارهای لابراتوار.</dd></div>
        <div><dt>مشاور</dt><dd>طرح درمان روی نقشه‌ی دهان با مبلغ دقیق و برگه‌ی آماده‌ی چاپ.</dd></div>
        <div><dt>جراح</dt><dd>ثبت جراحی و فیکسچر هر دندان؛ انبار خودکار به‌روز می‌شود.</dd></div>
        <div><dt>پزشک پروتز</dt><dd>مرحله‌های قالب‌گیری تا تحویل روکش، بدون فرم اضافه.</dd></div>
        <div><dt>حسابدار</dt><dd>دریافت‌ها، بدهی‌ها، سهم پزشکان و خروجی اکسل.</dd></div>
        <div><dt>مدیر</dt><dd>گزارش درآمد روزانه، تعرفه‌ها، کاربران و نمای کلی کلینیک.</dd></div>
      </dl>
    </div>
  </div>
</section>

<section class="facts">
  <div class="wrap">
    <div class="fact">
      <figure class="shot"><img src="<?php echo esc_url($ph_dir . 'tablet-scan.webp'); ?>" width="1200" height="800" alt="دندان‌پزشک با دستکش روی تبلت کار می‌کند" loading="lazy"></figure>
      <div><h3>نصب نمی‌خواهد</h3><p>روی گوشی، تبلت و کامپیوتر در مرورگر باز می‌شود و مثل یک برنامه روی صفحه‌ی گوشی می‌نشیند. کنار یونیت، پشت میز پذیرش یا در خانه، همان سامانه است.</p></div>
    </div>
    <div class="fact">
      <figure class="shot"><img src="<?php echo esc_url($ph_dir . 'implant-model.webp'); ?>" width="1200" height="900" alt="مدل آموزشی ایمپلنت دندان با روکش و فیکسچر" loading="lazy"></figure>
      <div><h3>هر مرحله‌ی درمان، ثبت‌شده</h3><p>از فیکسچر تا روکش، هر قطعه و هر مرحله در پرونده‌ی بیمار می‌ماند. انبار و حساب‌وکتاب از همان ثبت‌ها به‌روز می‌شوند؛ هر پرداخت و هر تغییر مبلغ هم ثبت می‌شود.</p></div>
    </div>
    <div class="fact">
      <figure class="shot"><img src="<?php echo esc_url($ph_dir . 'implant-hand.webp'); ?>" width="1200" height="900" alt="ایمپلنت و روکش در دست دندان‌پزشک" loading="lazy"></figure>
      <div><h3>با نام و تعرفه‌ی کلینیک شما</h3><p>سامانه با نام، نشان، برندهای ایمپلنت و تعرفه‌ی خودتان و روی نشانی جداگانه راه می‌افتد. داده‌ی هر کلینیک جدا از بقیه است.</p></div>
    </div>
  </div>
</section>

<section class="order" id="order">
  <div class="wrap order-in">
    <div class="order-text">
      <h2><?php echo esc_html(impyar_opt('order_title')); ?></h2>
      <p class="sec-lead"><?php echo esc_html(impyar_opt('order_text')); ?></p>
      <ul class="ways">
        <li><a href="tel:+<?php echo esc_attr($intl); ?>"><b>تماس تلفنی</b><span dir="ltr"><?php echo esc_html(impyar_fa($ph)); ?></span></a></li>
        <li><a href="https://wa.me/<?php echo esc_attr($intl); ?>" rel="noopener" target="_blank"><b>واتساپ</b><span>پیام بدهید</span></a></li>
        <li><a href="<?php echo esc_url($tg ? 'https://t.me/' . rawurlencode($tg) : 'https://t.me/+' . $intl); ?>" rel="noopener" target="_blank"><b>تلگرام</b><span>پیام بدهید</span></a></li>
        <li><?php if ($ei) : ?><a href="<?php echo esc_url('https://eitaa.com/' . rawurlencode($ei)); ?>" rel="noopener" target="_blank"><b>ایتا</b><span>پیام بدهید</span></a><?php else : ?><button type="button" class="copy" data-copy="<?php echo esc_attr($ph); ?>"><b>ایتا</b><span>با همین شماره؛ برای کپی بزنید</span></button><?php endif; ?></li>
        <li><?php if ($ba) : ?><a href="<?php echo esc_url('https://ble.ir/' . rawurlencode($ba)); ?>" rel="noopener" target="_blank"><b>بله</b><span>پیام بدهید</span></a><?php else : ?><button type="button" class="copy" data-copy="<?php echo esc_attr($ph); ?>"><b>بله</b><span>با همین شماره؛ برای کپی بزنید</span></button><?php endif; ?></li>
      </ul>
    </div>

    <form class="form" id="leadForm" novalidate>
      <label>نام و نام خانوادگی
        <input name="name" type="text" autocomplete="name" required maxlength="80">
      </label>
      <label>شماره‌ی موبایل
        <input name="phone" type="tel" inputmode="tel" autocomplete="tel" required maxlength="20" dir="ltr" placeholder="09…">
      </label>
      <div class="form-2">
        <label>نام کلینیک یا مطب
          <input name="clinic" type="text" autocomplete="organization" maxlength="100">
        </label>
        <label>شهر
          <input name="city" type="text" autocomplete="address-level2" maxlength="60">
        </label>
      </div>
      <label><span>توضیح <small>(اختیاری)</small></span>
        <textarea name="note" rows="3" maxlength="800"></textarea>
      </label>
      <label class="hp" aria-hidden="true">وب‌سایت<input name="website" type="text" tabindex="-1" autocomplete="off"></label>
      <button class="btn btn-mint btn-wide" type="submit">ثبت درخواست</button>
      <p class="form-msg" id="leadMsg" role="status" aria-live="polite"></p>
      <noscript><p class="form-msg is-err">برای ثبت فرم جاوااسکریپت لازم است؛ می‌توانید با <?php echo esc_html(impyar_fa($ph)); ?> تماس بگیرید.</p></noscript>
    </form>
  </div>
</section>
</main>
<?php get_footer();
