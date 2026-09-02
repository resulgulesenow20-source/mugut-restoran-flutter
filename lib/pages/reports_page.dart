import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../translations/translations.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  double _commissionRate = 10.0; // Varsayılan komisyon %10
  bool _isLoadingRate = true;

  @override
  void initState() {
    super.initState();
    _fetchCommissionRate();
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
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingRate = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final dataProvider = Provider.of<DataProvider>(context);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);
    final orders = dataProvider.orders;

    final completedOrders = orders.where((o) => o.type == 'delivered').toList();
    final cancelledOrders = orders.where((o) => o.type == 'cancelled').toList();

    double totalEarnings = 0.0;
    for (var o in completedOrders) {
      totalEarnings += double.tryParse(o.total) ?? 0.0;
    }

    final double avgOrderValue = completedOrders.isNotEmpty
        ? totalEarnings / completedOrders.length
        : 0.0;
        
    final double commissionAmount = totalEarnings * (_commissionRate / 100);
    final double netEarnings = totalEarnings - commissionAmount;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            const SizedBox(height: 24),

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
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
            ],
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
