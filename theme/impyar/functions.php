<?php
/**
 * impyar sales theme — functions
 */
if (!defined('ABSPATH')) exit;

define('IMPYAR_VER', '1.1.0');
define('IMPYAR_FRAMES', 64);   /* pictures in assets/seq: f000.webp … */

/* ---------- defaults (all editable in Customizer → «آی ام پی یار») ---------- */
function impyar_defaults() {
    return array(
        'phone'      => '09124390969',
        'telegram'   => '',
        'eitaa'      => '',
        'bale'       => '',
        'demo_url'   => 'https://demo.impyar.ir',
        'hero_title' => 'از مشاوره تا تحویل روکش، کل کلینیک ایمپلنت در یک سامانه',
        'hero_text'  => 'آی ام پی یار طرح درمان، جراحی، پروتز، انبار و حساب‌وکتاب کلینیک ایمپلنت را کنار هم نگه می‌دارد تا هیچ بیمار و هیچ مبلغی گم نشود.',
        'hero_hint'  => 'پایین بروید تا ایمپلنت کاشته شود',
        's1_title'   => 'مشاوره و طرح درمان',
        's1_text'    => 'مشاور دندان‌ها را روی نقشه‌ی دهان انتخاب می‌کند. برند، تعداد و مبلغ همان لحظه حساب می‌شود و طرح درمان آماده‌ی چاپ است.',
        's2_title'   => 'جراحی و ثبت فیکسچر',
        's2_text'    => 'جراح فیکسچرِ کاشته‌شده را ثبت می‌کند و همان فیکسچر خودکار از انبار کم می‌شود. موجودی همیشه با واقعیت می‌خواند.',
        's3_title'   => 'دوره‌ی ترمیم و پیگیری',
        's3_text'    => 'تا جوش‌خوردن ایمپلنت، بیمار فراموش نمی‌شود. نوبت بعدی و کارهای عقب‌افتاده جلوی چشم منشی است.',
        's4_title'   => 'پروتز و لابراتوار',
        's4_text'    => 'با ثبت مرحله‌ی پروتز، مهلت لابراتوار خودکار شروع می‌شود. اگر کار نرسید، تیم پذیرش همان روز خبردار است.',
        's5_title'   => 'تحویل و تسویه',
        's5_text'    => 'هر پرداخت، تخفیف و بدهی ثبت است. گزارش درآمد روزانه و خروجی اکسل برای مدیر و حسابدار آماده است.',
        'order_title'=> 'آی ام پی یار را برای کلینیک خودتان بخواهید',
        'order_text' => 'فرم را پر کنید؛ با شما تماس می‌گیریم، نسخه‌ی آزمایشی را نشانتان می‌دهیم و سامانه را با نام و تعرفه‌ی کلینیک شما راه می‌اندازیم.',
    );
}
function impyar_opt($k) {
    $d = impyar_defaults();
    $v = get_theme_mod('impyar_' . $k, isset($d[$k]) ? $d[$k] : '');
    return is_string($v) ? trim($v) : $v;
}
function impyar_fa($s) {
    return strtr((string) $s, array('0'=>'۰','1'=>'۱','2'=>'۲','3'=>'۳','4'=>'۴','5'=>'۵','6'=>'۶','7'=>'۷','8'=>'۸','9'=>'۹'));
}
/* 0912… → 98912… */
function impyar_intl($phone) {
    $p = preg_replace('/\D+/', '', (string) $phone);
    if (strpos($p, '0098') === 0) $p = substr($p, 2);
    elseif (strpos($p, '0') === 0) $p = '98' . substr($p, 1);
    return $p;
}

/* ---------- setup ---------- */
add_action('after_setup_theme', function () {
    add_theme_support('title-tag');
    add_theme_support('html5', array('script', 'style'));
    register_nav_menus(array('footer' => 'پیوندهای پایین صفحه'));
});

