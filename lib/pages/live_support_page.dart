import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/app_provider.dart';
import '../translations/translations.dart';

class LiveSupportPage extends StatelessWidget {
  const LiveSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);
    final shop = appProvider.shopInfo;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.chat_bubble, color: Color(0xFF5D3EBC)),
                const SizedBox(width: 8),
                Text(
                  t('support_title'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              t('support_desc'),
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 24),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('DestekSohbetler')
                    .where('shop_id', isEqualTo: shop?.mugutId)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text(t('error')));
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
                          Icon(Icons.support_agent_outlined, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          Text(t('support_empty'), style: const TextStyle(color: Colors.grey)),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (ctx, idx) {
                      final data = docs[idx].data() as Map<String, dynamic>;
                      final customerName = data['user_name'] ?? t('support_customer');
                      final lastMsg = data['lastMessage'] ?? t('support_message_placeholder');
                      
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 0,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFEBE6F8),
                            child: Icon(Icons.person, color: Color(0xFF5D3EBC)),
                          ),
                          title: Text(customerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(lastMsg, maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                          onTap: () {
                            // Open chat detail dialog or window
                          },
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
