<?php if (!defined('ABSPATH')) exit; ?><!doctype html>
<html <?php language_attributes(); ?> dir="rtl">
<head>
<meta charset="<?php bloginfo('charset'); ?>">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<script>document.documentElement.className += ' js';</script>
<?php wp_head(); ?>
</head>
<body <?php body_class(); ?>>
<?php $ph = impyar_opt('phone'); ?>
<header class="top">
  <a class="brand" href="<?php echo esc_url(home_url('/')); ?>">
    <img src="<?php echo esc_url(get_template_directory_uri() . '/assets/logo.svg'); ?>" width="40" height="40" alt="">
    <span class="brand-name">آی ام پی یار</span>
  </a>
  <nav class="top-nav" aria-label="دسترسی سریع">
    <a class="top-tel" href="tel:+<?php echo esc_attr(impyar_intl($ph)); ?>"><span dir="ltr"><?php echo esc_html(impyar_fa($ph)); ?></span></a>
    <a class="btn btn-mint btn-sm" href="<?php echo esc_url(home_url('/#order')); ?>">ثبت درخواست</a>
  </nav>
</header>