add_action('wp_enqueue_scripts', function () {
    $u = get_template_directory_uri();
    wp_enqueue_style('impyar', get_stylesheet_uri(), array(), IMPYAR_VER);
    wp_enqueue_script('impyar', $u . '/assets/app.js', array(), IMPYAR_VER, true);
    $ts = time();
    wp_localize_script('impyar', 'IMPYAR', array(
        'api' => esc_url_raw(rest_url('impyar/v1/lead')),
        'seq' => esc_url_raw($u . '/assets/seq/'),
        'n'   => IMPYAR_FRAMES,
        't'   => $ts,
        'k'   => wp_hash('impyar-lead|' . $ts),
    ));
    wp_dequeue_style('wp-block-library');
    wp_dequeue_style('global-styles');
    wp_dequeue_style('classic-theme-styles');
}, 20);

/* trim WordPress head noise */
remove_action('wp_head', 'print_emoji_detection_script', 7);
remove_action('wp_print_styles', 'print_emoji_styles');
remove_action('wp_head', 'wp_generator');
remove_action('wp_head', 'rsd_link');
remove_action('wp_head', 'wlwmanifest_link');
add_filter('xmlrpc_enabled', '__return_false');
add_filter('comments_open', '__return_false');
add_filter('pings_open', '__return_false');
/* do not list users to visitors */
add_filter('rest_endpoints', function ($e) {
    if (!is_user_logged_in()) {
        unset($e['/wp/v2/users'], $e['/wp/v2/users/(?P<id>[\d]+)']);
    }
    return $e;
});

add_action('wp_head', function () {
    $u = get_template_directory_uri();
    echo '<link rel="preload" href="' . esc_url($u . '/assets/vazirmatn.woff2') . '" as="font" type="font/woff2" crossorigin>' . "\n";
    if (is_front_page()) echo '<link rel="preload" as="image" href="' . esc_url($u . '/assets/seq/f000.webp') . '">' . "\n";
    echo '<link rel="icon" type="image/svg+xml" href="' . esc_url($u . '/assets/logo.svg') . '">' . "\n";
    echo '<link rel="apple-touch-icon" href="' . esc_url($u . '/assets/apple-touch-icon.png') . '">' . "\n";
    echo '<meta name="theme-color" content="#0a1e3a">' . "\n";
    if (is_front_page()) {
        echo '<meta name="description" content="' . esc_attr(impyar_opt('hero_text')) . '">' . "\n";
    }
}, 2);

/* ---------- Customizer ---------- */
add_action('customize_register', function ($c) {
    $c->add_section('impyar', array('title' => 'آی ام پی یار (متن‌ها و راه‌های ارتباطی)', 'priority' => 20));
    $labels = array(
        'phone'      => 'شماره‌ی تماس',
        'telegram'   => 'شناسه‌ی تلگرام (بدون @؛ خالی = همان شماره)',
        'eitaa'      => 'شناسه‌ی ایتا (بدون @)',
        'bale'       => 'شناسه‌ی بله (بدون @)',
        'demo_url'   => 'نشانی نسخه‌ی آزمایشی',
        'hero_title' => 'تیتر اصلی',
        'hero_text'  => 'متن زیر تیتر',
        'hero_hint'  => 'راهنمای اسکرول',
        'order_title'=> 'تیتر بخش درخواست',
        'order_text' => 'متن بخش درخواست',
    );
    for ($i = 1; $i <= 5; $i++) {
        $labels['s' . $i . '_title'] = 'مرحله‌ی ' . impyar_fa($i) . ' — عنوان';
        $labels['s' . $i . '_text']  = 'مرحله‌ی ' . impyar_fa($i) . ' — متن';
    }
    $d = impyar_defaults();
    foreach ($labels as $k => $label) {
        $long = (substr($k, -5) === '_text');
        $c->add_setting('impyar_' . $k, array(
            'default'           => $d[$k],
            'sanitize_callback' => $k === 'demo_url' ? 'esc_url_raw' : ($long ? 'sanitize_textarea_field' : 'sanitize_text_field'),
        ));
        $c->add_control('impyar_' . $k, array('label' => $label, 'section' => 'impyar', 'type' => $long ? 'textarea' : 'text'));
    }
});

