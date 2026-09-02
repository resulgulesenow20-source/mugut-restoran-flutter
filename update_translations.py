import re

with open('lib/translations/translations.dart', 'r', encoding='utf-8') as f:
    content = f.read()

tr_keys = '''
      // Dashboard & Shell
      'dashboard_greeting': "Merhaba",
      'dashboard_status': "Dükkan durumu harika!",
      'dashboard_active': "Aktif Siparişler",
      'dashboard_daily': "Günlük Kazanç",
      'dashboard_recent': "Son Siparişler",
      'dashboard_all': "Tümü →",
      'dashboard_shop_status': "DÜKKAN DURUMU",
      'dashboard_auto_approve': "OTOMATİK ONAY",
      'dashboard_delivery_mode': "TESLİMAT TÜRÜ",
      'dashboard_avg_time': "ORT. TESLİMAT SÜRESİ",
      'dashboard_forward': "KURYEYE AKTAR",
      'dashboard_open': "AÇIK",
      'dashboard_closed': "KAPALI",
      'dashboard_my_courier': "Kendi Kuryem",
      'dashboard_platform': "Platform Kuryesi",
      'shell_audio': "SESLİ BİLDİRİMLERE İZİN VER",
'''

tm_keys = '''
      // Dashboard & Shell
      'dashboard_greeting': "Salam",
      'dashboard_status': "Dükkan ýagdaýy gowy!",
      'dashboard_active': "Işjeň Sargytlar",
      'dashboard_daily': "Gündelik",
      'dashboard_recent': "Soňky Sargytlar",
      'dashboard_all': "Ählisi →",
      'dashboard_shop_status': "DÜKKANYŇ ÝAGDAÝY",
      'dashboard_auto_approve': "AWTOMAT TASSYKLAMA",
      'dashboard_delivery_mode': "ELTIP BERMEGŇ GÖRNÜŞI",
      'dashboard_avg_time': "ORT. ELTIP BERME WAGTY",
      'dashboard_forward': "KURYER FIRMASYNA GEÇIR",
      'dashboard_open': "AÇYK",
      'dashboard_closed': "ÝAPY",
      'dashboard_my_courier': "Öz kuryerim",
      'dashboard_platform': "Platforma kuryeri",
      'shell_audio': "⚡ SESLI DUÝDURMA RUGSAT BER",
'''

ru_keys = '''
      // Dashboard & Shell
      'dashboard_greeting': "Привет",
      'dashboard_status': "Статус отличный!",
      'dashboard_active': "Активные заказы",
      'dashboard_daily': "За день",
      'dashboard_recent': "Последние заказы",
      'dashboard_all': "Все →",
      'dashboard_shop_status': "СТАТУС МАГАЗИНА",
      'dashboard_auto_approve': "АВТО ПОДТВЕРЖДЕНИЕ",
      'dashboard_delivery_mode': "РЕЖИМ ДОСТАВКИ",
      'dashboard_avg_time': "СРЕД. ВРЕМЯ ДОСТАВКИ",
      'dashboard_forward': "ПЕРЕДАТЬ КУРЬЕРУ",
      'dashboard_open': "ОТКРЫТО",
      'dashboard_closed': "ЗАКРЫТО",
      'dashboard_my_courier': "Свой курьер",
      'dashboard_platform': "Курьер платформы",
      'shell_audio': "⚡ РАЗРЕШИТЬ ЗВУКОВЫЕ УВЕДОМЛЕНИЯ",
'''

content = content.replace("'tr': {", "'tr': {" + tr_keys)
content = content.replace("'tm': {", "'tm': {" + tm_keys)
content = content.replace("'ru': {", "'ru': {" + ru_keys)

with open('lib/translations/translations.dart', 'w', encoding='utf-8') as f:
    f.write(content)

print('Updated translations')
