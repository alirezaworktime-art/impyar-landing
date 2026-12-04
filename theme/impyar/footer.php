<?php if (!defined('ABSPATH')) exit; $ph = impyar_opt('phone'); $demo = impyar_opt('demo_url'); ?>
<footer class="foot">
  <div class="wrap foot-in">
    <div class="foot-brand">
      <img src="<?php echo esc_url(get_template_directory_uri() . '/assets/logo.svg'); ?>" width="44" height="44" alt="">
      <div><strong>آی ام پی یار</strong><span>یارِ هوشمند کلینیک ایمپلنت</span></div>
    </div>
    <div class="foot-links">
      <a href="tel:+<?php echo esc_attr(impyar_intl($ph)); ?>">تماس: <span dir="ltr"><?php echo esc_html(impyar_fa($ph)); ?></span></a>
      <?php if ($demo) : ?><a href="<?php echo esc_url($demo); ?>" rel="noopener">ورود به نسخه‌ی آزمایشی</a><?php endif; ?>
      <a href="<?php echo esc_url(home_url('/#order')); ?>">ثبت درخواست</a>
    </div>
  </div>
</footer>
<?php wp_footer(); ?>
</body>
</html>
