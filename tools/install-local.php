<?php
define('WP_INSTALLING', true);
require __DIR__ . '/wp/wp-load.php';
require_once ABSPATH . 'wp-admin/includes/upgrade.php';
$r = wp_install('ایمپ‌یار', 'tester', 't@example.test', true, '', wp_generate_password(24), 'fa_IR');
switch_theme('impyar');
update_option('blogdescription', 'یارِ هوشمند کلینیک ایمپلنت');
update_option('permalink_structure', '/%postname%/');
echo "installed user ", $r['user_id'], " theme ", get_option('stylesheet'), "\n";
