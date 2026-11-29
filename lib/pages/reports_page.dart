import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../translations/translations.dart';
import '../models/models.dart';
import '../widgets/orders_table.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  double _commissionRate = 10.0; // Varsayılan komisyon %10
  DateTime? _selectedDate = DateTime.now(); // default to today
  String _filterType = 'today'; // 'today', 'yesterday', 'month', 'custom', 'all'

  @override
  void initState() {
    super.initState();
    _fetchCommissionRate();
  }

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day.$month.${d.year}';
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(2023, 1, 1),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Senenamadan sene saýlaň',
      cancelText: 'Bes et',
      confirmText: 'Saýla',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF5D3EBC),
              onPrimary: Colors.white,
              onSurface: Color(0xFF1E293B),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _filterType = 'custom';
      });
    }
  }

  Future<void> _fetchCommissionRate() async {
    try {
      final dataProvider = Provider.of<DataProvider>(context, listen: false);
      if (dataProvider.shopMugutId.isNotEmpty) {
        final doc = await FirebaseFirestore.instance.collection('Dukkanlar').doc(dataProvider.shopMugutId).get();
        if (doc.exists) {
          final data = doc.data();
          if (data != null && data.containsKey('commission_rate')) {
            if (mounted) {
              setState(() {
                _commissionRate = (data['commission_rate'] as num).toDouble();
              });
            }
          }
        }
      }
    } catch (e) {
      debugPrint("Komisyon oranı çekilemedi: $e");
    }
  }

  List<OrderModel> _filterOrders(List<OrderModel> list) {
    if (_filterType == 'all') return list;
    final now = DateTime.now();
    if (_filterType == 'month') {
      return list.where((o) {
        final dt = o.timestamp?.toDate();
        if (dt == null) return false;
        return dt.year == now.year && dt.month == now.month;
      }).toList();
    }
    if (_selectedDate != null) {
      final start = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day, 0, 0, 0);
      final end = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day, 23, 59, 59, 999);
      return list.where((o) {
        final dt = o.timestamp?.toDate();
        if (dt == null) return false;
        return dt.isAfter(start) && dt.isBefore(end);
      }).toList();
    }
    return list;
  }

  String _getDateFilterLabel(String lang) {
    final isRu = lang == 'ru';
    if (_filterType == 'today') return isRu ? 'Сегодня' : 'Şu gün';
    if (_filterType == 'yesterday') return isRu ? 'Вчера' : 'Düýn';
    if (_filterType == 'month') return isRu ? 'В этом месяце' : 'Şu aý';
    if (_filterType == 'all') return isRu ? 'За все время' : 'Ähli wagt';
    if (_selectedDate != null) return _formatDate(_selectedDate!);
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final dataProvider = Provider.of<DataProvider>(context);
    final lang = appProvider.language;
    final isRu = lang == 'ru';
    String t(String k) => AppTranslations.translate(k, lang);
    final orders = dataProvider.orders;

    // Filter orders according to selected date / range
    final filteredAll = _filterOrders(orders);
    final completedOrders = filteredAll.where((o) => o.type == 'delivered').toList();
    final cancelledOrders = filteredAll.where((o) => o.type == 'cancelled').toList();

    // Sargytlaryň Sanawy (tamamlanan ve iptal edilenler)
    final displayOrders = [...completedOrders, ...cancelledOrders];

    double totalEarnings = 0.0;
    for (var o in completedOrders) {
      totalEarnings += double.tryParse(o.total) ?? 0.0;
    }
        
    final double commissionAmount = totalEarnings * (_commissionRate / 100);
    final double netEarnings = totalEarnings - commissionAmount;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.assessment, color: Color(0xFF5D3EBC)),
                const SizedBox(width: 8),
                Text(
                  t('reports_title'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              t('reports_desc'),
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 16),

            // Date Filter Row
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
                ],
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip(
                      label: isRu ? 'Сегодня' : 'Şu gün',
                      icon: Icons.today_rounded,
                      isSelected: _filterType == 'today',
                      onTap: () {
                        setState(() {
                          _filterType = 'today';
                          _selectedDate = DateTime.now();
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      label: isRu ? 'Вчера' : 'Düýn',
                      icon: Icons.history_rounded,
                      isSelected: _filterType == 'yesterday',
                      onTap: () {
                        setState(() {
                          _filterType = 'yesterday';
                          _selectedDate = DateTime.now().subtract(const Duration(days: 1));
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      label: isRu ? 'Этот месяц' : 'Şu aý',
                      icon: Icons.date_range_rounded,
                      isSelected: _filterType == 'month',
                      onTap: () {
                        setState(() {
                          _filterType = 'month';
                          _selectedDate = null;
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      label: _filterType == 'custom' && _selectedDate != null
                          ? '📅 ${_formatDate(_selectedDate!)}'
                          : (isRu ? '📅 Дата' : '📅 Sene saýlaň'),
                      icon: Icons.calendar_month_rounded,
                      isSelected: _filterType == 'custom',
                      onTap: () => _pickDate(context),
                      isHighlight: _filterType == 'custom',
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      label: isRu ? 'Все время' : 'Ähli wagt',
                      icon: Icons.all_inclusive_rounded,
                      isSelected: _filterType == 'all',
                      onTap: () {
                        setState(() {
                          _filterType = 'all';
                          _selectedDate = null;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Active Filter Notice
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF3E8FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFD8B4FE)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFF5D3EBC)),
                  const SizedBox(width: 8),
                  Text(
                    '${isRu ? 'Выбранный период' : 'Saýlanan döwür'}: ${_getDateFilterLabel(lang)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF5D3EBC), fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Metrics cards
            LayoutBuilder(builder: (ctx, constraints) {
              final isWide = constraints.maxWidth > 700;
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: isWide ? 3 : 1,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: isWide ? 3.5 : 4,
                children: [
                  _buildReportCard(t('reports_gross_sales'), '${totalEarnings.toStringAsFixed(2)} TMT', Icons.wallet, Colors.green),
                  _buildReportCard('${t('reports_system_cut')} (%${_commissionRate.toInt()})', '${commissionAmount.toStringAsFixed(2)} TMT', Icons.money_off, Colors.red),
                  _buildReportCard(t('reports_net_earnings'), '${netEarnings.toStringAsFixed(2)} TMT', Icons.account_balance_wallet, Colors.blue),
                ],
              );
            }),
            const SizedBox(height: 24),

            // Details card
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('reports_summary_title'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 16),
                    _buildSummaryRow(t('reports_completed_orders'), completedOrders.length.toString(), Colors.green),
                    const Divider(),
                    _buildSummaryRow(t('reports_cancelled_orders'), cancelledOrders.length.toString(), Colors.red),
                    const Divider(),
                    _buildSummaryRow(t('reports_gross_earnings'), '${totalEarnings.toStringAsFixed(2)} TMT', Colors.black87),
                    const Divider(),
                    _buildSummaryRow('${t('reports_system_commission')} (%${_commissionRate.toInt()})', '-${commissionAmount.toStringAsFixed(2)} TMT', Colors.red),
                    const Divider(),
                    _buildSummaryRow(t('reports_net_payable'), '${netEarnings.toStringAsFixed(2)} TMT', Colors.green),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Sargytlaryň Sanawy we Yzarlaýyş Bölümi (Order List & Tracking for Selected Date)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.format_list_bulleted_rounded, color: Color(0xFF5D3EBC)),
                    const SizedBox(width: 8),
                    Text(
                      isRu ? 'Список заказов и отслеживание' : 'Sargytlaryň Sanawy we Yzarlaýyş',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '${displayOrders.length} ${isRu ? 'заказов' : 'sargyt'}',
                    style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (displayOrders.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 40, color: Colors.grey.shade400),
                      const SizedBox(height: 8),
                      Text(
                        isRu ? 'За выбранный период заказов не найдено' : 'Saýlanan döwürde hiç hili sargyt tapylmady',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: displayOrders.length,
                itemBuilder: (ctx, idx) {
                  final order = displayOrders[idx];
                  final isDelivered = order.type == 'delivered';

                  return Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: InkWell(
                      onTap: () {
                        OrdersTableWidget.showOrderDetails(
                          context,
                          order,
                          onAction: (orderId, action, {courierName, reason}) async {
                            await dataProvider.handleOrderAction(orderId, action, courierName: courierName, reason: reason);
                          },
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: isDelivered ? Colors.green.shade50 : Colors.red.shade50,
                              radius: 20,
                              child: Icon(
                                isDelivered ? Icons.check_circle_rounded : Icons.cancel_rounded,
                                color: isDelivered ? Colors.green : Colors.red,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          '#${order.dailyOrderNumber > 0 ? order.dailyOrderNumber : (idx + 1)} ${order.customer}',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: isDelivered ? Colors.green.shade50 : Colors.red.shade50,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '${order.total} TMT',
                                          style: TextStyle(
                                            color: isDelivered ? Colors.green : Colors.red,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${t("nav_courier")}: ${order.courierName ?? t("order_not_assigned")} • ${t("table_payment")}: ${order.payment}',
                                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(order.time, style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold, fontSize: 13)),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      isRu ? 'Отследить' : 'Yzarla',
                                      style: const TextStyle(color: Color(0xFF5D3EBC), fontWeight: FontWeight.bold, fontSize: 12),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: Color(0xFF5D3EBC)),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    bool isHighlight = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF5D3EBC) : (isHighlight ? const Color(0xFF5D3EBC) : Colors.transparent),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : const Color(0xFF475569),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}
