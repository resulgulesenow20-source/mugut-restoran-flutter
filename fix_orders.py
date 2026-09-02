import sys

with open('lib/pages/orders_page.dart', 'r', encoding='utf-8') as f:
    orders = f.read()

# Add t
build_start = orders.find('  Widget build(BuildContext context) {')
if 'final t =' not in orders:
    provider_line = orders.find('final dataProvider = Provider.of<DataProvider>(context);', build_start)
    insert_pos = orders.find('\n', provider_line) + 1
    orders = orders[:insert_pos] + '    final appProvider = Provider.of<AppProvider>(context, listen: false);\n    final t = (String k) => AppTranslations.translate(k, appProvider.language);\n' + orders[insert_pos:]

# Add imports if missing
if "import '../providers/app_provider.dart';" not in orders:
    orders = orders.replace("import '../providers/data_provider.dart';", "import '../providers/data_provider.dart';\nimport '../providers/app_provider.dart';\nimport '../translations/translations.dart';")

reps = {
    "'Garaşýan Sargytlar / Ожидающие'": "t('orders_stat_pending')",
    "'Şu günki gazanç / Заработок за сегодня'": "t('orders_stat_earnings')",
    "'Tassyklama garaşýan / Ожидают подтверждения'": "t('orders_stat_waiting')",
    "'Janly Sargytlar / Живые заказы'": "t('orders_tab_active')",
    "'Täze / Новые'": "t('orders_tab_new')",
    "'Taýýarlanýar / Готовятся'": "t('orders_tab_prep')",
    "'Ýolda / В пути'": "t('orders_tab_onway')",
    "'Arhiw / Архив'": "t('orders_tab_archive')",
    "'Müşderi ýa-da telefon gözle... / Поиск...'": "t('orders_search_hint')",
    "const Text('Kuryerler / Курьеры')": "Text(t('orders_btn_couriers'))",
    "'${filteredOrders.length} sargyt görkezilýär / заказов'": "'${filteredOrders.length} ' + t('orders_showing')",
    "SnackBar(content: Text('Säwlik / Ошибка: $e'))": "SnackBar(content: Text('Error: $e'))"
}

for k, v in reps.items():
    orders = orders.replace(k, v)

with open('lib/pages/orders_page.dart', 'w', encoding='utf-8') as f:
    f.write(orders)
