import re

# ------------- REFACTOR SHELL PAGE -------------
with open('lib/pages/shell_page.dart', 'r', encoding='utf-8') as f:
    shell = f.read()

if "import '../translations/translations.dart';" not in shell:
    shell = shell.replace("import '../widgets/sidebar.dart';", "import '../widgets/sidebar.dart';\nimport '../translations/translations.dart';")

# Add t
shell_build_start = shell.find('  Widget build(BuildContext context) {')
if 'final t =' not in shell:
    provider_line = shell.find('final appProvider = Provider.of<AppProvider>(context);', shell_build_start)
    insert_pos = shell.find('\n', provider_line) + 1
    shell = shell[:insert_pos] + '    final t = (String k) => AppTranslations.translate(k, appProvider.language);\n' + shell[insert_pos:]

# Replace strings
shell = shell.replace("'⚡ SESLI DUÝDURMA RUGSAT BER / РАЗРЕШИТЬ ЗВУКОВЫЕ УВЕДОМЛЕНИЯ'", "t('shell_audio')")

with open('lib/pages/shell_page.dart', 'w', encoding='utf-8') as f:
    f.write(shell)

# ------------- REFACTOR DASHBOARD PAGE -------------
with open('lib/pages/dashboard_page.dart', 'r', encoding='utf-8') as f:
    dash = f.read()

# Replace Strings
reps = [
    ("'Salam / Привет, ${shop?.restaurantName ?? \\'Restoran\\'} 👋'", "t('dashboard_greeting') + ', ${shop?.restaurantName ?? \\'Restoran\\'} 👋'"),
    ("'${DateTime.now().day} ${_getMonthName(DateTime.now().month)} ${DateTime.now().year} • Dükkan ýagdaýy gowy! / Статус отличный!'", "'${DateTime.now().day} ${_getMonthName(DateTime.now().month)} ${DateTime.now().year} • ' + t('dashboard_status')"),
    ("'Işjeň Sargytlar / Активные'", "t('dashboard_active')"),
    ("'Gündelik / За день'", "t('dashboard_daily')"),
    ("'Soňky Sargytlar / Последние заказы'", "t('dashboard_recent')"),
    ("'Ählisi / Все →'", "t('dashboard_all')"),
    ("'DÜKKANYŇ ÝAGDAÝY / СТАТУС'", "t('dashboard_shop_status')"),
    ("'AWTOMAT TASSYKLAMA / АВТО ПОДТВЕРЖДЕНИЕ'", "t('dashboard_auto_approve')"),
    ("'ELTIP BERMEGŇ GÖRNÜŞI / РЕЖИМ ДОСТАВКИ'", "t('dashboard_delivery_mode')"),
    ("'ORT. ELTIP BERME WAGTY / СРЕД. ВРЕМЯ ДОСТАВКИ'", "t('dashboard_avg_time')"),
    ("'KURYER FIRMASYNA GEÇIR / ПЕРЕДАТЬ КУРЬЕРУ'", "t('dashboard_forward')"),
    ("'AÇYK / ОТКРЫТО'", "t('dashboard_open')"),
    ("'ÝAPY / ЗАКРЫТО'", "t('dashboard_closed')"),
    ("'Öz kuryerim / Свой курьер'", "t('dashboard_my_courier')"),
    ("'Platforma kuryeri / Курьер платформы'", "t('dashboard_platform')"),
    ("val.contains('AÇYK')", "val == t('dashboard_open')"),
    ("val.contains('Öz')", "val == t('dashboard_my_courier')"),
]

for old, new in reps:
    dash = dash.replace(old, new)

with open('lib/pages/dashboard_page.dart', 'w', encoding='utf-8') as f:
    f.write(dash)

print('Refactored pages')
