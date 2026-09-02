import sys

with open('lib/pages/orders_page.dart', 'r', encoding='utf-8') as f:
    text = f.read()

# Fix const errors
text = text.replace('title: Row(\n          children: const [', 'title: Row(\n          children: [')
text = text.replace("const Text(\n                t('orders_courier_desc')", "Text(\n                t('orders_courier_desc')")
text = text.replace("const Text(t('orders_courier_cancel'))", "Text(t('orders_courier_cancel'))")
text = text.replace("const Text(t('orders_courier_save'))", "Text(t('orders_courier_save'))")

with open('lib/pages/orders_page.dart', 'w', encoding='utf-8') as f:
    f.write(text)
