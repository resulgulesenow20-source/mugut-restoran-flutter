import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../translations/translations.dart';
import '../models/models.dart';

class CourierPage extends StatelessWidget {
  const CourierPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final dataProvider = Provider.of<DataProvider>(context);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);
    
    // Siparişleri filtrele (sadece bugünün ve teslim edilmiş olanlar)
    final deliveredOrders = dataProvider.orders.where((o) => o.type == 'delivered').toList();
    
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
      courierStats[name] = {'packages': 0, 'totalAmount': 0.0, 'orders': <OrderModel>[]};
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
      String? cName = o.courierName;
      if (cName != null && cName.isNotEmpty) {
        if (!courierStats.containsKey(cName)) {
           courierStats[cName] = {'packages': 0, 'totalAmount': 0.0, 'orders': <OrderModel>[]};
        }
        courierStats[cName]!['packages'] = (courierStats[cName]!['packages'] as int) + 1;
        courierStats[cName]!['totalAmount'] = (courierStats[cName]!['totalAmount'] as double) + amount;
        (courierStats[cName]!['orders'] as List<OrderModel>).add(o);
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header (Gizli/Mobil'de de görünecek ama resimde croplanmış olabilir)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEBE6F8),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.local_shipping_outlined, color: Color(0xFF5D3EBC), size: 32),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Kurye Operasyonları',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Gerçek zamanlı performans takibi ve verimlilik raporları',
                              style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.print, color: Colors.black87),
                  label: const Text('Rapor Yazdır', style: TextStyle(color: Colors.black87)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    elevation: 0,
                    side: BorderSide(color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                )
              ],
            ),
            const SizedBox(height: 32),
            
            // Bugünün Sargytları Title
            Row(
              children: [
                const Icon(Icons.bolt, color: Color(0xFF5D3EBC)),
                const SizedBox(width: 8),
                const Text(
                  'Bugünün Sargytları',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Bugünün Sargytları Kartları (Mobil'de de 2 kolon olacak)
            LayoutBuilder(
              builder: (ctx, constraints) {
                final isWide = constraints.maxWidth > 800;
                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: isWide ? 4 : 2, // Mobil dahil 2 kolon yapıldı
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: isWide ? 2.5 : 2.0, // Daha iyi görünmesi için oran değiştirildi
                  children: [
                    _buildSummaryCard(context, 'Tüm Paketler', 'TOPLAM\nPAKET', totalPackages.toString(), Icons.inventory_2_outlined, const Color(0xFF5D3EBC), const Color(0xFFFFF3E0), deliveredOrders),
                    _buildSummaryCard(context, 'Nakit Siparişler', 'TOPLAM\nNAKİT', '₺${totalCash.toStringAsFixed(2)}', Icons.payments_outlined, Colors.green, Colors.green.shade50, cashOrders),
                    _buildSummaryCard(context, 'POS Siparişler', 'TOPLAM POS', '₺${totalPos.toStringAsFixed(2)}', Icons.credit_card_outlined, Colors.blue, Colors.blue.shade50, posOrders),
                    _buildSummaryCard(context, 'Online Siparişler', 'ONLİNE\nÖDEME', '₺${totalOnline.toStringAsFixed(2)}', Icons.language_outlined, Colors.purple, Colors.purple.shade50, onlineOrders),
                  ],
                );
              }
            ),
            const SizedBox(height: 32),
            
            // Kurye Performansı Title
            Row(
              children: [
                const Icon(Icons.person, color: Colors.black87),
                const SizedBox(width: 8),
                const Text(
                  'Kurye Performansı',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
                double total = e.value['totalAmount'];
                List<OrderModel> cOrders = e.value['orders'] as List<OrderModel>;
                // Şimdilik varsayılan verim hesaplaması, paket varsa %100, yoksa %0
                String verim = pkgs > 0 ? '%100' : '%0';
                
                return InkWell(
                  onTap: () => _showOrderListDialog(context, '$name - Siparişleri', cOrders),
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
                              Text('$pkgs Paket | ₺${total.toStringAsFixed(2)}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: pkgs > 0 ? Colors.green.shade50 : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$verim Verim',
                            style: TextStyle(color: pkgs > 0 ? Colors.green : Colors.grey, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        )
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            
            const SizedBox(height: 32),
            
            // Bugün Teslim Edilenler Title
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.check_circle_outline, color: Colors.green),
                    const SizedBox(width: 8),
                    const Text(
                      'Bugün Teslim Edilenler',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
                    '${deliveredOrders.length} Teslimat',
                    style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                )
              ],
            ),
            const SizedBox(height: 16),
            
            // Teslimatlar Listesi
            if (deliveredOrders.isEmpty)
              Text(
                'Henüz teslimat bulunmuyor.',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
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
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.green.shade50,
                        child: const Icon(Icons.check, color: Colors.green),
                      ),
                      title: Text('${order.customer} - ${order.total} TMT', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('Kurye: ${order.courierName ?? "Bilinmiyor"} | Ödeme: ${order.payment}'),
                      trailing: Text(order.time, style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold)),
                    ),
                  );
                },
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
                    ? const Center(child: Text("Bu kategoriye ait paket bulunamadı."))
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
                            child: ListTile(
                              title: Text('${o.customer} - ${o.total} TMT', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              subtitle: Text('Ödeme: ${o.payment}\nKurye: ${o.courierName ?? "Belirtilmemiş"}', style: const TextStyle(fontSize: 12)),
                              trailing: Text(o.time, style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold)),
                              isThreeLine: true,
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
}
