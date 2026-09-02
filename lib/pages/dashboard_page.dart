import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../translations/translations.dart';
import '../widgets/orders_table.dart';

class _DropdownSetting extends StatelessWidget {
  final String title;
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final Color color;
  final Color bgColor;

  const _DropdownSetting({
    required this.title,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.grey, letterSpacing: 0.5),
        ),
        const SizedBox(height: 8),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : items.first,
              isExpanded: true,
              icon: Icon(Icons.keyboard_arrow_down, color: color),
              items: items.map((String item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(
                    item,
                    style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13),
                  ),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final dataProvider = Provider.of<DataProvider>(context);
    final shop = appProvider.shopInfo;
    final lang = appProvider.language;

    String t(String key) => AppTranslations.translate(key, lang);

    // Calculate dynamic stats
    final activeOrdersCount = dataProvider.orders.where((o) => o.type != 'delivered').length;
    final menuItemsCount = dataProvider.menuItems.length;
    
    double dailyEarnings = 0.0;
    for (var order in dataProvider.orders) {
      if (order.type == 'delivered' || order.status.toLowerCase().contains('teslim') || order.status.toLowerCase().contains('tamam')) {
        dailyEarnings += double.tryParse(order.total) ?? 0.0;
      }
    }

    final stats = [
      {
        'title': t('nav_menu') + ' Önüm / Товар',
        'value': menuItemsCount.toString(),
        'icon': Icons.restaurant_menu,
        'color': Colors.blue,
        'bg': Colors.blue.shade50
      },
      {
        'title': t('dashboard_active'),
        'value': activeOrdersCount.toString(),
        'icon': Icons.local_fire_department,
        'color': const Color(0xFF5D3EBC),
        'bg': const Color(0xFFEBE6F8)
      },
      {
        'title': t('dashboard_daily'),
        'value': '${dailyEarnings.toStringAsFixed(2)} TMT',
        'icon': Icons.account_balance_wallet,
        'color': Colors.green,
        'bg': Colors.green.shade50
      }
    ];

    // Filter active/recent orders
    final recentOrders = dataProvider.orders.where((o) => o.type != 'delivered' && o.type != 'cancelled').toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t('dashboard_greeting') + ', ${shop?.restaurantName ?? 'Restoran'} 👋',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: Colors.black87),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${DateTime.now().day} ${_getMonthName(DateTime.now().month, lang)} ${DateTime.now().year} • ' + t('dashboard_status'),
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Settings Card
            Container(
              padding: const EdgeInsets.all(20.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _DropdownSetting(
                    title: t('dashboard_shop_status'),
                    value: shop?.isOpen == true ? t('dashboard_open') : t('dashboard_closed'),
                    items: [t('dashboard_open'), t('dashboard_closed')],
                    color: shop?.isOpen == true ? Colors.green.shade700 : Colors.red.shade700,
                    bgColor: shop?.isOpen == true ? Colors.green.shade50 : Colors.red.shade50,
                    onChanged: (val) {
                      if (val != null) {
                         appProvider.updateShopSettings({'isOpen': val == t('dashboard_open')});
                      }
                    }
                  ),
                  _DropdownSetting(
                    title: t('dashboard_auto_approve'),
                    value: shop?.autoApprove == true ? t('dashboard_open') : t('dashboard_closed'),
                    items: [t('dashboard_open'), t('dashboard_closed')],
                    color: shop?.autoApprove == true ? Colors.green.shade700 : Colors.grey.shade700,
                    bgColor: shop?.autoApprove == true ? Colors.green.shade50 : Colors.grey.shade100,
                    onChanged: (val) {
                      if (val != null) {
                         appProvider.updateShopSettings({'autoApprove': val == t('dashboard_open')});
                      }
                    }
                  ),
                  _DropdownSetting(
                    title: t('dashboard_delivery_mode'),
                    value: shop?.deliveryMode == 'Platform Kuryesi' ? t('dashboard_platform') : t('dashboard_my_courier'),
                    items: [t('dashboard_my_courier'), t('dashboard_platform')],
                    color: Colors.deepPurple.shade700,
                    bgColor: Colors.deepPurple.shade50,
                    onChanged: (val) {
                      if (val != null) {
                         String dbVal = val == t('dashboard_my_courier') ? 'Kendi Kuryem' : 'Platform Kuryesi';
                         appProvider.updateShopSettings({'deliveryMode': dbVal});
                      }
                    }
                  ),
                  _DropdownSetting(
                    title: t('dashboard_avg_time'),
                    value: (shop?.deliveryTime ?? '30 min').replaceAll('dk', 'min'),
                    items: const ['15 min', '30 min', '45 min', '60 min', '90 min'],
                    color: Colors.green.shade700,
                    bgColor: Colors.green.shade50,
                    onChanged: (val) {
                      if (val != null) {
                         appProvider.updateShopSettings({
                           'deliveryTime': val, 
                           'avgPrepTime': int.tryParse(val.replaceAll(RegExp(r'[^0-9]'), '')) ?? 30
                         });
                      }
                    }
                  ),
                  _DropdownSetting(
                    title: t('dashboard_forward'),
                    value: shop?.forwardToCourier == true ? t('dashboard_open') : t('dashboard_closed'),
                    items: [t('dashboard_open'), t('dashboard_closed')],
                    color: shop?.forwardToCourier == true ? Colors.green.shade700 : Colors.grey.shade700,
                    bgColor: shop?.forwardToCourier == true ? Colors.green.shade50 : Colors.grey.shade100,
                    onChanged: (val) {
                      if (val != null) {
                         appProvider.updateShopSettings({'forwardToCourier': val == t('dashboard_open')});
                      }
                    }
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Stats Grid
            LayoutBuilder(
              builder: (ctx, constraints) {
                final columns = constraints.maxWidth > 800 ? 3 : 1;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: columns == 3 ? 2.5 : 4,
                  ),
                  itemCount: stats.length,
                  itemBuilder: (ctx, idx) {
                    final stat = stats[idx];
                    return Container(
                      padding: const EdgeInsets.all(20.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: stat['bg'] as Color,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              stat['icon'] as IconData,
                              color: stat['color'] as Color,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stat['title'] as String,
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  stat['value'] as String,
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Colors.black87),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 32),

            // Recent Orders Section
            Container(
              padding: const EdgeInsets.all(20.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.flash_on, color: Color(0xFF5D3EBC)),
                          const SizedBox(width: 8),
                          Text(
                            t('dashboard_recent'),
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () => appProvider.setActivePage('orders'),
                        child: Text(t('dashboard_all'), style: TextStyle(color: Color(0xFF5D3EBC), fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  OrdersTableWidget(
                    orders: recentOrders,
                    onAction: (orderId, action, {String? courierName}) async {
                      try {
                        await dataProvider.handleOrderAction(orderId, action, courierName: courierName);
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('İşlem başarısız: $e')),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getMonthName(int month, String lang) {
    if (lang == 'ru') {
      const months = ['Янв', 'Фев', 'Мар', 'Апр', 'Май', 'Июн', 'Июл', 'Авг', 'Сен', 'Окт', 'Ноя', 'Дек'];
      return months[month - 1];
    } else if (lang == 'tr') {
      const months = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
      return months[month - 1];
    }
    const months = ['Ýanwar', 'Fewral', 'Mart', 'Aprel', 'Maý', 'Iýun', 'Iýul', 'Awgust', 'Sentýabr', 'Oktýabr', 'Noýabr', 'Dekabr'];
    return months[month - 1];
  }
}
