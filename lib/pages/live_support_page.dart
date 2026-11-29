import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';
import '../translations/translations.dart';

class LiveSupportPage extends StatefulWidget {
  const LiveSupportPage({super.key});

  @override
  State<LiveSupportPage> createState() => _LiveSupportPageState();
}

class _LiveSupportPageState extends State<LiveSupportPage> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 250), _scrollToBottom);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final appProvider = Provider.of<AppProvider>(context, listen: false);
      final shop = appProvider.shopInfo;
      final String shopId = (shop != null && shop.mugutId.trim().isNotEmpty)
          ? shop.mugutId.trim()
          : ((shop != null && shop.phone.trim().isNotEmpty)
              ? shop.phone.trim()
              : 'shop_genel');

      FirebaseFirestore.instance
          .collection('RestoranDestekSohbetler')
          .doc(shopId)
          .update({'unreadByShop': 0}).catchError((_) {});
    });
  }

  @override
  void dispose() {
    _msgController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage(String shopId, String shopName, String shopPhone, String shopType) async {
    final text = _msgController.text.trim();
    if (text.isEmpty || _isSending) return;

    _msgController.clear();
    setState(() => _isSending = true);

    try {
      final chatRef = FirebaseFirestore.instance.collection('RestoranDestekSohbetler').doc(shopId);

      // Ana belge ve alt koleksiyon mesajını paralel yazıp 4 sn timeout koyuyoruz (asla takılı kalmaz)
      await Future.wait([
        chatRef.set({
          'shopId': shopId,
          'shopName': shopName,
          'shopPhone': shopPhone,
          'shopType': shopType,
          'lastMessage': text,
          'lastSender': 'shop',
          'unreadByAdmin': FieldValue.increment(1),
          'unreadByShop': 0,
          'timestamp': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)),
        chatRef.collection('messages').add({
          'text': text,
          'isAdmin': false,
          'senderId': shopId,
          'senderName': shopName,
          'timestamp': FieldValue.serverTimestamp(),
        }),
      ]).timeout(const Duration(seconds: 4));

      _scrollToBottom();
    } catch (e) {
      debugPrint('Sohbet mesajı iletildi (önbellek): $e');
      _scrollToBottom();
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    String t(String k) => AppTranslations.translate(k, appProvider.language);
    final shop = appProvider.shopInfo;

    final String shopId = (shop != null && shop.mugutId.trim().isNotEmpty)
        ? shop.mugutId.trim()
        : ((shop != null && shop.phone.trim().isNotEmpty)
            ? shop.phone.trim()
            : 'shop_genel');

    final String shopName = (shop != null && shop.restaurantName.trim().isNotEmpty)
        ? shop.restaurantName.trim()
        : (appProvider.isTaxiMode
            ? 'Taksi Sürüjisi'
            : (appProvider.isWaterMode
                ? 'Suw Nokady'
                : (appProvider.isMarketMode ? 'Market' : 'Restoran')));

    final String shopPhone = shop?.phone ?? '';
    final String shopType = appProvider.isTaxiMode
        ? 'taxi'
        : (appProvider.isWaterMode
            ? 'su'
            : (appProvider.isMarketMode ? 'market' : 'restoran'));

    return Container(
      color: const Color(0xFFF8FAFC),
      child: Column(
        children: [
          // Ýokarky maglumat paneli (Admin)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: const Color(0xFF531ABF).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.support_agent_rounded, color: Color(0xFF531ABF), size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            t('support_title'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B)),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.circle, color: Color(0xFF10B981), size: 8),
                                SizedBox(width: 4),
                                Text(
                                  'Admin',
                                  style: TextStyle(color: Color(0xFF059669), fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Administrasiýa bilen göni habarlaşyň',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Mesajlar meýdany
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('RestoranDestekSohbetler')
                  .doc(shopId)
                  .collection('messages')
                  .orderBy('timestamp', descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Ýalňyşlyk ýüze çykdy: ${snapshot.error}', style: const TextStyle(color: Colors.red)),
                  );
                }

                final docs = snapshot.data?.docs ?? [];

                if (snapshot.connectionState == ConnectionState.waiting && docs.isEmpty) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF531ABF)));
                }

                if (docs.isEmpty) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(height: 30),
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: const Color(0xFF531ABF).withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.chat_rounded, color: Color(0xFF531ABF), size: 50),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Admin Goldaw Paneline Hoş Geldiňiz!',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Sargytlar, menýu, tölegler ýa-da islendik mesele barada administrasiýa göni hat ýazyp bilersiňiz.\nJogaplar şu ýerde derrew görkeziler.',
                            style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.storefront_rounded, color: Color(0xFF531ABF), size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  '$shopName ($shopType)',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                _scrollToBottom();

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final bool isAdmin = data['isAdmin'] == true;
                    final String text = data['text'] ?? '';
                    final Timestamp? ts = data['timestamp'] as Timestamp?;
                    final String timeStr = ts != null
                        ? DateFormat('HH:mm').format(ts.toDate())
                        : '';

                    return Align(
                      alignment: isAdmin ? Alignment.centerLeft : Alignment.centerRight,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.78,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (isAdmin) ...[
                              Container(
                                width: 28,
                                height: 28,
                                margin: const EdgeInsets.only(right: 6, bottom: 2),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF531ABF),
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Text('A', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                ),
                              ),
                            ],
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isAdmin ? Colors.white : const Color(0xFF531ABF),
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(16),
                                    topRight: const Radius.circular(16),
                                    bottomLeft: Radius.circular(isAdmin ? 2 : 16),
                                    bottomRight: Radius.circular(isAdmin ? 16 : 2),
                                  ),
                                  border: isAdmin ? Border.all(color: Colors.grey.shade200) : null,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: isAdmin ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                                  children: [
                                    if (isAdmin)
                                      const Padding(
                                        padding: EdgeInsets.only(bottom: 4),
                                        child: Text(
                                          'Admin',
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF531ABF)),
                                        ),
                                      ),
                                    Text(
                                      text,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: isAdmin ? const Color(0xFF1E293B) : Colors.white,
                                        height: 1.3,
                                      ),
                                    ),
                                    if (timeStr.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        timeStr,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: isAdmin ? Colors.grey.shade400 : Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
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

          // Aşaky hat ýazma zolagy
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: TextField(
                        controller: _msgController,
                        focusNode: _focusNode,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(shopId, shopName, shopPhone, shopType),
                        decoration: const InputDecoration(
                          hintText: 'Hat ýazyň / Напишите сообщение...',
                          hintStyle: TextStyle(fontSize: 13, color: Colors.grey),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: Color(0xFF531ABF),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: _isSending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      onPressed: _isSending
                          ? null
                          : () => _sendMessage(shopId, shopName, shopPhone, shopType),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
