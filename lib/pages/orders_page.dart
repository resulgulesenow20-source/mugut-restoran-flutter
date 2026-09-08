import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/data_provider.dart';
import '../providers/app_provider.dart';
import '../translations/translations.dart';
import '../widgets/orders_table.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  String _activeTab = 'active'; // 'active', 'new', 'preparing', 'onway', 'completed'
  String _searchTerm = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dataProvider = Provider.of<DataProvider>(context);
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);
    final orders = dataProvider.orders;

    // Calculations
    final counts = {
      'active': orders.where((o) => o.type != 'delivered' && o.type != 'cancelled').length,
      'new': orders.where((o) => o.type == 'new').length,
      'preparing': orders.where((o) => o.type == 'ready').length,
      'onway': orders.where((o) => o.type == 'on-way').length,
      'completed': orders.where((o) => o.type == 'delivered').length,
    };

    double dailyEarnings = 0.0;
    for (var order in orders) {
      if (order.type == 'delivered' || order.status.toLowerCase().contains('teslim') || order.status.toLowerCase().contains('tamam')) {
        dailyEarnings += double.tryParse(order.total) ?? 0.0;
      }
    }

    // Filtered list
    final filteredOrders = orders.where((o) {
      final matchesTab = _activeTab == 'all' ||
          (_activeTab == 'active' && o.type != 'delivered' && o.type != 'cancelled') ||
          (_activeTab == 'new' && o.type == 'new') ||
          (_activeTab == 'preparing' && o.type == 'ready') ||
          (_activeTab == 'onway' && o.type == 'on-way') ||
          (_activeTab == 'completed' && o.type == 'delivered');

      final matchesSearch = o.customer.toLowerCase().contains(_searchTerm.toLowerCase()) ||
          o.contact.contains(_searchTerm);

      return matchesTab && matchesSearch;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: LayoutBuilder(
        builder: (ctx, constraints) {
          final isMobile = constraints.maxWidth < 650;
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12.0 : 24.0,
              vertical: isMobile ? 12.0 : 24.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Stats row (horizontal side-by-side)
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        icon: Icons.shopping_bag_rounded,
                        label: t('orders_stat_pending'),
                        value: counts['active'].toString(),
                        color: const Color(0xFF2563EB),
                        isMobile: isMobile,
                      ),
                    ),
                    SizedBox(width: isMobile ? 8 : 16),
                    Expanded(
                      child: _buildStatCard(
                        icon: Icons.trending_up_rounded,
                        label: t('orders_stat_earnings'),
                        value: '${dailyEarnings.toStringAsFixed(2)} TMT',
                        color: const Color(0xFF16A34A),
                        isMobile: isMobile,
                      ),
                    ),
                    SizedBox(width: isMobile ? 8 : 16),
                    Expanded(
                      child: _buildStatCard(
                        icon: Icons.access_time_filled_rounded,
                        label: t('orders_stat_waiting'),
                        value: counts['new'].toString(),
                        color: const Color(0xFF7C3AED),
                        isMobile: isMobile,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isMobile ? 16 : 24),

            // Tab bar & search
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Tabs
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildTabBtn('active', t('orders_tab_active'), counts['active']!, Icons.trending_up),
                          const SizedBox(width: 8),
                          _buildTabBtn('new', t('orders_tab_new'), counts['new']!, Icons.info_outline),
                          const SizedBox(width: 8),
                          _buildTabBtn('preparing', t('orders_tab_prep'), counts['preparing']!, Icons.access_time),
                          const SizedBox(width: 8),
                          _buildTabBtn('onway', t('orders_tab_onway'), counts['onway']!, Icons.local_shipping),
                          const SizedBox(width: 8),
                          _buildTabBtn('completed', t('orders_tab_archive'), counts['completed']!, Icons.check_circle_outline),
                        ],
                      ),
                    ),
                    const Divider(height: 32),

                    // Controls (Search box & courier button)
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: t('orders_search_hint'),
                              prefixIcon: const Icon(Icons.search, size: 20),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            ),
                            onChanged: (v) {
                              setState(() {
                                _searchTerm = v;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.people_outline, size: 18),
                          label: Text(t('orders_btn_couriers')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black87,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(color: Colors.grey.shade300),
                            ),
                          ),
                          onPressed: () => _showCourierManageDialog(context, t),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Orders Table/Card container
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _getTabTitle(t),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        Text(
                          '${filteredOrders.length} ' + t('orders_showing'),
                          style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OrdersTableWidget(
                      orders: filteredOrders,
                      onAction: (orderId, action, {String? courierName}) async {
                        try {
                          await dataProvider.handleOrderAction(orderId, action, courierName: courierName);
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e')),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  ),
);
}

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    bool isMobile = false,
  }) {
    if (isMobile) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.3,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black87),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBtn(String value, String label, int count, IconData icon) {
    final active = _activeTab == value;
    return InkWell(
      onTap: () {
        setState(() {
          _activeTab = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF5D3EBC) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? const Color(0xFF5D3EBC) : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: active ? Colors.white : Colors.grey.shade700,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : Colors.grey.shade700,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: active ? Colors.white.withOpacity(0.2) : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                count.toString(),
                style: TextStyle(
                  color: active ? Colors.white : Colors.grey.shade700,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getTabTitle(Function(String) t) {
    switch (_activeTab) {
      case 'active':
        return t('orders_tab_title_active');
      case 'new':
        return t('orders_tab_title_new');
      case 'preparing':
        return t('orders_tab_title_prep');
      case 'onway':
        return t('orders_tab_title_onway');
      case 'completed':
        return t('orders_tab_title_completed');
      default:
        return t('orders_tab_title_default');
    }
  }

  void _showCourierManageDialog(BuildContext context, Function(String) t) {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    final controllers = dataProvider.courierNames
        .map((name) => TextEditingController(text: name))
        .toList();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.people_outline, color: Color(0xFF5D3EBC)),
            SizedBox(width: 8),
            Text(t('orders_courier_manage')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t('orders_courier_desc'),
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 16),
              ...List.generate(controllers.length, (idx) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: TextField(
                    controller: controllers[idx],
                    decoration: InputDecoration(
                      labelText: t('orders_courier_prefix') + ' ${idx + 1}',
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('orders_courier_cancel')),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.save, size: 16),
            label: Text(t('orders_courier_save')),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5D3EBC), foregroundColor: Colors.white),
            onPressed: () {
              final newNames = controllers.map((c) => c.text.trim()).toList();
              dataProvider.updateCouriers(newNames);
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }
}
