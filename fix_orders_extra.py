import sys

with open('lib/pages/orders_page.dart', 'r', encoding='utf-8') as f:
    orders = f.read()

reps = {
    "'Janly Yzarlama Paneli / Панель отслеживания'": "t('orders_tab_title_active')",
    "'Täze Gelenler / Новые поступления'": "t('orders_tab_title_new')",
    "'Taýýarlanýanlar / Готовящиеся'": "t('orders_tab_title_prep')",
    "'Ýoldakylar / В пути'": "t('orders_tab_title_onway')",
    "'Tamamlanan Sargytlar / Завершенные заказы'": "t('orders_tab_title_completed')",
    "'Sargytlar / Заказы'": "t('orders_tab_title_default')",
    "Text('Kuryer Dolandyryşy / Курьеры')": "Text(t('orders_courier_manage'))",
    "'Dükkanyňyzyň 4 esasy kuryeriniň adyny şu ýerden üýtgedip bilersiňiz. / Вы можете обновить имена 4 курьеров.'": "t('orders_courier_desc')",
    "'Kuryer / Курьер ${idx + 1}'": "t('orders_courier_prefix') + ' ${idx + 1}'",
    "'Bes et / Отмена'": "t('orders_courier_cancel')",
    "'Ýatda sakla / Сохранить'": "t('orders_courier_save')",
}

for k, v in reps.items():
    orders = orders.replace(k, v)

# In order to use t() inside _getTabTitle, we need to pass t. Let's fix that.
# Or just use the Provider directly in _getTabTitle.
# Wait, _getTabTitle is called from build, so we can just pass t to it, or it doesn't matter because we can inline t in build.
# Let's change `String _getTabTitle() {` to `String _getTabTitle(Function(String) t) {`
orders = orders.replace("String _getTabTitle() {", "String _getTabTitle(Function(String) t) {")
orders = orders.replace("_getTabTitle(),", "_getTabTitle(t),")

# And for _showCourierManageDialog
orders = orders.replace("void _showCourierManageDialog(BuildContext context) {", "void _showCourierManageDialog(BuildContext context, Function(String) t) {")
orders = orders.replace("_showCourierManageDialog(context)", "_showCourierManageDialog(context, t)")

with open('lib/pages/orders_page.dart', 'w', encoding='utf-8') as f:
    f.write(orders)
