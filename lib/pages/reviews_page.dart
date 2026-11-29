import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';
import '../translations/translations.dart';

class ReviewsPage extends StatefulWidget {
  const ReviewsPage({super.key});

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  String _selectedFilter = 'all'; // 'all', 'unreplied', 'replied', '5star', 'low'
  final Map<String, TextEditingController> _replyControllers = {};
  final Set<String> _activeReplyingDocIds = {};
  final Set<String> _submittingDocIds = {};

  final List<String> _quickReplies = [
    "Minnetdar! Ýene-de garaşýarys! 😊",
    "Ýakymly işdä! Tagamymyzy halanyňyza begendik! 🍕",
    "Bizi saýlanyňyz üçin köp sag boluň! ⭐",
    "Pikirleriňiz üçin sag boluň, bellikleriňizi hökman nazara alarys! 🙏",
  ];

  @override
  void dispose() {
    for (final controller in _replyControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _getReplyController(String docId, [String initialText = '']) {
    if (!_replyControllers.containsKey(docId)) {
      _replyControllers[docId] = TextEditingController(text: initialText);
    }
    return _replyControllers[docId]!;
  }

  Future<void> _submitReply(String docId, String replyText, String shopName) async {
    final text = replyText.trim();
    if (text.isEmpty) return;

    setState(() => _submittingDocIds.add(docId));

    try {
      final nowFormatted = DateFormat('dd.MM.yyyy HH:mm').format(DateTime.now());
      final updateData = {
        'reply': text,
        'replyDate': nowFormatted,
        'repliedAt': FieldValue.serverTimestamp(),
        'repliedBy': shopName.isNotEmpty ? shopName : 'Restoran',
        'isReplied': true,
      };

      // 1. Update in Yorumlar
      await FirebaseFirestore.instance.collection('Yorumlar').doc(docId).update(updateData);

      // 2. Also update in Reviews if it exists
      try {
        await FirebaseFirestore.instance.collection('Reviews').doc(docId).update(updateData);
      } catch (_) {}

      if (mounted) {
        setState(() {
          _activeReplyingDocIds.remove(docId);
          _submittingDocIds.remove(docId);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('Jogabyňyz üstünlikli ugradyldy! 🚀', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            backgroundColor: Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submittingDocIds.remove(docId));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Jogap ugratmakda säwlik ýüze çykdy: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _deleteReply(String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Jogaby pozmak isleýärsiňizmi?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text('Müşterä berlen jogap pozular.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Ýatyr'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Poz'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final updateData = {
        'reply': FieldValue.delete(),
        'replyDate': FieldValue.delete(),
        'repliedAt': FieldValue.delete(),
        'repliedBy': FieldValue.delete(),
        'isReplied': false,
      };

      await FirebaseFirestore.instance.collection('Yorumlar').doc(docId).update(updateData);
      try {
        await FirebaseFirestore.instance.collection('Reviews').doc(docId).update(updateData);
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Jogap pozuldy.'),
            backgroundColor: Color(0xFF475569),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Säwlik: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final shop = appProvider.shopInfo;
    final lang = appProvider.language;
    String t(String key) => AppTranslations.translate(key, lang);

    // Collect all possible IDs identifying this restaurant
    final String shopName = shop?.restaurantName ?? '';
    final String? phone = shop?.phone;
    final validShopIds = [
      shop?.mugutId,
      phone,
      appProvider.shopDocId,
      if (phone != null) phone.replaceAll('+', ''),
      if (phone != null && phone.startsWith('+993')) phone.substring(4),
      if (phone != null && !phone.startsWith('+')) '+$phone',
    ].where((id) => id != null && id.isNotEmpty).cast<String>().toSet().toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('Yorumlar').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Text('Ýalňyşlyk ýüze çykdy: ${snapshot.error}'),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Color(0xFF5B21B6)));
            }

            final allDocs = snapshot.data?.docs ?? [];

            // Filter reviews that belong to this shop
            final shopReviews = allDocs.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final rId = data['restaurantId']?.toString() ?? '';
              final sId = data['shop_id']?.toString() ?? data['shopId']?.toString() ?? '';
              final sName = data['shop_name']?.toString() ?? data['restaurantName']?.toString() ?? data['shopName']?.toString() ?? '';

              // Match by IDs
              if (validShopIds.contains(rId) || validShopIds.contains(sId)) {
                return true;
              }

              // Match by restaurant name if IDs were not set or differently formatted
              if (shopName.isNotEmpty && sName.isNotEmpty && sName.trim().toLowerCase() == shopName.trim().toLowerCase()) {
                return true;
              }

              return false;
            }).toList();

            // Sort newest first
            shopReviews.sort((a, b) {
              final dataA = a.data() as Map<String, dynamic>;
              final dataB = b.data() as Map<String, dynamic>;
              final tA = dataA['createdAt'] ?? dataA['timestamp'];
              final tB = dataB['createdAt'] ?? dataB['timestamp'];
              if (tA is Timestamp && tB is Timestamp) {
                return tB.compareTo(tA);
              }
              return 0;
            });

            // Calculate statistics
            final totalReviews = shopReviews.length;
            double sumRating = 0;
            int repliedCount = 0;
            int unrepliedCount = 0;

            for (final doc in shopReviews) {
              final data = doc.data() as Map<String, dynamic>;
              final r = double.tryParse(data['rating']?.toString() ?? '0') ?? 0.0;
              sumRating += r;
              final hasReply = (data['reply']?.toString().trim().isNotEmpty == true) || data['isReplied'] == true;
              if (hasReply) {
                repliedCount++;
              } else {
                unrepliedCount++;
              }
            }

            final averageRating = totalReviews > 0 ? (sumRating / totalReviews) : 0.0;

            // Apply selected filter
            final displayedReviews = shopReviews.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final hasReply = (data['reply']?.toString().trim().isNotEmpty == true) || data['isReplied'] == true;
              final r = double.tryParse(data['rating']?.toString() ?? '0') ?? 0.0;

              switch (_selectedFilter) {
                case 'unreplied':
                  return !hasReply;
                case 'replied':
                  return hasReply;
                case '5star':
                  return r >= 4.8;
                case 'low':
                  return r <= 3.0;
                default:
                  return true;
              }
            }).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Header Bar
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF5B21B6).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.rate_review_rounded, color: Color(0xFF5B21B6), size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t('nav_reviews'),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  shopName.isNotEmpty
                                      ? '$shopName dükanyna gelen müşderi pikirleri we jogap bermek'
                                      : 'Müşderileriňiziň bahalandyrmalary we jogaplar',
                                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Stat Cards Row
                      Row(
                        children: [
                          _buildStatCard(
                            label: 'Jemi Pikir',
                            value: totalReviews.toString(),
                            icon: Icons.chat_bubble_outline_rounded,
                            color: const Color(0xFF2563EB),
                          ),
                          const SizedBox(width: 10),
                          _buildStatCard(
                            label: 'Ortaça Baha',
                            value: averageRating > 0 ? averageRating.toStringAsFixed(1) : '-',
                            icon: Icons.star_rounded,
                            color: const Color(0xFFD97706),
                            isStar: true,
                          ),
                          const SizedBox(width: 10),
                          _buildStatCard(
                            label: 'Jogap Berlen',
                            value: repliedCount.toString(),
                            icon: Icons.mark_email_read_outlined,
                            color: const Color(0xFF16A34A),
                          ),
                          const SizedBox(width: 10),
                          _buildStatCard(
                            label: 'Garaşylýan',
                            value: unrepliedCount.toString(),
                            icon: Icons.hourglass_top_rounded,
                            color: const Color(0xFFDC2626),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 2. Filter Pills
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  color: Colors.white,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterPill('all', lang == 'ru' ? 'Все ($totalReviews)' : 'Ählisi ($totalReviews)'),
                        _buildFilterPill('unreplied', lang == 'ru' ? 'Ждут ответа ($unrepliedCount)' : 'Jogap Garaşýan ($unrepliedCount)', isAlert: unrepliedCount > 0),
                        _buildFilterPill('replied', lang == 'ru' ? 'С ответом ($repliedCount)' : 'Jogap Berlen ($repliedCount)'),
                        _buildFilterPill('5star', lang == 'ru' ? '⭐ 5 Звезд' : '⭐ 5 Ýyldyz'),
                        _buildFilterPill('low', lang == 'ru' ? '⚠️ 1-3 Звезды' : '⚠️ 1-3 Ýyldyz'),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),

                // 3. Reviews List
                Expanded(
                  child: displayedReviews.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.comment_bank_outlined, size: 60, color: Colors.grey.shade300),
                              const SizedBox(height: 14),
                              Text(
                                _selectedFilter == 'unreplied'
                                    ? 'Cevap bekleyen yorum bulunmuyor 🎉'
                                    : 'Bu kategoriýada entek teswir ýok.',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          physics: const BouncingScrollPhysics(),
                          itemCount: displayedReviews.length,
                          itemBuilder: (ctx, index) {
                            final doc = displayedReviews[index];
                            final data = doc.data() as Map<String, dynamic>;
                            return _buildReviewItem(doc.id, data, shopName);
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    bool isStar = false,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterPill(String filterKey, String label, {bool isAlert = false}) {
    final bool isSelected = _selectedFilter == filterKey;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: InkWell(
        onTap: () => setState(() => _selectedFilter = filterKey),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF5B21B6)
                : (isAlert ? const Color(0xFFFEF2F2) : const Color(0xFFF1F5F9)),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF5B21B6)
                  : (isAlert ? const Color(0xFFFECACA) : const Color(0xFFE2E8F0)),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color: isSelected
                  ? Colors.white
                  : (isAlert ? const Color(0xFFDC2626) : const Color(0xFF475569)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReviewItem(String docId, Map<String, dynamic> data, String shopName) {
    final lang = Provider.of<AppProvider>(context, listen: false).language;
    final customerName = (data['user_name'] ?? data['userName'] ?? data['customerName'] ?? data['customer'] ?? 'Müşderi').toString();
    final comment = (data['comment'] ?? data['text'] ?? '').toString();
    final double rating = double.tryParse(data['rating']?.toString() ?? '5.0') ?? 5.0;
    final double taste = double.tryParse(data['tasteRating']?.toString() ?? '0') ?? 0.0;
    final double speed = double.tryParse(data['speedRating']?.toString() ?? '0') ?? 0.0;
    final double service = double.tryParse(data['serviceRating']?.toString() ?? '0') ?? 0.0;

    final reply = data['reply']?.toString();
    final replyDate = data['replyDate']?.toString() ?? '';
    final hasReply = reply != null && reply.trim().isNotEmpty;

    final isReplying = _activeReplyingDocIds.contains(docId);
    final isSubmitting = _submittingDocIds.contains(docId);
    final controller = _getReplyController(docId, reply ?? '');

    // Format date
    String dateStr = '-';
    if (data['createdAt'] != null || data['timestamp'] != null) {
      try {
        final t = (data['createdAt'] ?? data['timestamp']) as Timestamp;
        dateStr = DateFormat('dd.MM.yyyy HH:mm').format(t.toDate());
      } catch (_) {}
    }

    // Ordered items list
    List<String> itemsSummary = [];
    if (data['orderedItems'] is List) {
      for (var it in (data['orderedItems'] as List)) {
        if (it is Map) {
          final n = it['name'] ?? it['title'];
          final q = it['quantity'] ?? it['count'] ?? 1;
          if (n != null) itemsSummary.add('${q}x $n');
        } else if (it is String) {
          itemsSummary.add(it);
        }
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: hasReply ? const Color(0xFFE2E8F0) : const Color(0xFFFDE68A), width: hasReply ? 1 : 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Review Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: const Color(0xFF5B21B6),
                      child: Text(
                        customerName.isNotEmpty ? customerName[0].toUpperCase() : 'M',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customerName,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dateStr,
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    // Rating Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFCD34D)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 18),
                          const SizedBox(width: 4),
                          Text(
                            rating.toStringAsFixed(1),
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Color(0xFF92400E)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Sub-ratings: Taste, Speed, Service (if available)
                if (taste > 0 || speed > 0 || service > 0) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (taste > 0) _buildSubRatingPill('Lezzet', taste),
                      if (speed > 0) ...[const SizedBox(width: 8), _buildSubRatingPill('Tizlik', speed)],
                      if (service > 0) ...[const SizedBox(width: 8), _buildSubRatingPill('Hyzmat', service)],
                    ],
                  ),
                ],

                // Ordered Items preview
                if (itemsSummary.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.restaurant_rounded, size: 14, color: Color(0xFF64748B)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            itemsSummary.join(', '),
                            style: const TextStyle(fontSize: 12, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Review Comment
                if (comment.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    comment,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF1E293B),
                      height: 1.45,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Shop Reply Display (If already replied and not currently editing)
          if (hasReply && !isReplying) ...[
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F3FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFDDD6FE)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.storefront_rounded, size: 16, color: Color(0xFF6D28D9)),
                          const SizedBox(width: 6),
                          Text(
                            '${lang == "ru" ? "Ответ магазина" : "Dükan Jogaby"} (${data['repliedBy'] ?? shopName})',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF5B21B6),
                            ),
                          ),
                        ],
                      ),
                      if (replyDate.isNotEmpty)
                        Text(
                          replyDate,
                          style: TextStyle(color: Colors.purple.shade400, fontSize: 11),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    reply,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF2E1065),
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      InkWell(
                        onTap: () {
                          controller.text = reply;
                          setState(() => _activeReplyingDocIds.add(docId));
                        },
                        borderRadius: BorderRadius.circular(6),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: Row(
                            children: [
                              Icon(Icons.edit_rounded, size: 14, color: Color(0xFF6D28D9)),
                              SizedBox(width: 4),
                              Text('Üýtget', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6D28D9))),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      InkWell(
                        onTap: () => _deleteReply(docId),
                        borderRadius: BorderRadius.circular(6),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline_rounded, size: 14, color: Color(0xFFDC2626)),
                              SizedBox(width: 4),
                              Text('Poz', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFDC2626))),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          // Reply Input Form (When "Jogap ber" or "Üýtget" is active)
          if (isReplying) ...[
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFC4B5FD)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.reply_rounded, color: Color(0xFF5B21B6), size: 18),
                      const SizedBox(width: 6),
                      Text(
                        hasReply ? 'Jogaby üýtgetmek' : 'Müşterä jogap ýazmak',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF5B21B6)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Quick reply templates
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _quickReplies.map((template) {
                      return InkWell(
                        onTap: () {
                          controller.text = template;
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFDDD6FE)),
                          ),
                          child: Text(
                            template,
                            style: const TextStyle(fontSize: 11, color: Color(0xFF5B21B6), fontWeight: FontWeight.w600),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),

                  // Input box
                  TextField(
                    controller: controller,
                    maxLines: 3,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A)),
                    decoration: InputDecoration(
                      hintText: 'Jogabyňyzy şu ýere ýazyň...',
                      hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
                      fillColor: Colors.white,
                      filled: true,
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFDDD6FE)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFDDD6FE)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF5B21B6), width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () {
                          setState(() => _activeReplyingDocIds.remove(docId));
                        },
                        child: const Text('Ýatyr', style: TextStyle(color: Color(0xFF64748B))),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5B21B6),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        onPressed: isSubmitting
                            ? null
                            : () => _submitReply(docId, controller.text, shopName),
                        icon: isSubmitting
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.send_rounded, size: 15),
                        label: const Text('Jogap Ugrat', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          // "Jogap Ber" trigger button (Only when unreplied and not currently typing)
          if (!hasReply && !isReplying) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B21B6),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    onPressed: () {
                      controller.clear();
                      setState(() => _activeReplyingDocIds.add(docId));
                    },
                    icon: const Icon(Icons.reply_rounded, size: 16),
                    label: const Text('Jogap ber', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSubRatingPill(String title, double score) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$title: ', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
          Text(score.toStringAsFixed(1), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        ],
      ),
    );
  }
}
