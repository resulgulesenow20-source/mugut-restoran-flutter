import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/app_provider.dart';

class ReviewsPage extends StatelessWidget {
  const ReviewsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final shop = appProvider.shopInfo;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: const [
                Icon(Icons.star_rate, color: Color(0xFF5D3EBC)),
                SizedBox(width: 8),
                Text(
                  'Yorumlar ve Değerlendirmeler',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Müşterilerinizin restoranınız ve yemekleriniz hakkındaki görüşleri.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 24),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('Yorumlar')
                    .where('shop_id', isEqualTo: shop?.mugutId)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(child: Text('Yorumlar yüklenirken bir hata oluştu.'));
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.rate_review_outlined, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          const Text('Henüz değerlendirme yapılmamış.', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (ctx, idx) {
                      final data = docs[idx].data() as Map<String, dynamic>;
                      final customerName = data['user_name'] ?? data['customer'] ?? 'İsimsiz Kullanıcı';
                      final comment = data['comment'] ?? data['text'] ?? 'Yorumsuz.';
                      final double rating = double.tryParse(data['rating']?.toString() ?? '5.0') ?? 5.0;
                      
                      String dateStr = '-';
                      if (data['createdAt'] != null) {
                        try {
                          final t = data['createdAt'] as Timestamp;
                          final date = t.toDate();
                          dateStr = '${date.day}.${date.month}.${date.year}';
                        } catch (_) {}
                      }

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 0,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(customerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  Text(dateStr, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: List.generate(5, (starIdx) {
                                  return Icon(
                                    starIdx < rating.round() ? Icons.star : Icons.star_border,
                                    color: Colors.amber,
                                    size: 16,
                                  );
                                }),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                comment,
                                style: const TextStyle(fontSize: 13, color: Colors.black87),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
