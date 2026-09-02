import sys
import re

with open('lib/translations/translations.dart', 'r', encoding='utf-8') as f:
    content = f.read()

tr_keys = '''
      // Orders Page Tabs & Stats
      'orders_stat_pending': "Bekleyen Siparişler",
      'orders_stat_earnings': "Bugünkü Kazanç",
      'orders_stat_waiting': "Onay Bekleyenler",
      'orders_tab_active': "Canlı Siparişler",
      'orders_tab_new': "Yeni",
      'orders_tab_prep': "Hazırlanıyor",
      'orders_tab_onway': "Yolda",
      'orders_tab_archive': "Arşiv",
      'orders_search_hint': "Müşteri veya telefon ara...",
      'orders_btn_couriers': "Kuryeler",
      'orders_showing': "sipariş gösteriliyor",
'''

tm_keys = '''
      // Orders Page Tabs & Stats
      'orders_stat_pending': "Garaşýan Sargytlar",
      'orders_stat_earnings': "Şu günki gazanç",
      'orders_stat_waiting': "Tassyklama garaşýan",
      'orders_tab_active': "Janly Sargytlar",
      'orders_tab_new': "Täze",
      'orders_tab_prep': "Taýýarlanýar",
      'orders_tab_onway': "Ýolda",
      'orders_tab_archive': "Arhiw",
      'orders_search_hint': "Müşderi ýa-da telefon gözle...",
      'orders_btn_couriers': "Kuryerler",
      'orders_showing': "sargyt görkezilýär",
'''

ru_keys = '''
      // Orders Page Tabs & Stats
      'orders_stat_pending': "Ожидающие",
      'orders_stat_earnings': "Заработок за сегодня",
      'orders_stat_waiting': "Ожидают подтверждения",
      'orders_tab_active': "Живые заказы",
      'orders_tab_new': "Новые",
      'orders_tab_prep': "Готовятся",
      'orders_tab_onway': "В пути",
      'orders_tab_archive': "Архив",
      'orders_search_hint': "Поиск...",
      'orders_btn_couriers': "Курьеры",
      'orders_showing': "заказов",
'''

content = content.replace("'tr': {", "'tr': {" + tr_keys)
content = content.replace("'tm': {", "'tm': {" + tm_keys)
content = content.replace("'ru': {", "'ru': {" + ru_keys)

with open('lib/translations/translations.dart', 'w', encoding='utf-8') as f:
    f.write(content)
