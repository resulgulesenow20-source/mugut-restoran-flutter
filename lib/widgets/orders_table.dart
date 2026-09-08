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

  static Widget buildDetailField(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.grey.shade400, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OrderDetailsModalState extends State<_OrderDetailsModal> {
  String? _displayFloor;
  String? _displayDoorNo;
  String? _displayBuildingNo;
  bool _isLoadingAddress = false;

  @override
  void initState() {
    super.initState();
    _displayFloor = widget.order.floor;
    _displayDoorNo = widget.order.doorNo;
    _displayBuildingNo = widget.order.buildingNo;

    if ((_displayFloor == null || _displayFloor!.isEmpty) &&
        (_displayDoorNo == null || _displayDoorNo!.isEmpty)) {
      _fetchAddressDetails();
    }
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
                        if (order.contact.isNotEmpty && order.contact != '-') ...[
                          ElevatedButton.icon(
                            onPressed: () => _makeCall(order.contact),
                            icon: const Icon(Icons.phone_rounded, size: 14),
                            label: const Text('Ara', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF16A34A),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              elevation: 0,
                            ),
                          ),
                        ],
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

                  // 3. Metadata Grid
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: _OrderDetailsModal.buildDetailField(Icons.access_time_rounded, 'SİPARİŞ ZAMANI', order.time)),
                            Expanded(child: _OrderDetailsModal.buildDetailField(Icons.credit_card_rounded, 'ÖDEME TÜRÜ', order.payment)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(child: _OrderDetailsModal.buildDetailField(Icons.storefront_rounded, 'PLATFORM', order.platform)),
                            Expanded(
                              child: _OrderDetailsModal.buildDetailField(
                                Icons.directions_bike_rounded,
                                'KURYE',
                                order.courierName?.isNotEmpty == true ? order.courierName! : 'Henüz atanmadı',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Itemized Order Content (Sipariş İçeriği - Detaylar Sıralı)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Sipariş İçeriği',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F172A)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F0FB),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${order.itemsList.length} Çeşit Ürün',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF5D3EBC)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: order.itemsList.length,
                      separatorBuilder: (_, index) => Divider(height: 1, color: Colors.grey.shade100),
                      itemBuilder: (ctx, i) {
                        final item = order.itemsList[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1EDFC),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${item.count}x',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: Color(0xFF2B0F6B),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: Color(0xFF1E293B)),
                                    ),
                                    if (item.note != null && item.note!.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        'Not: ${item.note}',
                                        style: TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic, color: Colors.amber.shade900),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (item.price > 0)
                                Text(
                                  '${(item.price * item.count).toStringAsFixed(2)} TMT',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B)),
                                ),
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
