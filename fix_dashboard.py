import sys

with open('lib/pages/dashboard_page.dart', 'r', encoding='utf-8') as f:
    dash = f.read()

# We will just do precise substring replacements without worrying about the whole line.
reps = {
    "'Salam / Привет": "t('dashboard_greeting') + '",
    "'${DateTime.now().day} ${_getMonthName(DateTime.now().month)} ${DateTime.now().year} • Dükkan ýagdaýy gowy! / Статус отличный!'": "'${DateTime.now().day} ${_getMonthName(DateTime.now().month)} ${DateTime.now().year} • ' + t('dashboard_status')",
    "'DÜKKANYŇ ÝAGDAÝY / СТАТУС'": "t('dashboard_shop_status')",
    "'AWTOMAT TASSYKLAMA / АВТО ПОДТВЕРЖДЕНИЕ'": "t('dashboard_auto_approve')",
    "'ELTIP BERMEGŇ GÖRNÜŞI / РЕЖИМ ДОСТАВКИ'": "t('dashboard_delivery_mode')",
    "'ORT. ELTIP BERME WAGTY / СРЕД. ВРЕМЯ ДОСТАВКИ'": "t('dashboard_avg_time')",
    "'KURYER FIRMASYNA GEÇIR / ПЕРЕДАТЬ КУРЬЕРУ'": "t('dashboard_forward')",
    "'AÇYK / ОТКРЫТО'": "t('dashboard_open')",
    "'ÝAPY / ЗАКРЫТО'": "t('dashboard_closed')",
    "'Öz kuryerim / Свой курьер'": "t('dashboard_my_courier')",
    "'Platforma kuryeri / Курьер платформы'": "t('dashboard_platform')",
    "val.contains('AÇYK')": "val == t('dashboard_open')",
    "val.contains('Öz')": "val == t('dashboard_my_courier')",
    "'Işjeň Sargytlar / Активные'": "t('dashboard_active')",
    "'Gündelik / За день'": "t('dashboard_daily')",
    "'Soňky Sargytlar / Последние заказы'": "t('dashboard_recent')",
    "'Ählisi / Все →'": "t('dashboard_all')"
}

for k, v in reps.items():
    if k in dash:
        dash = dash.replace(k, v)
    else:

with open('lib/pages/dashboard_page.dart', 'w', encoding='utf-8') as f:
    f.write(dash)
