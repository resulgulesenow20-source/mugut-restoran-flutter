import sys

with open('lib/translations/translations.dart', 'r', encoding='utf-8') as f:
    content = f.read()

tr_keys = '''
      // Orders Page Extra
      'orders_tab_title_active': "Canlı İzleme Paneli",
      'orders_tab_title_new': "Yeni Gelenler",
      'orders_tab_title_prep': "Hazırlananlar",
      'orders_tab_title_onway': "Yoldakiler",
      'orders_tab_title_completed': "Tamamlanan Siparişler",
      'orders_tab_title_default': "Siparişler",
      'orders_courier_manage': "Kurye Yönetimi",
      'orders_courier_desc': "Dükkanınızın 4 ana kuryesinin adını buradan güncelleyebilirsiniz.",
      'orders_courier_prefix': "Kurye",
      'orders_courier_cancel': "İptal",
      'orders_courier_save': "Kaydet",
'''

tm_keys = '''
      // Orders Page Extra
      'orders_tab_title_active': "Janly Yzarlama Paneli",
      'orders_tab_title_new': "Täze Gelenler",
      'orders_tab_title_prep': "Taýýarlanýanlar",
      'orders_tab_title_onway': "Ýoldakylar",
      'orders_tab_title_completed': "Tamamlanan Sargytlar",
      'orders_tab_title_default': "Sargytlar",
      'orders_courier_manage': "Kuryer Dolandyryşy",
      'orders_courier_desc': "Dükkanyňyzyň 4 esasy kuryeriniň adyny şu ýerden üýtgedip bilersiňiz.",
      'orders_courier_prefix': "Kuryer",
      'orders_courier_cancel': "Bes et",
      'orders_courier_save': "Ýatda sakla",
'''

ru_keys = '''
      // Orders Page Extra
      'orders_tab_title_active': "Панель отслеживания",
      'orders_tab_title_new': "Новые поступления",
      'orders_tab_title_prep': "Готовящиеся",
      'orders_tab_title_onway': "В пути",
      'orders_tab_title_completed': "Завершенные заказы",
      'orders_tab_title_default': "Заказы",
      'orders_courier_manage': "Управление курьерами",
      'orders_courier_desc': "Вы можете обновить имена 4 основных курьеров здесь.",
      'orders_courier_prefix': "Курьер",
      'orders_courier_cancel': "Отмена",
      'orders_courier_save': "Сохранить",
'''

content = content.replace("'tr': {", "'tr': {" + tr_keys)
content = content.replace("'tm': {", "'tm': {" + tm_keys)
content = content.replace("'ru': {", "'ru': {" + ru_keys)

with open('lib/translations/translations.dart', 'w', encoding='utf-8') as f:
    f.write(content)