/* ---------- requests (leads) ---------- */
add_action('init', function () {
    register_post_type('impyar_lead', array(
        'labels' => array(
            'name' => 'درخواست‌ها', 'singular_name' => 'درخواست', 'menu_name' => 'درخواست‌ها',
            'all_items' => 'همه‌ی درخواست‌ها', 'edit_item' => 'درخواست', 'search_items' => 'جست‌وجوی درخواست',
            'not_found' => 'هنوز درخواستی ثبت نشده است.', 'not_found_in_trash' => 'در زباله‌دان درخواستی نیست.',
        ),
        'public' => false, 'show_ui' => true, 'show_in_rest' => false, 'exclude_from_search' => true,
        'menu_icon' => 'dashicons-clipboard', 'menu_position' => 3,
        'supports' => array('title'),
        'capability_type' => 'post', 'map_meta_cap' => true,
        'capabilities' => array('create_posts' => 'do_not_allow'),
    ));
});

function impyar_lead_fields() {
    return array('phone' => 'موبایل', 'clinic' => 'کلینیک یا مطب', 'city' => 'شهر', 'note' => 'توضیح');
}

add_filter('manage_impyar_lead_posts_columns', function ($cols) {
    return array('cb' => $cols['cb'], 'title' => 'نام', 'l_phone' => 'موبایل', 'l_clinic' => 'کلینیک یا مطب', 'l_city' => 'شهر', 'l_note' => 'توضیح', 'date' => 'زمان ثبت');
});
add_action('manage_impyar_lead_posts_custom_column', function ($col, $id) {
    if (strpos($col, 'l_') !== 0) return;
    $v = get_post_meta($id, '_impyar_' . substr($col, 2), true);
    if ($col === 'l_phone' && $v) {
        echo '<a href="tel:' . esc_attr($v) . '" dir="ltr">' . esc_html($v) . '</a>';
    } else {
        echo esc_html(wp_trim_words($v, 14));
    }
}, 10, 2);
add_action('add_meta_boxes', function () {
    add_meta_box('impyar_lead_box', 'جزئیات درخواست', function ($post) {
        echo '<table class="form-table"><tbody>';
        foreach (impyar_lead_fields() as $k => $label) {
            echo '<tr><th>' . esc_html($label) . '</th><td>' . nl2br(esc_html(get_post_meta($post->ID, '_impyar_' . $k, true))) . '</td></tr>';
        }
        echo '</tbody></table>';
    }, 'impyar_lead', 'normal', 'high');
});

add_action('rest_api_init', function () {
    register_rest_route('impyar/v1', '/lead', array(
        'methods'             => 'POST',
        'permission_callback' => '__return_true',
        'callback'            => 'impyar_lead_save',
    ));
});

function impyar_digits($s) {
    return strtr((string) $s, array(
        '۰'=>'0','۱'=>'1','۲'=>'2','۳'=>'3','۴'=>'4','۵'=>'5','۶'=>'6','۷'=>'7','۸'=>'8','۹'=>'9',
        '٠'=>'0','١'=>'1','٢'=>'2','٣'=>'3','٤'=>'4','٥'=>'5','٦'=>'6','٧'=>'7','٨'=>'8','٩'=>'9',
    ));
}
function impyar_clip($s, $n) {
    $s = trim((string) $s);
    return function_exists('mb_substr') ? mb_substr($s, 0, $n) : substr($s, 0, $n);
}
function impyar_fail($msg, $code = 400) {
    return new WP_REST_Response(array('ok' => false, 'msg' => $msg), $code);
}

