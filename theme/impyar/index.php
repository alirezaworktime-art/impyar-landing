<?php if (!defined('ABSPATH')) exit; get_header(); ?>
<main class="plain wrap">
<?php if (have_posts()) : while (have_posts()) : the_post(); ?>
  <article>
    <h1><?php the_title(); ?></h1>
    <div class="plain-body"><?php the_content(); ?></div>
  </article>
<?php endwhile; else : ?>
  <article>
    <h1>این صفحه پیدا نشد</h1>
    <p>نشانی را دوباره ببینید یا به <a href="<?php echo esc_url(home_url('/')); ?>">صفحه‌ی اصلی</a> برگردید.</p>
  </article>
<?php endif; ?>
</main>
<?php get_footer();
