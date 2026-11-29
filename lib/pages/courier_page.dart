import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../translations/translations.dart';
import '../models/models.dart';
import '../widgets/orders_table.dart';

class CourierPage extends StatefulWidget {
  const CourierPage({super.key});

  @override
  State<CourierPage> createState() => _CourierPageState();
}

class _CourierPageState extends State<CourierPage> {
  DateTime? _selectedDate = DateTime.now();

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day.$month.${d.year}';
  }

  String _getDateFilterTitle(String lang) {
    final now = DateTime.now();
    if (_selectedDate == null) {
      return lang == 'ru' ? 'Все заказы' : 'Ähli Wagtyň Sargytlary';
    }
    if (_isSameDay(_selectedDate!, now)) {
      return AppTranslations.translate('courier_today_orders', lang);
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (_isSameDay(_selectedDate!, yesterday)) {
      return lang == 'ru' ? 'Вчерашние заказы' : 'Düýnki Sargytlar';
    }
    return '${_formatDate(_selectedDate!)} ${lang == 'ru' ? 'Заказы' : 'Sargytlary'}';
  }

  String _getDeliveredTitle(String lang) {
    final now = DateTime.now();
    if (_selectedDate == null) {
      return lang == 'ru' ? 'Все доставленные' : 'Eltip Berlen Sargytlar';
    }
    if (_isSameDay(_selectedDate!, now)) {
      return AppTranslations.translate('courier_today_delivered', lang);
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (_isSameDay(_selectedDate!, yesterday)) {
      return lang == 'ru' ? 'Вчера доставленные' : 'Düýn Eltip Berlenler';
    }
    return '${_formatDate(_selectedDate!)} ${lang == 'ru' ? 'Доставленные' : 'Eltip Berlenler'}';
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
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final dataProvider = Provider.of<DataProvider>(context);
    final lang = appProvider.language;
    final isRu = lang == 'ru';
    String t(String k) => AppTranslations.translate(k, lang);
    final now = DateTime.now();

    final isToday = _selectedDate != null && _isSameDay(_selectedDate!, now);
    final isYesterday = _selectedDate != null && _isSameDay(_selectedDate!, now.subtract(const Duration(days: 1)));
    final isAll = _selectedDate == null;
    final isCustomDate = _selectedDate != null && !isToday && !isYesterday;

    // Siparişleri filtrele (seçilen tarihe göre teslim edilmiş olanlar)
    final allDelivered = dataProvider.orders.where((o) => o.type == 'delivered').toList();
    final activeCourierOrders = dataProvider.orders.where((o) =>
      o.type == 'on-way' || (o.type == 'ready' && o.courierName != null && o.courierName!.isNotEmpty)
    ).toList();

    List<OrderModel> deliveredOrders;
    if (_selectedDate == null) {
      deliveredOrders = allDelivered;
    } else {
      final startOfDay = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day, 0, 0, 0);
      final endOfDay = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day, 23, 59, 59, 999);
      deliveredOrders = allDelivered.where((o) {
        final dt = o.timestamp?.toDate();
        if (dt == null) return false;
        return dt.isAfter(startOfDay) && dt.isBefore(endOfDay);
      }).toList();
    }
    
    // Alt listeler
    final cashOrders = <OrderModel>[];
    final posOrders = <OrderModel>[];
    final onlineOrders = <OrderModel>[];

    // Toplamları hesapla
    int totalPackages = deliveredOrders.length;
    double totalCash = 0.0;
    double totalPos = 0.0;
    double totalOnline = 0.0;
    
    // Kurye performans verileri: Map<KuryeAdı, Map<VeriTipi, dynamic>>
    Map<String, Map<String, dynamic>> courierStats = {};
    
    for (var name in dataProvider.courierNames) {
      courierStats[name] = {'packages': 0, 'activePackages': 0, 'totalAmount': 0.0, 'orders': <OrderModel>[]};
    }

    for (var o in deliveredOrders) {
      double amount = double.tryParse(o.total) ?? 0.0;
      String payment = o.payment.toLowerCase();
      
      if (payment.contains('nakit') || payment.contains('cash')) {
        totalCash += amount;
        cashOrders.add(o);
      } else if (payment.contains('kart') || payment.contains('kredi') || payment.contains('pos')) {
        totalPos += amount;
        posOrders.add(o);
      } else {
        totalOnline += amount;
        onlineOrders.add(o);
      }
      
      // Kurye istatistikleri
      String? cName = o.courierName?.trim();
      if (cName != null && cName.isNotEmpty) {
        if (!courierStats.containsKey(cName)) {
           courierStats[cName] = {'packages': 0, 'activePackages': 0, 'totalAmount': 0.0, 'orders': <OrderModel>[]};
        }
        courierStats[cName]!['packages'] = (courierStats[cName]!['packages'] as int) + 1;
        courierStats[cName]!['totalAmount'] = (courierStats[cName]!['totalAmount'] as double) + amount;
        (courierStats[cName]!['orders'] as List<OrderModel>).add(o);
      }
    }

    // Aktif yoldaki siparişleri de kuryelerine ekle
    for (var o in activeCourierOrders) {
      String? cName = o.courierName?.trim();
      if (cName != null && cName.isNotEmpty) {
        if (!courierStats.containsKey(cName)) {
          courierStats[cName] = {'packages': 0, 'activePackages': 0, 'totalAmount': 0.0, 'orders': <OrderModel>[]};
        }
        courierStats[cName]!['activePackages'] = ((courierStats[cName]!['activePackages'] ?? 0) as int) + 1;
        (courierStats[cName]!['orders'] as List<OrderModel>).add(o);
      }
    }

    return Container(
      color: const Color(0xFFF8F9FA),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Date Filter Bar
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
                    _buildDateChip(
                      label: isRu ? 'Сегодня' : 'Şu gün',
                      icon: Icons.today_rounded,
                      isSelected: isToday,
                      onTap: () => setState(() => _selectedDate = DateTime.now()),
                    ),
                    const SizedBox(width: 8),
                    _buildDateChip(
                      label: isRu ? 'Вчера' : 'Düýn',
                      icon: Icons.history_rounded,
                      isSelected: isYesterday,
                      onTap: () => setState(() => _selectedDate = DateTime.now().subtract(const Duration(days: 1))),
                    ),
                    const SizedBox(width: 8),
                    _buildDateChip(
                      label: isCustomDate ? '📅 ${_formatDate(_selectedDate!)}' : (isRu ? '📅 Дата' : '📅 Sene saýlaň'),
                      icon: Icons.calendar_month_rounded,
                      isSelected: isCustomDate,
                      onTap: () => _pickDate(context),
                      isHighlight: isCustomDate,
                    ),
                    const SizedBox(width: 8),
                    _buildDateChip(
                      label: isRu ? 'Все время' : 'Ähli wagt',
                      icon: Icons.all_inclusive_rounded,
                      isSelected: isAll,
                      onTap: () => setState(() => _selectedDate = null),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Sene Sargytlary Title
            Row(
              children: [
                const Icon(Icons.bolt, color: Color(0xFF5D3EBC)),
                const SizedBox(width: 8),
                Text(
                  _getDateFilterTitle(lang),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Sargytlar Kartları (Mobil'de de 2 kolon)
            LayoutBuilder(
              builder: (ctx, constraints) {
                final isWide = constraints.maxWidth > 800;
                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: isWide ? 4 : 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: isWide ? 2.5 : 2.0,
                  children: [
                    _buildSummaryCard(context, t('courier_all_packages'), t('courier_total_pkg'), totalPackages.toString(), Icons.inventory_2_outlined, const Color(0xFF5D3EBC), const Color(0xFFFFF3E0), deliveredOrders),
                    _buildSummaryCard(context, t('courier_cash_orders'), t('courier_total_cash'), '${totalCash.toStringAsFixed(2)} TMT', Icons.payments_outlined, Colors.green, Colors.green.shade50, cashOrders),
                    _buildSummaryCard(context, t('courier_pos_orders'), t('courier_total_pos'), '${totalPos.toStringAsFixed(2)} TMT', Icons.credit_card_outlined, Colors.blue, Colors.blue.shade50, posOrders),
                    _buildSummaryCard(context, t('courier_online_orders'), t('courier_online_pay'), '${totalOnline.toStringAsFixed(2)} TMT', Icons.language_outlined, Colors.purple, Colors.purple.shade50, onlineOrders),
                  ],
                );
              }
            ),
            const SizedBox(height: 32),

            // 🛵 KURYEDÄKİ IŞJEŇ / YOLDAKY PAKETLER (Aktif Paketler)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF5D3EBC).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.delivery_dining_rounded, color: Color(0xFF5D3EBC), size: 20),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      isRu ? 'Активные заказы у курьеров' : 'Kuryedäki Işjeň / Yoldaky Paketler',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: activeCourierOrders.isNotEmpty ? const Color(0xFF5D3EBC) : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${activeCourierOrders.length} ${isRu ? "пакет(ов)" : "paket"}',
                    style: TextStyle(
                      color: activeCourierOrders.isNotEmpty ? Colors.white : Colors.grey.shade700,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (activeCourierOrders.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_outline_rounded, color: Colors.green.shade400, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        isRu ? 'Сейчас нет активных пакетов на доставке у курьеров.' : 'Häzirki wagtda ýolda / kuryede garaşýan işjeň paket ýok.',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: activeCourierOrders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (ctx, idx) {
                  final o = activeCourierOrders[idx];
                  final cName = o.courierName?.trim() ?? '';

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          backgroundColor: const Color(0xFF5D3EBC).withValues(alpha: 0.1),
                          radius: 20,
                          child: const Icon(Icons.two_wheeler_rounded, color: Color(0xFF5D3EBC), size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '#${o.dailyOrderNumber > 0 ? o.dailyOrderNumber : (idx + 1)} ${o.customer}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF5D3EBC).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: const Color(0xFF5D3EBC).withValues(alpha: 0.3)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.person_pin_circle_rounded, size: 12, color: Color(0xFF5D3EBC)),
                                        const SizedBox(width: 4),
                                        Text(
                                          cName.isNotEmpty ? cName : 'Kuryer bellenmedik',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF5D3EBC)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${o.total} TMT • ${o.payment} • ${o.address}',
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Action buttons: Kurye Çalşyr (Swap), Kuryeden Çykar (Remove)
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            // 1. Kurye Çalşyr / Çykar (Detailed dialog)
                            ElevatedButton.icon(
                              icon: const Icon(Icons.swap_horiz_rounded, size: 15),
                              label: Text(isRu ? 'Сменить' : 'Kurye Çalşyr', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF5D3EBC),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                elevation: 0,
                              ),
                              onPressed: () {
                                OrdersTableWidget.showCourierReassignOrRemoveDialog(context, o);
                              },
                            ),
                            // 2. Kuryeden Çykar (One-tap unassign & return to kitchen)
                            OutlinedButton.icon(
                              icon: const Icon(Icons.person_remove_rounded, size: 15, color: Color(0xFFDC2626)),
                              label: Text(isRu ? 'Снять' : 'Kuryeden Çykar', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFFDC2626))),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFFDC2626), width: 1.2),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (c) => AlertDialog(
                                    title: Text(isRu ? 'Снять заказ с курьера?' : 'Paketi kuryeden aýyrmak isleýärsiňizmi?'),
                                    content: Text(
                                      isRu
                                          ? 'Заказ #${o.dailyOrderNumber > 0 ? o.dailyOrderNumber : o.id} (${o.customer}) будет снят с курьера ${cName.isNotEmpty ? cName : ""} и возвращен в список готовящихся.'
                                          : '#${o.dailyOrderNumber > 0 ? o.dailyOrderNumber : o.id} (${o.customer}) sargydy kuryeden aýrylyp, aşhana/taýynlanylýar sanawyna geçiriler.',
                                    ),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(c, false), child: Text(isRu ? 'Отмена' : 'Bes et')),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
                                        onPressed: () => Navigator.pop(c, true),
                                        child: Text(isRu ? 'Снять с курьера' : 'Kuryeden aýyr'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  await dataProvider.changeOrderCourier(o.firestoreId, null, returnToPreparing: true);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(isRu ? 'Заказ снят с курьера!' : 'Paket kuryeden aýryldy we taýynlanylýar sanawyna dolandy.'),
                                        backgroundColor: const Color(0xFFD97706),
                                      ),
                                    );
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            const SizedBox(height: 32),
            
            // Kurye Performansı Title
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.two_wheeler_rounded, color: Color(0xFF5D3EBC)),
                    const SizedBox(width: 8),
                    Text(
                      t('courier_perf'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.settings_rounded, size: 16),
                  label: Text(t('orders_btn_couriers'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D3EBC),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => _showCourierManageDialog(context, t),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Kurye Performansı Kartları
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: courierStats.entries.map((e) {
                String name = e.key;
                int pkgs = e.value['packages'];
                int activePkgs = e.value['activePackages'] ?? 0;
                double total = e.value['totalAmount'];
                List<OrderModel> cOrders = e.value['orders'] as List<OrderModel>;
                String verim = pkgs > 0 ? '%100' : '%0';
                
                return InkWell(
                  onTap: () => _showOrderListDialog(context, '$name - ${t("nav_orders")}', cOrders),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 300,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade100),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: const Color(0xFF5D3EBC),
                          radius: 24,
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'K',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              const SizedBox(height: 4),
                              Text(
                                activePkgs > 0
                                    ? '$pkgs Eltildi • $activePkgs Ýolda | ${total.toStringAsFixed(2)} TMT'
                                    : '$pkgs Paket | ${total.toStringAsFixed(2)} TMT',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: pkgs > 0 ? Colors.green.shade50 : (activePkgs > 0 ? const Color(0xFF5D3EBC).withValues(alpha: 0.1) : Colors.grey.shade100),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            activePkgs > 0 ? '$activePkgs Ýolda' : '$verim Verim',
                            style: TextStyle(
                              color: pkgs > 0 ? Colors.green : (activePkgs > 0 ? const Color(0xFF5D3EBC) : Colors.grey),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        )
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            
            const SizedBox(height: 32),
            
            // Eltip Berlenler Title
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.check_circle_outline, color: Colors.green),
                    const SizedBox(width: 8),
                    Text(
                      _getDeliveredTitle(lang),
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
                    '${deliveredOrders.length} ${t("order_delivery")}',
                    style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                )
              ],
            ),
            const SizedBox(height: 16),
            
            // Teslimatlar Listesi (Tıklanıp Takip Edilebilir / Details)
            if (deliveredOrders.isEmpty)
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
                        t('courier_no_delivery'),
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
                itemCount: deliveredOrders.length,
                itemBuilder: (ctx, idx) {
                  final order = deliveredOrders[idx];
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
                              backgroundColor: Colors.green.shade50,
                              radius: 20,
                              child: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 22),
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
                                          color: Colors.green.shade50,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '${order.total} TMT',
                                          style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12),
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

  Widget _buildDateChip({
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

  Widget _buildSummaryCard(BuildContext context, String dialogTitle, String label, String value, IconData icon, Color iconColor, Color bgColor, List<OrderModel> orders) {
    return InkWell(
      onTap: () => _showOrderListDialog(context, dialogTitle, orders),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showOrderListDialog(BuildContext context, String title, List<OrderModel> orders) {
    final lang = Provider.of<AppProvider>(context, listen: false).language;
    final isRu = lang == 'ru';
    String t(String k) => AppTranslations.translate(k, lang);
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog.fullscreen(
          child: Column(
            children: [
              AppBar(
                title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                leading: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
                backgroundColor: Colors.white,
                foregroundColor: Colors.black87,
                elevation: 0,
              ),
              Expanded(
                child: orders.isEmpty
                    ? Center(child: Text(t('courier_no_pkg_cat')))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: orders.length,
                        itemBuilder: (ctx, idx) {
                          final o = orders[idx];
                          return Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(color: Colors.grey.shade200),
                            ),
                            child: InkWell(
                              onTap: () {
                                Navigator.of(ctx).pop();
                                OrdersTableWidget.showOrderDetails(
                                  context,
                                  o,
                                  onAction: (orderId, action, {courierName, reason}) async {
                                    await Provider.of<DataProvider>(context, listen: false).handleOrderAction(orderId, action, courierName: courierName, reason: reason);
                                  },
                                );
                              },
                              borderRadius: BorderRadius.circular(8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.green.shade50,
                                  child: const Icon(Icons.delivery_dining_rounded, color: Colors.green),
                                ),
                                title: Text('${o.customer} - ${o.total} TMT', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                subtitle: Text('${t("table_payment")}: ${o.payment}\n${t("nav_courier")}: ${o.courierName ?? t("order_not_assigned")}', style: const TextStyle(fontSize: 12)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (o.type == 'on-way' || o.status == 'yolda') ...[
                                      IconButton(
                                        tooltip: isRu ? 'Сменить / Снять курьера' : 'Kurye Çalşyr / Çykar',
                                        icon: const Icon(Icons.swap_horiz_rounded, color: Color(0xFF5D3EBC)),
                                        onPressed: () {
                                          Navigator.of(ctx).pop();
                                          OrdersTableWidget.showCourierReassignOrRemoveDialog(context, o);
                                        },
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(o.time, style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 2),
                                        Text(isRu ? 'Отследить >' : 'Yzarla >', style: const TextStyle(color: Color(0xFF5D3EBC), fontSize: 11, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ],
                                ),
                                isThreeLine: true,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCourierManageDialog(BuildContext context, Function(String) t) {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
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
                const Icon(Icons.two_wheeler_rounded, color: Color(0xFF5D3EBC)),
                const SizedBox(width: 8),
                Text(t('orders_courier_manage'), style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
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
                      t('orders_courier_desc'),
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
                                  labelText: '${t('orders_courier_prefix')} ${idx + 1}',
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
}
