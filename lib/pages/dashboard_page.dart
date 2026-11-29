import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../translations/translations.dart';
import '../widgets/orders_table.dart';


class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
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
    final appProvider = Provider.of<AppProvider>(context);
    final dataProvider = Provider.of<DataProvider>(context);
    final lang = appProvider.language;
    final orders = dataProvider.orders;

    String t(String key) => AppTranslations.translate(key, lang);

    // Calculations
    final counts = {
      'active': orders.where((o) => o.type != 'delivered' && o.type != 'cancelled').length,
      'new': orders.where((o) => o.type == 'new').length,
      'preparing': orders.where((o) => o.type == 'ready').length,
      'onway': orders.where((o) => o.type == 'on-way').length,
      'completed': orders.where((o) => o.type == 'delivered').length,
    };

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day, 0, 0, 0);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

    double dailyEarnings = 0.0;
    for (var order in orders) {
      final dt = order.timestamp?.toDate();
      final bool isToday = dt != null && dt.isAfter(todayStart) && dt.isBefore(todayEnd);
      if (isToday) {
        if (order.type == 'delivered' || order.status.toLowerCase().contains('teslim') || order.status.toLowerCase().contains('tamam')) {
          dailyEarnings += double.tryParse(order.total) ?? 0.0;
        }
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

    return Container(
      color: const Color(0xFFF8FAFC),
      child: LayoutBuilder(
        builder: (ctx, constraints) {
          final isMobile = constraints.maxWidth < 650;
          if (isMobile) {
            return _buildMobileDashboard(context, appProvider, dataProvider, lang, t);
          }
          return _buildDesktopDashboard(context, appProvider, dataProvider, filteredOrders, counts, dailyEarnings, lang, t);
        },
      ),
    );
  }

  Widget _buildMobileDashboard(
    BuildContext context,
    AppProvider appProvider,
    DataProvider dataProvider,
    String lang,
    String Function(String) t,
  ) {
    final orders = dataProvider.orders;
    final counts = {
      'active': orders.where((o) => o.type != 'delivered' && o.type != 'cancelled').length,
      'new': orders.where((o) => o.type == 'new').length,
      'preparing': orders.where((o) => o.type == 'ready').length,
      'onway': orders.where((o) => o.type == 'on-way').length,
      'completed': orders.where((o) => o.type == 'delivered').length,
    };

    final mobileOrders = orders.where((o) {
      final matchesTab = _activeTab == 'all' ||
          (_activeTab == 'active' && o.type != 'delivered' && o.type != 'cancelled') ||
          (_activeTab == 'new' && o.type == 'new') ||
          (_activeTab == 'preparing' && o.type == 'ready') ||
          (_activeTab == 'onway' && o.type == 'on-way') ||
          (_activeTab == 'completed' && o.type == 'delivered');

      if (!matchesTab) return false;

      if (_searchTerm.isEmpty) return true;
      final term = _searchTerm.toLowerCase();
      return o.customer.toLowerCase().contains(term) ||
          o.contact.contains(term) ||
          o.id.toLowerCase().contains(term) ||
          o.summary.toLowerCase().contains(term);
    }).toList();

    mobileOrders.sort((a, b) {
      final aTime = a.timestamp?.toDate() ?? DateTime(2000);
      final bTime = b.timestamp?.toDate() ?? DateTime(2000);
      return bTime.compareTo(aTime);
    });

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Controls: Search box (expanded) + Courier button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        hintText: lang == 'ru'
                            ? 'Клиент или телефон...'
                            : (lang == 'tr' ? 'Müşteri veya telefon...' : 'Müşderi ýa-da telefon...'),
                        hintStyle: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 14,
                          fontWeight: FontWeight.normal,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: Color(0xFF531ABF),
                          size: 22,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                      ),
                      onChanged: (v) {
                        setState(() {
                          _searchTerm = v;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                if (appProvider.isTaxiMode)
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => _showTaxiPriceSettingsDialog(context, appProvider),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.price_change_rounded, size: 20, color: Color(0xFF531ABF)),
                            const SizedBox(width: 8),
                            Text(
                              lang == 'ru' ? 'Тарифы' : (lang == 'tr' ? 'Tarifeler' : 'Nyrhlar'),
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => _showCourierManageDialog(context, t),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.two_wheeler_rounded, size: 22, color: Color(0xFF531ABF)),
                            const SizedBox(width: 8),
                            Text(
                              lang == 'ru' ? 'Курьеры' : (lang == 'tr' ? 'Kuryeler' : 'Kuryerler'),
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Mobile Status Filter Tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildMobileFilterChip('active', lang == 'ru' ? 'Активные' : (lang == 'tr' ? 'Aktif' : 'Aktiwi'), counts['active'] ?? 0),
                const SizedBox(width: 8),
                _buildMobileFilterChip('new', lang == 'ru' ? 'Новые' : (lang == 'tr' ? 'Yeni' : 'Täze'), counts['new'] ?? 0),
                const SizedBox(width: 8),
                _buildMobileFilterChip('preparing', lang == 'ru' ? 'Готовятся' : (lang == 'tr' ? 'Hazırlanıyor' : 'Taýynlanylýar'), counts['preparing'] ?? 0),
                const SizedBox(width: 8),
                _buildMobileFilterChip('onway', lang == 'ru' ? 'В пути' : (lang == 'tr' ? 'Yolda' : 'Ýolda'), counts['onway'] ?? 0),
                const SizedBox(width: 8),
                _buildMobileFilterChip('completed', lang == 'ru' ? 'Завершенные' : (lang == 'tr' ? 'Tamamlanan' : 'Tamamlanan'), counts['completed'] ?? 0),
                const SizedBox(width: 8),
                _buildMobileFilterChip('all', lang == 'ru' ? 'Все' : (lang == 'tr' ? 'Tümü' : 'Hemmesi'), orders.length),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Section Header: "Sargytlar" (left) + "{count} sargyt" (right)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  appProvider.isTaxiMode
                      ? (lang == 'ru' ? 'Вызовы' : (lang == 'tr' ? 'Çağrılar' : 'Sargytlar'))
                      : (lang == 'ru' ? 'Заказы' : (lang == 'tr' ? 'Siparişler' : 'Sargytlar')),
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF0F172A),
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  '${mobileOrders.length} ${appProvider.isTaxiMode ? (lang == 'ru' ? 'вызов' : (lang == 'tr' ? 'çağrı' : 'sargyt')) : (lang == 'ru' ? 'заказ' : (lang == 'tr' ? 'sipariş' : 'sargyt'))}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // List of cards
          if (mobileOrders.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(
                  lang == 'ru' ? 'Заказов не найдено' : (lang == 'tr' ? 'Sipariş bulunamadı' : 'Sargyt tapylmady'),
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: mobileOrders.length,
              itemBuilder: (ctx, idx) {
                final order = mobileOrders[idx];
                return _buildMobileOrderCard(context, order, dataProvider);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildMobileFilterChip(String tabKey, String label, int count) {
    final isSelected = _activeTab == tabKey;
    return InkWell(
      onTap: () {
        setState(() {
          _activeTab = tabKey;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF531ABF) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF531ABF) : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF531ABF).withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : const Color(0xFF475569),
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white.withValues(alpha: 0.25) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  count.toString(),
                  style: TextStyle(
                    color: isSelected ? Colors.white : const Color(0xFF64748B),
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMobileOrderCard(BuildContext context, OrderModel order, DataProvider dataProvider) {
    final double totalVal = double.tryParse(order.total) ?? 0.0;
    final String priceStr = totalVal.toStringAsFixed(2);
    final String shortId = order.id.length > 5 ? order.id.substring(order.id.length - 5) : order.id;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0).withValues(alpha: 0.8), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            OrdersTableWidget.showOrderDetails(
              context,
              order,
              onAction: (orderId, action, {String? courierName, String? reason}) async {
                try {
                  await dataProvider.handleOrderAction(orderId, action, courierName: courierName, reason: reason);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Row 1: #id + Status badge + Price
                Row(
                  children: [
                    Text(
                      '#$shortId',
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w900,
                        fontSize: 16.5,
                        color: const Color(0xFF0F172A),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _buildMobileStatusBadge(order.status),
                    const Spacer(),
                    Text(
                      '$priceStr TMT',
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w900,
                        fontSize: 16.5,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Row 2: Customer • Summary
                Text(
                  '${order.customer} • ${order.summary}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 14),

                // Divider line
                Container(height: 1, color: const Color(0xFFF1F5F9)),
                const SizedBox(height: 12),

                // Row 3: Time | Payment
                Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      size: 16,
                      color: Color(0xFF64748B),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      order.time,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      width: 1,
                      height: 12,
                      color: const Color(0xFFE2E8F0),
                    ),
                    const SizedBox(width: 16),
                    const Icon(
                      Icons.credit_card_outlined,
                      size: 16,
                      color: Color(0xFF64748B),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _getPaymentTitle(order.payment),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileStatusBadge(String status) {
    final s = status.toLowerCase();
    String text = 'Tamamlandy';
    Color bg = const Color(0xFFEDFDF2);
    Color fg = const Color(0xFF16A34A);
    IconData icon = Icons.check_circle_rounded;

    if (s.contains('yeni') || s.contains('onay') || s.contains('täze') || s.contains('garaş')) {
      text = 'Garaşylýar';
      bg = const Color(0xFFFEF3C7);
      fg = const Color(0xFFD97706);
      icon = Icons.access_time_rounded;
    } else if (s.contains('hazır') || s.contains('prep') || s.contains('taýýarlan')) {
      text = 'Taýynlanylýar';
      bg = const Color(0xFFE0F2FE);
      fg = const Color(0xFF0284C7);
      icon = Icons.restaurant_rounded;
    } else if (s.contains('yol') || s.contains('way') || s.contains('ýol')) {
      text = 'Ýolda';
      bg = const Color(0xFFFFEDD5);
      fg = const Color(0xFFEA580C);
      icon = Icons.delivery_dining_rounded;
    } else if (s.contains('iptal') || s.contains('cancel') || s.contains('ýatyr')) {
      text = 'Ýatyryldy';
      bg = const Color(0xFFFEE2E2);
      fg = const Color(0xFFDC2626);
      icon = Icons.cancel_rounded;
    } else {
      // Delivered / Tamamlandy
      text = 'Tamamlandy';
      bg = const Color(0xFFEDFDF2);
      fg = const Color(0xFF16A34A);
      icon = Icons.check_circle_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }

  String _getPaymentTitle(String payment) {
    final p = payment.toLowerCase();
    if (p.contains('kart') || p.contains('card') || p.contains('terminal')) {
      return 'Kart';
    }
    return 'Nagt';
  }

  Widget _buildDesktopDashboard(
    BuildContext context,
    AppProvider appProvider,
    DataProvider dataProvider,
    List<OrderModel> filteredOrders,
    Map<String, int> counts,
    double dailyEarnings,
    String lang,
    String Function(String) t,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Stats row (horizontal side-by-side)
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: appProvider.isTaxiMode ? Icons.local_taxi_rounded : Icons.shopping_bag_rounded,
                  label: appProvider.isTaxiMode ? (lang == 'ru' ? 'Активные вызовы' : 'Işjeň Çagyryşlar') : t('orders_stat_pending'),
                  value: counts['active'].toString(),
                  color: const Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.trending_up_rounded,
                  label: appProvider.isTaxiMode ? (lang == 'ru' ? 'Доход сегодня' : 'Gündelik Gazanç') : t('orders_stat_earnings'),
                  value: '${dailyEarnings.toStringAsFixed(2)} TMT',
                  color: const Color(0xFF16A34A),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  icon: appProvider.isTaxiMode ? Icons.notification_important_rounded : Icons.access_time_filled_rounded,
                  label: appProvider.isTaxiMode ? (lang == 'ru' ? 'Новые вызовы' : 'Garaşylýan Çagyryşlar') : t('orders_stat_waiting'),
                  value: counts['new'].toString(),
                  color: const Color(0xFF7C3AED),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Tab bar & search
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.2),
            ),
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
                        _buildTabBtn('active', appProvider.isTaxiMode ? (lang == 'ru' ? 'Активные' : 'Işjeň') : t('orders_tab_active'), counts['active']!, Icons.trending_up),
                        const SizedBox(width: 8),
                        _buildTabBtn('new', appProvider.isTaxiMode ? (lang == 'ru' ? 'Новые' : 'Täze Çagyryş') : t('orders_tab_new'), counts['new']!, Icons.info_outline),
                        const SizedBox(width: 8),
                        _buildTabBtn('preparing', appProvider.isTaxiMode ? (lang == 'ru' ? 'Принятые' : 'Kabul Edilen') : t('orders_tab_prep'), counts['preparing']!, Icons.access_time),
                        const SizedBox(width: 8),
                        _buildTabBtn('onway', appProvider.isTaxiMode ? (lang == 'ru' ? 'В пути' : 'Ýolda') : t('orders_tab_onway'), counts['onway']!, Icons.local_shipping),
                        const SizedBox(width: 8),
                        _buildTabBtn('completed', appProvider.isTaxiMode ? (lang == 'ru' ? 'Завершенные' : 'Tamamlanan') : t('orders_tab_archive'), counts['completed']!, Icons.check_circle_outline),
                      ],
                    ),
                  ),
                  const Divider(height: 28, color: Color(0xFFE2E8F0)),

                  // Controls (Search box & courier button)
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: TextField(
                            controller: _searchController,
                            style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w800, fontSize: 13.5),
                            decoration: InputDecoration(
                              hintText: t('orders_search_hint'),
                              hintStyle: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.w700, fontSize: 13),
                              prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF5D3EBC)),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Color(0xFF5D3EBC), width: 1.8),
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                            onChanged: (v) {
                              setState(() {
                                _searchTerm = v;
                              });
                            },
                          ),
                        ),
                      ),
                      if (appProvider.isTaxiMode) ...[
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          icon: const Icon(
                            Icons.price_change_rounded,
                            size: 20,
                            color: Color(0xFFD97706),
                          ),
                          label: Text(
                            lang == 'ru'
                                ? 'Тарифы поездки'
                                : (lang == 'tr' ? 'Fiyat Belirle' : 'Nyrhlary Kesgitlemek'),
                            style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w900, fontSize: 13),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFEF3C7),
                            foregroundColor: const Color(0xFF0F172A),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(color: Color(0xFFF59E0B), width: 1.5),
                            ),
                          ),
                          onPressed: () => _showTaxiPriceSettingsDialog(context, appProvider),
                        ),
                      ],
                      if (!appProvider.isTaxiMode) ...[
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          icon: const Icon(
                            Icons.two_wheeler_rounded,
                            size: 20,
                            color: Color(0xFF5D3EBC),
                          ),
                          label: Text(
                            t('orders_btn_couriers'),
                            style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w900, fontSize: 13),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF0F172A),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
                            ),
                          ),
                          onPressed: () => _showCourierManageDialog(context, t),
                        ),
                      ],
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
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.2),
            ),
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
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF0F172A)),
                      ),
                      Text(
                        '${filteredOrders.length} ' + t('orders_showing'),
                        style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w800, fontSize: 12.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  OrdersTableWidget(
                    orders: filteredOrders,
                    onAction: (orderId, action, {String? courierName, String? reason}) async {
                      try {
                        await dataProvider.handleOrderAction(orderId, action, courierName: courierName, reason: reason);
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
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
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
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.3,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 11,
                fontWeight: FontWeight.w900,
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
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Color(0xFF0F172A), fontSize: 13, fontWeight: FontWeight.w900),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Color(0xFF0F172A)),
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
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF7C3AED), // Canlı elektrik menekşe
                    Color(0xFF5D3EBC), // Zengin ana gelsin moru
                    Color(0xFF4C1D95), // Canlı asil mor
                  ],
                  stops: [0.0, 0.55, 1.0],
                )
              : null,
          color: active ? null : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? const Color(0xFF7C3AED) : const Color(0xFFCBD5E1),
            width: 1.2,
          ),
          boxShadow: [
            if (active)
              BoxShadow(
                color: const Color(0xFF5D3EBC).withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: active ? Colors.white : const Color(0xFF334155),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.nunito(
                color: active ? Colors.white : const Color(0xFF0F172A),
                fontWeight: FontWeight.w900,
                fontSize: 13,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: active ? Colors.white.withValues(alpha: 0.28) : const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                count.toString(),
                style: GoogleFonts.nunito(
                  color: active ? Colors.white : const Color(0xFF0F172A),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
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
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    final isTaxi = appProvider.isTaxiMode;
    final lang = appProvider.language;
    final controllers = dataProvider.courierNames
        .map((name) => TextEditingController(text: name))
        .toList();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(
                  isTaxi ? Icons.local_taxi_rounded : Icons.two_wheeler_rounded,
                  color: const Color(0xFF5D3EBC),
                ),
                const SizedBox(width: 8),
                Text(
                  isTaxi
                      ? (lang == 'ru' ? 'Управление водителями' : 'Sürüjileri Dolandyrmak')
                      : t('orders_courier_manage'),
                  style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                ),
              ],
            ),
            content: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isTaxi
                          ? (lang == 'ru'
                              ? 'Здесь вы можете изменить список водителей такси.'
                              : 'Taksi sürüjileriňiziň sanawyny şu ýerden üýtgedip bilersiňiz.')
                          : t('orders_courier_desc'),
                      style: const TextStyle(color: Color(0xFF0F172A), fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 16),
                    ...List.generate(controllers.length, (idx) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: controllers[idx],
                                style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w800, fontSize: 14),
                                decoration: InputDecoration(
                                  labelText: '${isTaxi ? (lang == 'ru' ? 'Водитель' : 'Sürüji') : t('orders_courier_prefix')} ${idx + 1}',
                                  labelStyle: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w700),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                ),
                              ),
                            ),
                            if (controllers.length > 1) ...[
                              const SizedBox(width: 6),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444)),
                                tooltip: 'Poz / Sil',
                                onPressed: () {
                                  setModalState(() {
                                    controllers.removeAt(idx);
                                  });
                                },
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('+ Täze Kurye Goş / Kurye Ekle', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF5D3EBC),
                        side: const BorderSide(color: Color(0xFF5D3EBC), width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        setModalState(() {
                          controllers.add(TextEditingController(text: 'Kurye ${controllers.length + 1}'));
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(t('orders_courier_cancel'), style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w800)),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.check_rounded, size: 16),
                label: Text(t('orders_courier_save')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5D3EBC),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () async {
                  final newNames = controllers.map((c) => c.text.trim()).where((name) => name.isNotEmpty).toList();
                  await dataProvider.updateCouriers(newNames);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Kuryerler üstünlikli ýatda saklandy! (Kaydedildi)', style: TextStyle(fontWeight: FontWeight.bold)),
                        backgroundColor: Color(0xFF16A34A),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }

  void _showTaxiPriceSettingsDialog(BuildContext context, AppProvider appProvider) {
    final shop = appProvider.shopInfo;
    final lang = appProvider.language.toLowerCase();
    final isRu = lang == 'ru';
    final isTr = lang == 'tr';

    final cityFareCtrl = TextEditingController(
      text: (shop?.cityFare ?? 15.0).toStringAsFixed(0),
    );
    final outOfCityFareCtrl = TextEditingController(
      text: (shop?.outOfCityFare ?? 30.0).toStringAsFixed(0),
    );
    final nightFareCtrl = TextEditingController(
      text: (shop?.nightFare ?? 20.0).toStringAsFixed(0),
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
            contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            actionsPadding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.price_change_rounded, color: Color(0xFFD97706), size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRu ? 'Тарифы на поездки' : (isTr ? 'Fiyat Belirle' : 'Nyrhlary Kesgitlemek'),
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isRu
                            ? 'Стоимость проезда по городу и за город'
                            : (isTr ? 'Şehir içi ve şehir dışı taksi ücreti' : 'Şäher içi we şäher daşy ýol tölegleri'),
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 6),
                    // Bilgi kutucuğu
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              isRu
                                  ? 'В приложении Gelsin на карточке вашего такси будет точно отображаться городской тариф.'
                                  : (isTr
                                      ? 'Gelsin uygulamasında taksi kartınızda tam olarak bu şehir içi ücret gösterilecektir.'
                                      : 'Gelsin müşderi programmasynda taksiňiziň kartasynda anyk şu şäher içi nyrhy görkeziler.'),
                              style: const TextStyle(fontSize: 12, color: Color(0xFF15803D), fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 1. Şehir İçi Fiyat
                    Text(
                      isRu ? 'Тариф по городу (TMT)' : (isTr ? 'Şehir İçi Standart Ücret (TMT)' : 'Şäher içi standart hyzmat nyrhy (TMT)'),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF1E293B)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: cityFareCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF0F172A)),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.location_city_rounded, color: Color(0xFF5D3EBC), size: 20),
                        suffixText: 'TMT',
                        suffixStyle: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF5D3EBC)),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF5D3EBC), width: 1.8)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Hızlı hazır butonlar
                    Wrap(
                      spacing: 6,
                      children: [15, 20, 25, 30].map((val) {
                        return ActionChip(
                          label: Text('$val TMT', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                          backgroundColor: const Color(0xFFF1F5F9),
                          onPressed: () {
                            setModalState(() {
                              cityFareCtrl.text = val.toString();
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),

                    // 2. Şehir Dışı Fiyat
                    Text(
                      isRu ? 'Тариф за город (TMT)' : (isTr ? 'Şehir Dışı Ücret (TMT)' : 'Şäher daşy hyzmat nyrhy (TMT)'),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF1E293B)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: outOfCityFareCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF0F172A)),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.alt_route_rounded, color: Color(0xFFD97706), size: 20),
                        suffixText: 'TMT',
                        suffixStyle: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFD97706)),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFD97706), width: 1.8)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Hızlı hazır butonlar
                    Wrap(
                      spacing: 6,
                      children: [30, 40, 50, 60].map((val) {
                        return ActionChip(
                          label: Text('$val TMT', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                          backgroundColor: const Color(0xFFF1F5F9),
                          onPressed: () {
                            setModalState(() {
                              outOfCityFareCtrl.text = val.toString();
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),

                    // 3. Gece Tarifesi
                    Text(
                      isRu ? 'Ночной тариф (TMT, опционально)' : (isTr ? 'Gece Tarifesi (TMT, isteğe bağlı)' : 'Gijeki tarife (TMT, islege görä)'),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF1E293B)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nightFareCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF0F172A)),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.nightlight_round, color: Color(0xFF6366F1), size: 20),
                        suffixText: 'TMT',
                        suffixStyle: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF6366F1)),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.8)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  isRu ? 'Отмена' : (isTr ? 'İptal' : 'Ýatyr'),
                  style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w800),
                ),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.save_rounded, size: 18),
                label: Text(isRu ? 'Сохранить' : (isTr ? 'Kaydet' : 'Ýatda sakla')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5D3EBC),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  final cityFare = double.tryParse(cityFareCtrl.text.trim()) ?? 15.0;
                  final outOfCityFare = double.tryParse(outOfCityFareCtrl.text.trim()) ?? 30.0;
                  final nightFare = double.tryParse(nightFareCtrl.text.trim()) ?? 20.0;
                  final priceStr = '${cityFare.toInt() == cityFare ? cityFare.toInt() : cityFare} TMT';

                  final updates = {
                    'cityFare': cityFare,
                    'standartPrice': cityFare,
                    'deliveryFee': cityFare,
                    'price': cityFare,
                    'priceEstimate': priceStr,
                    'outOfCityFare': outOfCityFare,
                    'nightFare': nightFare,
                  };

                  await appProvider.updateShopSettings(updates);

                  try {
                    final docId = appProvider.shopDocId ?? appProvider.shopInfo?.mugutId;
                    if (docId != null && docId.isNotEmpty) {
                      await FirebaseFirestore.instance.collection('Taksiler').doc(docId).set({
                        ...updates,
                        'updatedAt': FieldValue.serverTimestamp(),
                      }, SetOptions(merge: true));
                    }
                  } catch (_) {}

                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isRu ? 'Тарифы успешно обновлены!' : (isTr ? 'Taksi fiyatları başarıyla güncellendi!' : 'Taksi nyrhlary üstünlikli ýatda saklandy!'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        backgroundColor: const Color(0xFF16A34A),
                      ),
                    );
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
