import re

with open('lib/pages/settings_page.dart', 'r', encoding='utf-8') as f:
    content = f.read()

# Add import
if "import '../translations/translations.dart';" not in content:
    content = content.replace("import '../providers/data_provider.dart';", "import '../providers/data_provider.dart';\nimport '../translations/translations.dart';")

# Add t closure inside build
build_start = content.find('  Widget build(BuildContext context) {')
app_provider_line = content.find('final appProvider = Provider.of<AppProvider>(context);', build_start)
if 'final t = (String k)' not in content:
    insert_pos = content.find('\n', app_provider_line) + 1
    content = content[:insert_pos] + '    final t = (String k) => AppTranslations.translate(k, appProvider.language);\n' + content[insert_pos:]

# Replace strings
replacements = [
    ("Text(\n                        'Dükany dolandyryş / Управление магазином'", "Text(\n                        t('settings_title')"),
    ("label: const Text('SAZLAMALARY ÝATDA SAKLA / СОХРАНИТЬ НАСТРОЙКИ')", "label: Text(t('settings_save'))"),
    ("const Text(\n                        'Dükanyň suraty (Goşundy suraty) / Изображение магазина'", "Text(\n                        t('settings_img_title')"),
    ("Text('Dükanyň suratyny ýükläň / Загрузите фото магазина'", "Text(t('settings_img_upload')"),
    ("const Text('Dükanyň esasy suraty / Главное фото'", "Text(t('settings_img_main')"),
    ("Text(\n                                  'Müşderileriň dükanyňyzy tanamagy üçin suraty goşuň. / Добавьте фото, чтобы клиенты узнавали ваш магазин.'", "Text(\n                                  t('settings_img_desc')"),
    ("'SURATY ÇALŞYR / ИЗМЕНИТЬ ФОТО' : 'SURAT SAÝLA / ВЫБРАТЬ ФОТО'", "t('settings_img_change') : t('settings_img_select')"),
    ("const Text('HÄZIR TÄZELE / ОБНОВИТЬ СЕЙЧАС')", "Text(t('settings_img_update'))"),
    ("const Text('Kärhana profili / Корпоративный профиль'", "Text(t('settings_corp_profile')"),
    ("Text('TASSYKLANAN KÄRHANA / ПОДТВЕРЖДЕННАЯ КОМПАНИЯ'", "Text(t('settings_verified')"),
    ("labelText: 'Dükanyň ady / Название магазина'", "labelText: t('settings_shop_name')"),
    ("'Dükanyň ady boş galyp bilmez / Название магазина не может быть пустым'", "t('settings_shop_name_error')"),
    ("labelText: 'Aşhana kategoriýasy / Категория кухни'", "labelText: t('settings_cuisine')"),
    ("labelText: 'Resmi aragatnaşyk ugry / Официальная линия связи'", "labelText: t('settings_phone')"),
    ("labelText: 'Web sahypasy / Веб-сайт'", "labelText: t('settings_website')"),
    ("labelText: 'Dükanyň doly salgysy / Полный адрес магазина'", "labelText: t('settings_address')"),
    ("const Text('Amallar we Aşhana / Операции и Кухня'", "Text(t('settings_operations')"),
    ("const Text('Iň az sargyt möçberi (TMT) / Мин. сумма (TMT)'", "Text(t('settings_min_order')"),
    ("const Text('Ortaça eltip berme wagty (Min) / Среднее время доставки (мин)'", "Text(t('settings_prep_time')"),
    ("Text(\n                        'HOWPLY ZOLAK / ОПАСНАЯ ЗОНА'", "Text(\n                        t('settings_danger_zone')"),
    ("Text(\n                        'Hasabyňyzy pozmak ähli maglumatlaryňyzy hemişelik aýrar. / Удаление аккаунта навсегда удалит все ваши данные.'", "Text(\n                        t('settings_danger_desc')"),
    ("label: const Text('HASABYMY POZ / УДАЛИТЬ МОЙ АККАУНТ')", "label: Text(t('settings_delete_account'))"),
    # Reduce height from 140 to 100 for the visual cover
    ("height: 140,", "height: 100,")
]

for old, new in replacements:
    content = content.replace(old, new)

with open('lib/pages/settings_page.dart', 'w', encoding='utf-8') as f:
    f.write(content)

print('Refactored settings_page.dart successfully')