function impyar_lead_save(WP_REST_Request $r) {
    $p = $r->get_json_params();
    if (!is_array($p)) $p = $r->get_body_params();

    /* bots: hidden field filled, or the form token is missing / too fresh / too old */
    if (!empty($p['website'])) return new WP_REST_Response(array('ok' => true), 200);
    $t = isset($p['t']) ? (int) $p['t'] : 0;
    $k = isset($p['k']) ? (string) $p['k'] : '';
    $age = time() - $t;
    if (!$t || !hash_equals(wp_hash('impyar-lead|' . $t), $k) || $age < 3 || $age > DAY_IN_SECONDS) {
        return impyar_fail('صفحه را یک بار تازه کنید و دوباره ثبت کنید.');
    }

    $name   = impyar_clip(sanitize_text_field(isset($p['name']) ? $p['name'] : ''), 80);
    $clinic = impyar_clip(sanitize_text_field(isset($p['clinic']) ? $p['clinic'] : ''), 100);
    $city   = impyar_clip(sanitize_text_field(isset($p['city']) ? $p['city'] : ''), 60);
    $note   = impyar_clip(sanitize_textarea_field(isset($p['note']) ? $p['note'] : ''), 800);
    $phone  = preg_replace('/[^\d+]/', '', impyar_digits(isset($p['phone']) ? $p['phone'] : ''));

    if (strlen($name) < 3) return impyar_fail('نام و نام خانوادگی را بنویسید.');
    $d = ltrim($phone, '+');
    if (!preg_match('/^\d{10,14}$/', $d)) return impyar_fail('شماره‌ی موبایل را کامل بنویسید؛ مثل 09121234567.');

    /* at most 5 requests per hour from one address */
    $ip  = isset($_SERVER['REMOTE_ADDR']) ? $_SERVER['REMOTE_ADDR'] : '';
    $key = 'impyar_rl_' . md5($ip);
    $n   = (int) get_transient($key);
    if ($n >= 5) return impyar_fail('چند درخواست پشت‌سرهم ثبت شده است. کمی بعد دوباره امتحان کنید یا تماس بگیرید.', 429);
    set_transient($key, $n + 1, HOUR_IN_SECONDS);

    $id = wp_insert_post(array(
        'post_type'   => 'impyar_lead',
        'post_status' => 'private',
        'post_title'  => $name . ($clinic ? ' — ' . $clinic : ''),
    ), true);
    if (is_wp_error($id) || !$id) return impyar_fail('ثبت نشد. لطفاً تماس بگیرید.', 500);
    update_post_meta($id, '_impyar_phone', $phone);
    update_post_meta($id, '_impyar_clinic', $clinic);
    update_post_meta($id, '_impyar_city', $city);
    update_post_meta($id, '_impyar_note', $note);

    return new WP_REST_Response(array('ok' => true, 'msg' => 'درخواست شما ثبت شد. به‌زودی با شما تماس می‌گیریم.'), 200);
}

/* show the number of new requests of the last 7 days on the dashboard */
add_action('wp_dashboard_setup', function () {
    if (!current_user_can('edit_posts')) return;
    wp_add_dashboard_widget('impyar_leads', 'درخواست‌های سایت', function () {
        $q = new WP_Query(array('post_type' => 'impyar_lead', 'post_status' => 'private', 'posts_per_page' => 8, 'no_found_rows' => false));
        echo '<p>کل درخواست‌ها: <strong>' . esc_html(impyar_fa($q->found_posts)) . '</strong> — <a href="' . esc_url(admin_url('edit.php?post_type=impyar_lead')) . '">دیدن همه</a></p><ul>';
        foreach ($q->posts as $p) {
            echo '<li>' . esc_html($p->post_title) . ' — <span dir="ltr">' . esc_html(get_post_meta($p->ID, '_impyar_phone', true)) . '</span></li>';
        }
        echo '</ul>';
    });
});
