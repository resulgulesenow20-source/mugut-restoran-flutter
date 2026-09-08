import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';
import '../providers/data_provider.dart';
import '../providers/app_provider.dart';
import '../translations/translations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class OrdersTableWidget extends StatelessWidget {
  final List<OrderModel> orders;
  final Function(String orderId, String action, {String? courierName}) onAction;

  const OrdersTableWidget({
    super.key,
    required this.orders,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);

    if (orders.isEmpty) {
      return Container(
        height: 300,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.grid_on_outlined, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              t('no_orders'),
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
          ],
        ),
      );
    }

    final double width = MediaQuery.of(context).size.width;
    final bool isDesktop = width > 900;

    if (isDesktop) {
      return _buildDesktopTable(context);
    } else {
      return _buildMobileCards(context);
    }
  }

  Widget _buildDesktopTable(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 24,
        headingRowColor: WidgetStateProperty.all(const Color(0xFFF1F3F5)),
        columns: [
          DataColumn(label: Text('${t('table_customer')} & ${t('table_platform')}', style: const TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(label: Text(t('table_summary'), style: const TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(label: Text('${t('table_total')} & ${t('table_payment')}', style: const TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(label: Text(t('table_contact'), style: const TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(label: Text(t('table_status'), style: const TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(label: Text(t('table_action'), style: const TextStyle(fontWeight: FontWeight.bold))),
        ],
        rows: orders.map((order) {
          final isNew = order.status.toLowerCase().contains('yeni') || order.status.toLowerCase().contains('onay');
          
          return DataRow(
            color: WidgetStateProperty.resolveWith<Color?>((states) {
              if (isNew) return const Color(0xFFEBE6F8).withOpacity(0.4);
              return null;
            }),
            cells: [
              // Müşteri & Platform
              DataCell(
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: Color(0xFF5D3EBC),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        order.platform.isNotEmpty ? order.platform[0] : 'M',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(order.customer, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        Text(order.platform, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
              // Sipariş Özeti
              DataCell(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      order.summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 12, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(order.time, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
              // Tutar & Ödeme
              DataCell(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${order.total} TMT', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 2),
                    _buildPaymentPill(order.payment),
                  ],
                ),
              ),
              // İletişim
              DataCell(
                Row(
                  children: [
                    Icon(Icons.phone_iphone, size: 14, color: Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text(order.contact, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                  ],
                ),
              ),
              // Durum
              DataCell(_buildStatusPill(order.status)),
              // İşlemler
              DataCell(
                Row(
                  children: [
                    // Details button
                    IconButton(
                      icon: const Icon(Icons.visibility, color: Colors.blue),
                      tooltip: 'Detayı Gör',
                      onPressed: () => _showOrderDetailsDialog(context, order),
                    ),
                    // Map button if available
                    if (order.timestamp != null) // Or we check coordinates inside original order maps data
                      IconButton(
                        icon: const Icon(Icons.map, color: Colors.teal),
                        tooltip: 'Haritada Gör',
                        onPressed: () {
                          // Simple mock coords or try to extract lat/lng from order maps
                          // Actually React code does: if (order.latitude && order.longitude)
                          // In our OrderModel, let's look: order.timestamp? Wait, we can pass lat/lng through original map!
                        },
                      ),
                    
                    // Accept/Next Step Button
                    const SizedBox(width: 4),
                    _buildActionButton(context, order),

                    // Reject Button
                    if (order.type != 'delivered' && order.type != 'cancelled')
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        tooltip: 'İptal Et',
                        onPressed: () => _confirmRejectOrder(context, order),
                      ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMobileCards(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: orders.length,
      separatorBuilder: (_, index) => const SizedBox(height: 10),
      itemBuilder: (ctx, idx) {
        final order = orders[idx];
        final isNew = order.status.toLowerCase().contains('yeni') || order.status.toLowerCase().contains('onay');

        Color statusAccent = const Color(0xFF6B7280);
        final s = order.status.toLowerCase();
        if (s.contains('yeni') || s.contains('onay bekliyor')) {
          statusAccent = const Color(0xFF7C3AED);
        } else if (s.contains('hazır') || s.contains('preparing') || s.contains('hazırlanıyor')) {
          statusAccent = const Color(0xFF2563EB);
        } else if (s.contains('yolda') || s.contains('way')) {
          statusAccent = const Color(0xFFD97706);
        } else if (s.contains('teslim') || s.contains('delivered') || s.contains('tamam')) {
          statusAccent = const Color(0xFF16A34A);
        } else if (s.contains('iptal') || s.contains('cancel') || s.contains('red')) {
          statusAccent = const Color(0xFFDC2626);
        }

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          elevation: isNew ? 2 : 0.5,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _showOrderDetailsDialog(context, order),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isNew ? const Color(0xFF5D3EBC) : Colors.grey.shade200,
                  width: isNew ? 1.5 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Left status accent stripe
                      Container(
                        width: 5,
                        color: statusAccent,
                      ),
                      // Card Content
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Top Row: ID + Status Badge + Price
                              Row(
                                children: [
                                  Text(
                                    '#${order.id.length > 5 ? order.id.substring(order.id.length - 5) : order.id}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  _buildStatusPill(order.status),
                                  const Spacer(),
                                  Text(
                                    '${order.total} TMT',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      color: Color(0xFF2B0F6B),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),

                              // Middle Row: Customer name and order summary snippet
                              Row(
                                children: [
                                  Expanded(
                                    child: RichText(
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      text: TextSpan(
                                        style: const TextStyle(fontSize: 13, color: Colors.black87),
                                        children: [
                                          TextSpan(
                                            text: order.customer,
                                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                                          ),
                                          const TextSpan(text: ' • '),
                                          TextSpan(
                                            text: order.summary,
                                            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),

                              // Bottom Row: Time, Payment pill, Courier tag, and "Detay ›" indicator
                              Row(
                                children: [
                                  Icon(Icons.access_time_rounded, size: 12, color: Colors.grey.shade500),
                                  const SizedBox(width: 3),
                                  Text(
                                    order.time,
                                    style: TextStyle(color: Colors.grey.shade600, fontSize: 11.5, fontWeight: FontWeight.w500),
                                  ),
                                  const SizedBox(width: 8),
                                  _buildPaymentPill(order.payment),
                                  if (order.floor?.isNotEmpty == true || order.doorNo?.isNotEmpty == true) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEDE9FE),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'K:${order.floor ?? '-'} D:${order.doorNo ?? '-'}',
                                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6D28D9)),
                                      ),
                                    ),
                                  ],
                                  if (order.courierName != null && order.courierName!.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.purple.shade50,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.directions_bike_rounded, size: 11, color: Colors.purple.shade700),
                                          const SizedBox(width: 3),
                                          Text(
                                            order.courierName!,
                                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.purple.shade700),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      Text(
                                        'Detay',
                                        style: TextStyle(
                                          color: Color(0xFF5D3EBC),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(width: 2),
                                      Icon(
                                        Icons.arrow_forward_ios_rounded,
                                        size: 10,
                                        color: Color(0xFF5D3EBC),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusPill(String status) {
    final s = status.toLowerCase();
    String label = 'Tamamlandı';
    Color bg = Colors.green.shade50;
    Color fg = Colors.green.shade700;

    if (s.contains('yeni') || s.contains('onay bekliyor')) {
      label = 'Yeni';
      bg = Colors.deepPurple.shade50;
      fg = Colors.deepPurple.shade700;
    } else if (s.contains('hazır') || s.contains('preparing') || s.contains('hazırlanıyor')) {
      label = 'Hazırlanıyor';
      bg = Colors.blue.shade50;
      fg = Colors.blue.shade700;
    } else if (s.contains('yolda') || s.contains('way')) {
      label = 'Yolda';
      bg = Colors.purple.shade50;
      fg = Colors.purple.shade700;
    } else if (s.contains('iptal') || s.contains('cancel')) {
      label = 'Iptal Edildi';
      bg = Colors.red.shade50;
      fg = Colors.red.shade700;
    } else if (s.contains('teslim') || s.contains('delivered') || s.contains('tamam')) {
      label = 'Tamamlandi';
      bg = Colors.green.shade50;
      fg = Colors.green.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontWeight: FontWeight.bold, fontSize: 11),
      ),
    );
  }

  Widget _buildPaymentPill(String payment) {
    final p = payment.toLowerCase();
    String label = 'Nakit';
    IconData icon = Icons.payments;
    Color bg = Colors.grey.shade100;
    Color fg = Colors.grey.shade700;

    if (p.contains('online')) {
      label = 'Online';
      icon = Icons.smartphone;
      bg = Colors.teal.shade50;
      fg = Colors.teal.shade700;
    } else if (p.contains('kart')) {
      label = 'Kart';
      icon = Icons.credit_card;
      bg = Colors.indigo.shade50;
      fg = Colors.indigo.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, OrderModel order, {bool isMobile = false}) {
    if (order.type == 'delivered' || order.type == 'cancelled') {
      return const SizedBox.shrink();
    }

    String label = 'Onayla';
    IconData icon = Icons.check;
    Color color = const Color(0xFF5D3EBC);

    if (order.type == 'ready') {
      label = 'Yola Çıkar';
      icon = Icons.local_shipping;
      color = Colors.blue;
    } else if (order.type == 'on-way') {
      label = 'Teslim Et';
      icon = Icons.check_circle_outline;
      color = Colors.green;
    }

    final VoidCallback onPressed = () {
      if (order.type == 'ready') {
        // Ask for courier
        _showCourierSelectDialog(context, order);
      } else {
        onAction(order.firestoreId, 'accept');
      }
    };

    if (isMobile) {
      return ElevatedButton.icon(
        icon: Icon(icon, size: 16),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          elevation: 0,
        ),
        onPressed: onPressed,
      );
    }

    return ElevatedButton.icon(
      icon: Icon(icon, size: 14),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 0,
      ),
      onPressed: onPressed,
    );
  }

  void _confirmRejectOrder(BuildContext context, OrderModel order) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Siparişi İptal Et'),
        content: Text('Bu siparişi (${order.customer}) iptal etmek istediğinize emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onAction(order.firestoreId, 'reject');
            },
            child: const Text('İptal Et', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showCourierSelectDialog(BuildContext context, OrderModel order) {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.directions_bike, color: Color(0xFF5D3EBC)),
            SizedBox(width: 8),
            Text('Kurye Seçimi'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${order.customer} (${order.total} TMT) siparişini hangi kurye teslim edecek?',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            ...dataProvider.courierNames.map((name) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade100,
                    foregroundColor: Colors.black87,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    onAction(order.firestoreId, 'accept', courierName: name);
                  },
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: const Color(0xFFEBE6F8),
                        child: Text(
                          name.isNotEmpty ? name[0] : 'K',
                          style: const TextStyle(color: Color(0xFF5D3EBC), fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
        ],
      ),
    );
  }

  void _showOrderDetailsDialog(BuildContext context, OrderModel order) {
    final isMobile = MediaQuery.of(context).size.width < 650;
    if (isMobile) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => _OrderDetailsModal(
          order: order,
          onAction: onAction,
          onSelectCourier: (o) => _showCourierSelectDialog(context, o),
          onReject: (o) => _confirmRejectOrder(context, o),
          isMobile: true,
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540, maxHeight: 750),
            child: _OrderDetailsModal(
              order: order,
              onAction: onAction,
              onSelectCourier: (o) => _showCourierSelectDialog(context, o),
              onReject: (o) => _confirmRejectOrder(context, o),
              isMobile: false,
            ),
          ),
        ),
      );
    }
  }
}

class _OrderDetailsModal extends StatefulWidget {
  final OrderModel order;
  final Function(String orderId, String action, {String? courierName}) onAction;
  final Function(OrderModel order) onSelectCourier;
  final Function(OrderModel order) onReject;
  final bool isMobile;

  const _OrderDetailsModal({
    required this.order,
    required this.onAction,
    required this.onSelectCourier,
    required this.onReject,
    required this.isMobile,
  });

  @override
  State<_OrderDetailsModal> createState() => _OrderDetailsModalState();
}

class _OrderDetailsModalState extends State<_OrderDetailsModal> {
  String? _displayFloor;
  String? _displayDoorNo;
  String? _displayBuildingNo;
  bool _isLoadingAddress = false;
  Timer? _countdownTimer;
  String? _deliveryTime;
  int? _customDurationMinutes;

  @override
  void initState() {
    super.initState();
    _displayFloor = widget.order.floor;
    _displayDoorNo = widget.order.doorNo;
    _displayBuildingNo = widget.order.buildingNo;
    _deliveryTime = widget.order.deliveryTime;

    // Her saniye geri sayımı güncelle
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });

    if ((_displayFloor == null || _displayFloor!.isEmpty) &&
        (_displayDoorNo == null || _displayDoorNo!.isEmpty)) {
      _fetchAddressDetails();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchAddressDetails() async {
    final uid = widget.order.customerUid;
    if (uid == null || uid.isEmpty) return;

    if (mounted) setState(() => _isLoadingAddress = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('addresses')
          .get();

      if (snap.docs.isEmpty) {
        if (mounted) setState(() => _isLoadingAddress = false);
        return;
      }

      QueryDocumentSnapshot<Map<String, dynamic>>? matchedDoc;
      for (final doc in snap.docs) {
        final data = doc.data();
        final full = (data['fullAddress'] ?? '').toString();
        if (full.isNotEmpty && widget.order.address.contains(full)) {
          matchedDoc = doc;
          break;
        }
      }
      matchedDoc ??= snap.docs.firstWhere(
        (d) => d.data()['isDefault'] == true,
        orElse: () => snap.docs.first,
      );

      final data = matchedDoc.data();
      final floor = data['floor']?.toString() ?? '';
      final doorNo = data['doorNo']?.toString() ?? '';
      final buildingNo = data['buildingNo']?.toString() ?? '';
      final street = data['street']?.toString() ?? '';

      if (mounted) {
        setState(() {
          _displayFloor = floor;
          _displayDoorNo = doorNo;
          _displayBuildingNo = buildingNo;
          _isLoadingAddress = false;
        });

        // Cache into Emirler document in Firestore
        try {
          await FirebaseFirestore.instance.collection('Emirler').doc(widget.order.firestoreId).update({
            if (floor.isNotEmpty) 'floor': floor,
            if (doorNo.isNotEmpty) 'doorNo': doorNo,
            if (buildingNo.isNotEmpty) 'buildingNo': buildingNo,
            if (street.isNotEmpty) 'street': street,
          });
        } catch (_) {}
      }
    } catch (e) {
      debugPrint("Error fetching customer address details: $e");
      if (mounted) setState(() => _isLoadingAddress = false);
    }
  }

  Future<void> _makeCall(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (clean.isEmpty) return;
    final uri = Uri.parse('tel:$clean');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (_) {}
  }

  Widget _buildAddressBadge(IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          RichText(
            text: TextSpan(
              style: TextStyle(fontSize: 12.5, color: color),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text: value,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem({
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 19),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: rowContent,
      );
    }
    return rowContent;
  }

  int _getDeliveryDurationMinutes() {
    if (_customDurationMinutes != null) {
      return _customDurationMinutes!;
    }
    String raw = _deliveryTime ?? '';
    if (raw.isEmpty) {
      try {
        final shop = Provider.of<AppProvider>(context, listen: false).shopInfo;
        raw = shop?.deliveryTime ?? '';
      } catch (_) {}
    }
    if (raw.isNotEmpty) {
      final matches = RegExp(r'\d+')
          .allMatches(raw)
          .map((m) => int.tryParse(m.group(0)!) ?? 0)
          .where((n) => n > 0)
          .toList();
      if (matches.isNotEmpty) {
        return matches.last;
      }
    }
    return 35; // Varsayılan 35 dakika
  }

  DateTime? _getOrderStartTime() {
    if (widget.order.timestamp != null) {
      return widget.order.timestamp!.toDate();
    }
    if (widget.order.time.isNotEmpty) {
      try {
        final parts = widget.order.time.split(':');
        if (parts.length >= 2) {
          final h = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          if (h != null && m != null) {
            final now = DateTime.now();
            DateTime dt = DateTime(now.year, now.month, now.day, h, m);
            if (dt.isAfter(now)) {
              dt = dt.subtract(const Duration(days: 1));
            }
            return dt;
          }
        }
      } catch (_) {}
    }
    return null;
  }

  Widget _buildDeliveryCountdownBadge() {
    final order = widget.order;
    final statusLower = order.status.toLowerCase();

    // Teslim edilmiş veya iptal edilmiş siparişler
    if (order.type == 'delivered' ||
        statusLower.contains('teslim') ||
        statusLower.contains('tamam')) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF86EFAC), width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.check_circle_rounded, size: 13, color: Color(0xFF15803D)),
            SizedBox(width: 4),
            Text(
              'Teslim Edildi',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF15803D),
              ),
            ),
          ],
        ),
      );
    }

    if (order.type == 'cancelled' || statusLower.contains('iptal')) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFFCA5A5), width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.cancel_rounded, size: 13, color: Color(0xFFB91C1C)),
            SizedBox(width: 4),
            Text(
              'İptal Edildi',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFFB91C1C),
              ),
            ),
          ],
        ),
      );
    }

    final durationMinutes = _getDeliveryDurationMinutes();
    final startTime = _getOrderStartTime() ??
        DateTime.now().subtract(const Duration(minutes: 5));
    final deadline = startTime.add(Duration(minutes: durationMinutes));
    final remaining = deadline.difference(DateTime.now());
    final remainingSeconds = remaining.inSeconds;
    final totalSeconds = durationMinutes * 60;
    final ratio = totalSeconds > 0
        ? (remainingSeconds / totalSeconds).clamp(0.0, 1.0)
        : 0.0;

    Color bgColor;
    Color borderColor;
    Color textColor;
    IconData icon;
    String timeFormatted;
    String statusLabel;

    if (remainingSeconds > 0) {
      final m = remainingSeconds ~/ 60;
      final s = remainingSeconds % 60;
      timeFormatted =
          '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';

      if (ratio > 0.50) {
        // Yeşil (Bolca vakit var, %50'den fazla)
        bgColor = const Color(0xFFDCFCE7);
        borderColor = const Color(0xFF4ADE80);
        textColor = const Color(0xFF15803D);
        icon = Icons.timer_outlined;
        statusLabel = 'Teslimat';
      } else if (ratio > 0.25) {
        // Sarı / Kehribar (Süre azalıyor, %25-%50 arası)
        bgColor = const Color(0xFFFEF3C7);
        borderColor = const Color(0xFFFBBF24);
        textColor = const Color(0xFFB45309);
        icon = Icons.hourglass_top_rounded;
        statusLabel = 'Azalıyor';
      } else {
        // Turuncu / Kırmızı (Son dakikalar, %25'in altı)
        bgColor = const Color(0xFFFFEDD5);
        borderColor = const Color(0xFFFB923C);
        textColor = const Color(0xFFC2410C);
        icon = Icons.alarm_rounded;
        statusLabel = 'Kritik';
      }
    } else {
      // Koyu Kırmızı (Süre doldu / Gecikme)
      final overSeconds = remainingSeconds.abs();
      final m = overSeconds ~/ 60;
      final s = overSeconds % 60;
      timeFormatted =
          '+${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
      bgColor = const Color(0xFFFEE2E2);
      borderColor = const Color(0xFFDC2626);
      textColor = const Color(0xFFB91C1C);
      icon = Icons.warning_amber_rounded;
      statusLabel = 'Gecikme';
    }

    return InkWell(
      onTap: () => _showDurationEditDialog(durationMinutes),
      borderRadius: BorderRadius.circular(8),
      child: Tooltip(
        message: 'Teslimat Süresi: $durationMinutes dk (Değiştirmek için tıkla)',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: borderColor.withValues(alpha: 0.18),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: textColor),
              const SizedBox(width: 4),
              Text(
                timeFormatted,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 12.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 3),
              Text(
                statusLabel,
                style: TextStyle(
                  color: textColor.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w700,
                  fontSize: 9.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDurationEditDialog(int currentDuration) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: const [
              Icon(Icons.access_time_filled_rounded, color: Color(0xFF2B0F6B)),
              SizedBox(width: 8),
              Text('Teslimat Süresi',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Mevcut teslimat süresi: $currentDuration dakika',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
              const SizedBox(height: 14),
              const Text('Yeni süre seçin veya süre ekleyin:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [20, 30, 45, 60].map((min) {
                  return ActionChip(
                    label: Text('$min dk'),
                    backgroundColor: currentDuration == min
                        ? const Color(0xFF2B0F6B)
                        : Colors.grey.shade100,
                    labelStyle: TextStyle(
                      color: currentDuration == min
                          ? Colors.white
                          : Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                    onPressed: () => _updateDuration(min, ctx),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _updateDuration(currentDuration + 10, ctx),
                      icon: const Icon(Icons.add, size: 14),
                      label:
                          const Text('+10 dk', style: TextStyle(fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2B0F6B),
                        side: const BorderSide(color: Color(0xFF2B0F6B)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _updateDuration(currentDuration + 15, ctx),
                      icon: const Icon(Icons.add, size: 14),
                      label:
                          const Text('+15 dk', style: TextStyle(fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2B0F6B),
                        side: const BorderSide(color: Color(0xFF2B0F6B)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Kapat'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _updateDuration(
      int newMinutes, BuildContext dialogContext) async {
    Navigator.pop(dialogContext);
    setState(() {
      _customDurationMinutes = newMinutes;
      _deliveryTime = '$newMinutes dk';
    });
    try {
      await FirebaseFirestore.instance
          .collection('Emirler')
          .doc(widget.order.firestoreId)
          .update({'deliveryTime': '$newMinutes dk'});
    } catch (e) {
      debugPrint('Error updating delivery time: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final isMobile = widget.isMobile;
    final containerRadius = isMobile
        ? const BorderRadius.vertical(top: Radius.circular(20))
        : BorderRadius.circular(16);

    return Container(
      height: isMobile ? MediaQuery.of(context).size.height * 0.88 : null,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: containerRadius,
      ),
      child: Column(
        mainAxisSize: isMobile ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (isMobile) ...[
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],

          // Top Header Row
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Text(
                        'Sipariş Detayı',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1EDFC),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '#${order.id.length > 5 ? order.id.substring(order.id.length - 5) : order.id}',
                          style: const TextStyle(
                            color: Color(0xFF5D3EBC),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(order.status),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.grey),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Scrollable Body Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Customer & Phone Row
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: const Color(0xFF2B0F6B),
                          child: Text(
                            order.customer.isNotEmpty ? order.customer[0].toUpperCase() : 'M',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.customer,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: Color(0xFF0F172A)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                order.contact.isNotEmpty ? order.contact : 'Telefon girilmemiş',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildDeliveryCountdownBadge(),
                            if (order.contact.isNotEmpty && order.contact != '-') ...[
                              const SizedBox(height: 6),
                              ElevatedButton.icon(
                                onPressed: () => _makeCall(order.contact),
                                icon: const Icon(Icons.phone_rounded, size: 14),
                                label: const Text('Ara', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF16A34A),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  elevation: 0,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. Delivery Address & Map Box
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.location_on_rounded, color: Color(0xFFDC2626), size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'TESLİMAT ADRESİ',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    order.address.isNotEmpty ? order.address : 'Adres bilgisi belirtilmemiş',
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF1E293B)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        // Kat, Daire, Bina Badges
                        if ((_displayFloor?.isNotEmpty == true) ||
                            (_displayDoorNo?.isNotEmpty == true) ||
                            (_displayBuildingNo?.isNotEmpty == true)) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (_displayBuildingNo?.isNotEmpty == true)
                                _buildAddressBadge(
                                  Icons.business_rounded,
                                  'Bina',
                                  _displayBuildingNo!,
                                  const Color(0xFF2563EB),
                                ),
                              if (_displayFloor?.isNotEmpty == true)
                                _buildAddressBadge(
                                  Icons.layers_rounded,
                                  'Kat',
                                  _displayFloor!,
                                  const Color(0xFF7C3AED),
                                ),
                              if (_displayDoorNo?.isNotEmpty == true)
                                _buildAddressBadge(
                                  Icons.meeting_room_rounded,
                                  'Daire',
                                  _displayDoorNo!,
                                  const Color(0xFF0D9488),
                                ),
                            ],
                          ),
                        ] else if (_isLoadingAddress) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey.shade400),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Kat ve daire bilgisi kontrol ediliyor...',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                              ),
                            ],
                          ),
                        ],

                        if (order.latitude != null && order.longitude != null) ...[
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              height: 140,
                              width: double.infinity,
                              child: FlutterMap(
                                options: MapOptions(
                                  initialCenter: LatLng(order.latitude!, order.longitude!),
                                  initialZoom: 15.5,
                                  interactionOptions: const InteractionOptions(
                                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                                  ),
                                ),
                                children: [
                                  TileLayer(
                                    urlTemplate: 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
                                    subdomains: const ['a', 'b', 'c', 'd'],
                                    userAgentPackageName: 'com.mugutgelsin.mugut_restoran_flutter',
                                    maxZoom: 20,
                                  ),
                                  MarkerLayer(
                                    markers: [
                                      Marker(
                                        point: LatLng(order.latitude!, order.longitude!),
                                        width: 44,
                                        height: 44,
                                        alignment: Alignment.topCenter,
                                        child: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEF4444),
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.red.withValues(alpha: 0.4),
                                                blurRadius: 8,
                                                offset: const Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: const Icon(Icons.person_pin_circle_rounded, color: Colors.white, size: 20),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3. Metadata Section (Açık ve Aşağıya Doğru Sıralı)
                  Builder(
                    builder: (context) {
                      final metaDeliveryMinutes = _getDeliveryDurationMinutes();
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          children: [
                            _buildDetailItem(
                              icon: Icons.access_time_rounded,
                              label: 'SİPARİŞ ZAMANI',
                              value: order.time.isNotEmpty ? order.time : '-',
                              iconColor: const Color(0xFF6366F1),
                            ),
                            Divider(height: 1, color: Colors.grey.shade200),
                            _buildDetailItem(
                              icon: Icons.schedule_rounded,
                              label: 'TESLİMAT SÜRESİ',
                              value: '$metaDeliveryMinutes Dakika',
                              iconColor: const Color(0xFF0D9488),
                              onTap: () => _showDurationEditDialog(metaDeliveryMinutes),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0D9488).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.edit_rounded, size: 12, color: Color(0xFF0D9488)),
                                    SizedBox(width: 3),
                                    Text(
                                      'Değiştir',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0D9488),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Divider(height: 1, color: Colors.grey.shade200),
                            _buildDetailItem(
                              icon: Icons.payments_rounded,
                              label: 'ÖDEME TÜRÜ',
                              value: order.payment,
                              iconColor: const Color(0xFF16A34A),
                            ),
                            Divider(height: 1, color: Colors.grey.shade200),
                            _buildDetailItem(
                              icon: Icons.storefront_rounded,
                              label: 'PLATFORM',
                              value: order.platform,
                              iconColor: const Color(0xFF2B0F6B),
                            ),
                            Divider(height: 1, color: Colors.grey.shade200),
                            _buildDetailItem(
                              icon: Icons.directions_bike_rounded,
                              label: 'KURYE',
                              value: order.courierName?.isNotEmpty == true
                                  ? order.courierName!
                                  : 'Henüz atanmadı',
                              iconColor: const Color(0xFFE11D48),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  // 4. Itemized Order Content (Sipariş İçeriği - Apaçık Detaylar)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Sipariş İçeriği',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F0FB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE6DCF8)),
                        ),
                        child: Text(
                          '${order.itemsList.length} Çeşit Ürün',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 11.5,
                            color: Color(0xFF5D3EBC),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Genel Müşteri Sipariş Notu (Varsa en başta belirgin şekilde göster)
                  if (order.note != null && order.note!.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFCD34D), width: 1.3),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.sticky_note_2_rounded,
                              size: 18,
                              color: Color(0xFFD97706),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'MÜŞTERİ SİPARİŞ NOTU',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFB45309),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  order.note!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF78350F),
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: order.itemsList.length,
                      separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey.shade100),
                      itemBuilder: (ctx, i) {
                        final item = order.itemsList[i];
                        final hasImage = item.imageUrl != null && item.imageUrl!.trim().isNotEmpty;
                        final hasNote = item.note != null && item.note!.trim().isNotEmpty;
                        final hasDesc = item.description != null && item.description!.trim().isNotEmpty;
                        final hasOptions = item.options != null && item.options!.isNotEmpty;
                        final totalItemPrice = item.price * item.count;

                        return Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Ürün Görseli (Varsa göster)
                                  if (hasImage) ...[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.network(
                                        item.imageUrl!,
                                        width: 54,
                                        height: 54,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => Container(
                                          width: 54,
                                          height: 54,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF1EDFC),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: const Icon(
                                            Icons.fastfood_rounded,
                                            color: Color(0xFF2B0F6B),
                                            size: 24,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                  ],

                                  // Adet Rozeti (Görsel yoksa burada öne çıkar)
                                  if (!hasImage) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF1EDFC),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: const Color(0xFFD8CCF6)),
                                      ),
                                      child: Text(
                                        '${item.count}x',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13,
                                          color: Color(0xFF2B0F6B),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                  ],

                                  // İsim ve Fiyat Bilgileri
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            if (hasImage) ...[
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                                margin: const EdgeInsets.only(right: 6),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFF1EDFC),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  '${item.count}x',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 11.5,
                                                    color: Color(0xFF2B0F6B),
                                                  ),
                                                ),
                                              ),
                                            ],
                                            Expanded(
                                              child: Text(
                                                item.name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14.5,
                                                  color: Color(0xFF0F172A),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (item.price > 0) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            'Birim: ${item.price.toStringAsFixed(2)} TMT ${item.count > 1 ? "• Toplam ${item.count} Adet" : ""}',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                        if (hasDesc) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            item.description!,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade700,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),

                                  // Toplam Ürün Fiyatı
                                  if (totalItemPrice > 0) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      '${totalItemPrice.toStringAsFixed(2)} TMT',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14.5,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                  ],
                                ],
                              ),

                              // Seçenekler / Ekstra İstekler (Varsa)
                              if (hasOptions) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: item.options!.map((opt) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: Colors.grey.shade300),
                                      ),
                                      child: Text(
                                        opt.toString(),
                                        style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],

                              // Gelen Açıklama / Müşterinin Özel Notu (Açık Açık ve Dikkat Çekici)
                              if (hasNote) ...[
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.comment_rounded,
                                        size: 15,
                                        color: Color(0xFFD97706),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: RichText(
                                          text: TextSpan(
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: Color(0xFF92400E),
                                            ),
                                            children: [
                                              const TextSpan(
                                                text: 'Gelen Not / Açıklama: ',
                                                style: TextStyle(fontWeight: FontWeight.w700),
                                              ),
                                              TextSpan(
                                                text: item.note!,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFF78350F),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 5. Total Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF8FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE6DCF8)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Genel Toplam',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF64748B)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              order.payment,
                              style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                        Text(
                          '${order.total} TMT',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                            color: Color(0xFF2B0F6B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Sticky Bottom Action Bar
          Container(
            padding: EdgeInsets.fromLTRB(20, 12, 20, isMobile ? 24 : 16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: _buildActionButtons(context),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final s = status.toLowerCase();
    String label = 'Tamamlandı';
    Color bg = Colors.green.shade50;
    Color fg = Colors.green.shade700;

    if (s.contains('yeni') || s.contains('onay')) {
      label = s.contains('onay') ? 'Onay Bekliyor' : 'Yeni';
      bg = Colors.deepPurple.shade50;
      fg = Colors.deepPurple.shade700;
    } else if (s.contains('hazır') || s.contains('preparing') || s.contains('hazırlanıyor')) {
      label = 'Hazırlanıyor';
      bg = Colors.blue.shade50;
      fg = Colors.blue.shade700;
    } else if (s.contains('yolda') || s.contains('way')) {
      label = 'Yolda';
      bg = Colors.orange.shade50;
      fg = Colors.orange.shade800;
    } else if (s.contains('iptal') || s.contains('cancel') || s.contains('red')) {
      label = 'İptal Edildi';
      bg = Colors.red.shade50;
      fg = Colors.red.shade700;
    } else if (s.contains('teslim') || s.contains('delivered') || s.contains('tamam')) {
      label = 'Teslim Edildi';
      bg = Colors.green.shade50;
      fg = Colors.green.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontWeight: FontWeight.bold, fontSize: 11),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    final order = widget.order;
    if (order.type == 'delivered') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.green.shade200),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.check_circle_rounded, color: Colors.green, size: 18),
            SizedBox(width: 8),
            Text(
              'Bu sipariş başarıyla teslim edildi',
              style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (order.type == 'cancelled') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.cancel_rounded, color: Colors.red, size: 18),
            SizedBox(width: 8),
            Text(
              'Bu sipariş iptal edildi',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (order.type == 'new') {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.check_circle_rounded, size: 18),
              label: const Text('Siparişi Onayla', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2B0F6B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              onPressed: () {
                Navigator.pop(context);
                widget.onAction(order.firestoreId, 'accept');
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.close_rounded, size: 18, color: Colors.red),
              label: const Text('Reddet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.red)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.red.shade300),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.pop(context);
                widget.onReject(order);
              },
            ),
          ),
        ],
      );
    }

    if (order.type == 'ready') {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.directions_bike_rounded, size: 18),
              label: const Text('Kuryeye Ver / Yola Çıkar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              onPressed: () {
                Navigator.pop(context);
                widget.onSelectCourier(order);
              },
            ),
          ),
        ],
      );
    }

    if (order.type == 'on-way') {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: const Text('Teslim Edildi Olarak İşaretle', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              onPressed: () {
                Navigator.pop(context);
                widget.onAction(order.firestoreId, 'accept');
              },
            ),
          ),
        ],
      );
    }

    return ElevatedButton(
      onPressed: () => Navigator.pop(context),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF2B0F6B),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: const Text('Kapat', style: TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}
