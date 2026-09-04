import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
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
                    Text('${order.total} TL', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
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
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: orders.length,
      itemBuilder: (ctx, idx) {
        final order = orders[idx];
        final isNew = order.status.toLowerCase().contains('yeni') || order.status.toLowerCase().contains('onay');
        
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isNew ? const BorderSide(color: Color(0xFF5D3EBC), width: 1.5) : BorderSide.none,
          ),
          color: Colors.white,
          elevation: isNew ? 4 : 1,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Header Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          '#${order.id.length > 4 ? order.id.substring(order.id.length - 4) : order.id}',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                        ),
                        const SizedBox(width: 8),
                        _buildStatusPill(order.status),
                      ],
                    ),
                    _buildPaymentPill(order.payment),
                  ],
                ),
                const SizedBox(height: 12),

                // Customer Info Row
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: Color(0xFF5D3EBC),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        order.platform.isNotEmpty ? order.platform[0] : 'M',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(order.customer, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text(order.platform, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                        ],
                      ),
                    ),
                    Text(
                      '${order.total} TL',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF5D3EBC)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Summary Bubble
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Text(
                    order.summary,
                    style: const TextStyle(fontSize: 13, color: Colors.black87),
                  ),
                ),
                const SizedBox(height: 12),

                // Meta Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 12, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(order.time, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                      ],
                    ),
                    Row(
                      children: [
                        Icon(Icons.phone_iphone, size: 12, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(order.contact, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Action Grid buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.visibility, size: 14),
                        label: const Text('Detay'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () => _showOrderDetailsDialog(context, order),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: _buildActionButton(context, order, isMobile: true),
                    ),
                    if (order.type != 'delivered' && order.type != 'cancelled') ...[
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.red.shade50,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.all(10),
                        ),
                        onPressed: () => _confirmRejectOrder(context, order),
                      ),
                    ],
                  ],
                ),
              ],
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
              '${order.customer} (${order.total} TL) siparişini hangi kurye teslim edecek?',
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
            }).toList(),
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
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 500,
          padding: const EdgeInsets.all(24.0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Sipariş Detayı', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 12),

                // Info Grid
                Row(
                  children: [
                    Expanded(
                      child: _buildDetailField(Icons.person, 'Müşteri', order.customer),
                    ),
                    Expanded(
                      child: _buildDetailField(Icons.phone, 'İletişim', order.contact),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildDetailField(Icons.credit_card, 'Ödeme Yöntemi', order.payment),
                    ),
                    Expanded(
                      child: _buildDetailField(Icons.access_time, 'Sipariş Zamanı', order.time),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Address field
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.blue.shade100),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on, color: Colors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'TESLİMAT ADRESİ',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blue),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              order.address.isNotEmpty ? order.address : 'Adres bilgisi bulunamadı',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (order.latitude != null && order.longitude != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      height: 160,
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
                                width: 50,
                                height: 50,
                                alignment: Alignment.topCenter,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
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
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Summary
                const Text(
                  'Sipariş İçeriği',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Text('1x', style: TextStyle(color: Color(0xFF5D3EBC), fontWeight: FontWeight.bold)),
                          const SizedBox(width: 8),
                          Text(order.summary, style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      Text('${order.total} TL', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Footer totals
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Genel Toplam', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(
                      '${order.total} TL',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF5D3EBC)),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D3EBC),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Kapat', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailField(IconData icon, String label, String value) {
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
                style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold),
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
