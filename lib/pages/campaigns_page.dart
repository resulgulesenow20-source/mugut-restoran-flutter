import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../models/models.dart';
import '../translations/translations.dart';

class CampaignsPage extends StatefulWidget {
  const CampaignsPage({super.key});

  @override
  State<CampaignsPage> createState() => _CampaignsPageState();
}

class _CampaignsPageState extends State<CampaignsPage> {
  final TextEditingController _minAmountController = TextEditingController();
  final TextEditingController _offerTextController = TextEditingController();
  bool _isActive = false;
  bool _isSaving = false;
  bool _initialized = false;
  double _discount = 0.0;
  String _offerType = 'gift';

  void _syncFromShop(ShopModel? shop) {
    if (shop != null && !_initialized) {
      _isActive = shop.specialOfferActive;
      _minAmountController.text = shop.specialOfferMinAmount > 0
          ? shop.specialOfferMinAmount.toStringAsFixed(0)
          : '50';
      _offerTextController.text = shop.specialOfferText.isNotEmpty
          ? shop.specialOfferText
          : '50 TMT sebetde 10 TMT arzanladyş!';
      _discount = shop.specialOfferDiscount;
      _offerType = shop.specialOfferType;
      _initialized = true;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appProvider = Provider.of<AppProvider>(context);
    _syncFromShop(appProvider.shopInfo);
  }

  @override
  void dispose() {
    _minAmountController.dispose();
    _offerTextController.dispose();
    super.dispose();
  }

  Future<void> _saveSpecialOffer(AppProvider appProvider, Function(String) t, {bool? explicitActive}) async {
    final active = explicitActive ?? _isActive;
    setState(() {
      _isActive = active;
      _isSaving = true;
    });

    double minAmount = double.tryParse(_minAmountController.text.trim()) ?? 50.0;
    final text = _offerTextController.text.trim().isNotEmpty
        ? _offerTextController.text.trim()
        : '50 TMT sebetde 10 TMT arzanladyş!';

    // Extract minimum amount from text if present
    final minMatch = RegExp(r'(\d+(?:\.\d+)?)\s*TMT\s*(?:sebetde|sebedinde|sebede|we\s*ýokary|we\s*yokary|sargytda|sargyta|sargydyna|zakaza|zakazda|siparişe|siparişte|üstünde|ustunde)', caseSensitive: false).firstMatch(text);
    if (minMatch != null) {
      final parsedMin = double.tryParse(minMatch.group(1) ?? '');
      if (parsedMin != null && parsedMin > 0) minAmount = parsedMin;
    } else {
      final allAmounts = RegExp(r'(\d+(?:\.\d+)?)\s*(?:tmt|manat)', caseSensitive: false).allMatches(text).map((m) => double.tryParse(m.group(1) ?? '') ?? 0.0).where((a) => a > 0).toList();
      if (allAmounts.length >= 2 && allAmounts[0] > allAmounts[1]) {
        minAmount = allAmounts[0];
      }
    }

    double discount = _discount;
    String offerType = _offerType;
    if (text.toLowerCase().contains('eltip bermek mugt') || text.toLowerCase().contains('mugt eltip')) {
      offerType = 'free_delivery';
      discount = 0.0;
    } else if (text.toLowerCase().contains('sowgat') || text.toLowerCase().contains('gift') || text.toLowerCase().contains('hediye')) {
      offerType = 'gift';
      discount = 0.0;
    } else {
      final match = RegExp(r'(\d+(?:\.\d+)?)\s*TMT\s*(?:derrew\s*)?(?:arzanlad[y\u0131][\u015f\u015FsS]|skidka|indirim)', caseSensitive: false).firstMatch(text);
      if (match != null) {
        discount = double.tryParse(match.group(1) ?? '0') ?? 0.0;
        offerType = 'fixed';
      }
    }

    try {
      await appProvider.updateSpecialOffer(
        isActive: active,
        minAmount: minAmount,
        text: text,
        discount: discount,
        type: offerType,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(t('special_offer_saved')),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red,
            content: Text('Ýalňyşlyk: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _applyTemplate({required String templateText, required String type, double discount = 0}) {
    final currentMin = _minAmountController.text.trim().isNotEmpty
        ? _minAmountController.text.trim()
        : '50';
    final formattedText = templateText.replaceAll('{min}', currentMin);

    setState(() {
      _offerTextController.text = formattedText;
      _discount = discount;
      _offerType = type;
    });
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);
    final shop = appProvider.shopInfo;
    final isRu = appProvider.language == 'ru';

    return Container(
      color: const Color(0xFFF1F5F9),
      child: LayoutBuilder(
        builder: (ctx, constraints) {
          final isMobile = constraints.maxWidth < 650;
          final currentMinStr = _minAmountController.text.trim().isNotEmpty
              ? _minAmountController.text.trim()
              : '50';

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12.0 : 24.0,
              vertical: isMobile ? 12.0 : 20.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Header Row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF5D3EBC).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.campaign_rounded, color: Color(0xFF5D3EBC), size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('campaigns_title'),
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Color(0xFF0F172A)),
                          ),
                          Text(
                            t('campaigns_desc'),
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add, size: 16),
                      label: Text(
                        isMobile ? (isRu ? 'Добавить' : 'Goş') : t('campaigns_add'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF5D3EBC),
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 18, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 0,
                      ),
                      onPressed: () => _showAddCampaignDialog(context, dataProvider, t),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ==========================================
                // ⭐ HERO CARD: SPECIAL BASKET OFFER
                // ==========================================
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: _isActive ? const Color(0xFF5D3EBC).withValues(alpha: 0.35) : Colors.grey.shade200,
                      width: _isActive ? 1.5 : 1.0,
                    ),
                  ),
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Card Top Header
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: _isActive ? const Color(0xFFFAF5FF) : const Color(0xFFF8FAFC),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                          border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _isActive ? const Color(0xFF5D3EBC) : Colors.grey.shade400,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 20),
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
                                          t('special_offer_title'),
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w900,
                                            color: _isActive ? const Color(0xFF5D3EBC) : const Color(0xFF1E293B),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: _isActive ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(
                                            color: _isActive ? const Color(0xFF86EFAC) : const Color(0xFFCBD5E1),
                                          ),
                                        ),
                                        child: Text(
                                          _isActive ? t('campaigns_active') : t('campaigns_passive'),
                                          style: TextStyle(
                                            color: _isActive ? const Color(0xFF166534) : const Color(0xFF64748B),
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    t('special_offer_desc'),
                                    style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Switch(
                              value: _isActive,
                              activeColor: const Color(0xFF5D3EBC),
                              onChanged: (val) {
                                _saveSpecialOffer(appProvider, t, explicitActive: val);
                              },
                            ),
                          ],
                        ),
                      ),

                      // Card Body
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 1. Min Basket Amount & Quick Amount Buttons
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      t('special_offer_min_label'),
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B)),
                                    ),
                                    Text(
                                      isRu ? 'Быстрый выбор:' : 'Çalt saýlaw:',
                                      style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: _minAmountController,
                                  keyboardType: TextInputType.number,
                                  onChanged: (_) => setState(() {}),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  decoration: InputDecoration(
                                    prefixIcon: const Icon(Icons.payments_outlined, size: 20, color: Color(0xFF5D3EBC)),
                                    suffixText: 'TMT',
                                    suffixStyle: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF5D3EBC)),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(color: Colors.grey.shade300),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: const BorderSide(color: Color(0xFF5D3EBC), width: 1.5),
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFF8FAFC),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                // Quick Amount Pills
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: ['20', '30', '50', '100', '200', '300'].map((amt) {
                                    final isSelected = currentMinStr == amt;
                                    return InkWell(
                                      onTap: () {
                                        setState(() {
                                          _minAmountController.text = amt;
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(6),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFFF1F5F9),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(
                                            color: isSelected ? const Color(0xFF5D3EBC) : Colors.grey.shade300,
                                          ),
                                        ),
                                        child: Text(
                                          '$amt TMT',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: isSelected ? Colors.white : const Color(0xFF475569),
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // 2. Offer Description (Full Width Multi-line)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t('special_offer_text_label'),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B)),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: _offerTextController,
                                  maxLines: 2,
                                  onChanged: (_) => setState(() {}),
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
                                  decoration: InputDecoration(
                                    hintText: isRu
                                        ? 'Например: 50 TMT в корзине скидка 10 TMT!'
                                        : 'Meselem: 50 TMT sebetde 10 TMT arzanladyş!',
                                    prefixIcon: const Padding(
                                      padding: EdgeInsets.only(bottom: 20),
                                      child: Icon(Icons.edit_note_rounded, size: 22, color: Color(0xFF5D3EBC)),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(color: Colors.grey.shade300),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: const BorderSide(color: Color(0xFF5D3EBC), width: 1.5),
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFF8FAFC),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // 3. Dynamic Quick Templates (Adapting to Current Min Amount)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.auto_awesome_rounded, size: 14, color: Color(0xFF5D3EBC)),
                                    const SizedBox(width: 5),
                                    Text(
                                      isRu ? 'Готовые шаблоны:' : 'Taýyn şablonlar:',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _buildDynamicTemplateChip(
                                      label: '💸 10 TMT arzanladyş',
                                      templateText: '{min} TMT sebetde 10 TMT arzanladyş!',
                                      type: 'fixed',
                                      discount: 10,
                                    ),
                                    _buildDynamicTemplateChip(
                                      label: '🎁 Sowgatlyk tagam',
                                      templateText: '{min} TMT we ýokary sargytlarda sowgat tagam berilýär!',
                                      type: 'gift',
                                      discount: 0,
                                    ),
                                    _buildDynamicTemplateChip(
                                      label: '🥤 Sowgat içgi (1L)',
                                      templateText: '{min} TMT we ýokary sargytlarda sowgat içgi (1L) berilýär!',
                                      type: 'gift',
                                      discount: 0,
                                    ),
                                    _buildDynamicTemplateChip(
                                      label: '🚚 Mugt eltip berme',
                                      templateText: '{min} TMT we ýokary sargytlarda eltip bermek mugt!',
                                      type: 'free_delivery',
                                      discount: 0,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // 4. Live Customer App Preview (Realistic Card)
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.smartphone_rounded, size: 16, color: Color(0xFF64748B)),
                                      const SizedBox(width: 6),
                                      Text(
                                        t('special_offer_preview'),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFFFAF5FF), Color(0xFFF3E8FF)],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFC084FC).withValues(alpha: 0.6),
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
                                            ),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 20),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  const Text(
                                                    'Ýörite Teklip',
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.w900,
                                                      fontSize: 13,
                                                      color: Color(0xFF581C87),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFFFEF3C7),
                                                      borderRadius: BorderRadius.circular(5),
                                                      border: Border.all(
                                                        color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                                                      ),
                                                    ),
                                                    child: Text(
                                                      '$currentMinStr TMT+',
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 10,
                                                        color: Color(0xFFB45309),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                _offerTextController.text.trim().isNotEmpty
                                                    ? _offerTextController.text.trim()
                                                    : '$currentMinStr TMT sebetde ýörite sowgat berilýär!',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 12,
                                                  color: Color(0xFF374151),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // 5. High-Contrast Full Width Save Button
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton.icon(
                                icon: _isSaving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                      )
                                    : const Icon(Icons.check_circle_rounded, size: 20),
                                label: Text(
                                  _isSaving
                                      ? (isRu ? 'Сохранение...' : 'Saklanýar...')
                                      : t('special_offer_save'),
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF5D3EBC),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                onPressed: _isSaving
                                    ? null
                                    : () => _saveSpecialOffer(appProvider, t, explicitActive: true),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ==========================================
                // OTHER CAMPAIGNS LIST (KAMPANYALAR COLLECTION)
                // ==========================================
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.local_offer_rounded, color: Color(0xFF5D3EBC), size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  isRu ? 'Другие акции и купоны' : 'Beýleki Aksiýalar we Kuponlar',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                            TextButton.icon(
                              onPressed: () => _showAddCampaignDialog(context, dataProvider, t),
                              icon: const Icon(Icons.add_circle_outline, size: 16, color: Color(0xFF5D3EBC)),
                              label: Text(
                                isRu ? 'Новая акция' : 'Täze aksiýa',
                                style: const TextStyle(color: Color(0xFF5D3EBC), fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('Kampanyalar')
                              .where('shop_id', isEqualTo: shop?.mugutId)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Center(child: Text(t('error')));
                            }
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Padding(
                                padding: EdgeInsets.all(20),
                                child: Center(child: CircularProgressIndicator()),
                              );
                            }

                            final docs = snapshot.data?.docs ?? [];
                            final displayDocs = docs.where((d) {
                              final data = d.data() as Map<String, dynamic>;
                              return data['isSpecialOffer'] != true;
                            }).toList();

                            if (displayDocs.isEmpty) {
                              return Container(
                                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFEDE9FE),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.campaign_outlined, size: 28, color: Color(0xFF5D3EBC)),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      isRu ? 'Нет активных общих акций' : 'Häzirlikçe beýleki aksiýa ýok',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF334155),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      isRu
                                          ? 'Вы можете добавить купон или скидку для привлечения клиентов'
                                          : 'Müşderileri çekmek üçin kupon ýa-da göterimli aksiýa goşup bilersiňiz',
                                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 12),
                                    ElevatedButton.icon(
                                      onPressed: () => _showAddCampaignDialog(context, dataProvider, t),
                                      icon: const Icon(Icons.add, size: 16),
                                      label: Text(isRu ? 'Создать акцию' : 'Aksiýa döret'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF5D3EBC),
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            return ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: displayDocs.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 8),
                              itemBuilder: (ctx, idx) {
                                final docId = displayDocs[idx].id;
                                final data = displayDocs[idx].data() as Map<String, dynamic>;
                                final title = data['title'] ?? t('campaigns_title');
                                final desc = data['description'] ?? '';
                                final bool isActive = data['isActive'] == true;

                                return Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.grey.shade200),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: isActive ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                                        radius: 18,
                                        child: Icon(
                                          Icons.local_offer,
                                          size: 18,
                                          color: isActive ? const Color(0xFF16A34A) : Colors.grey,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              title,
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
                                            ),
                                            if (desc.isNotEmpty) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                desc,
                                                style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Switch(
                                        value: isActive,
                                        activeColor: const Color(0xFF16A34A),
                                        onChanged: (val) async {
                                          try {
                                            await dataProvider.toggleCampaignStatus(docId, isActive);
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(content: Text('Aksiýa ýagdaýy täzelendi.')),
                                            );
                                          } catch (e) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text('Ýalňyşlyk: $e')),
                                            );
                                          }
                                        },
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                                        onPressed: () => _confirmDeleteCampaign(context, docId, title, dataProvider, t),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDynamicTemplateChip({
    required String label,
    required String templateText,
    required String type,
    double discount = 0,
  }) {
    return InkWell(
      onTap: () => _applyTemplate(templateText: templateText, type: type, discount: discount),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF5FF),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE9D5FF)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF5D3EBC)),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteCampaign(BuildContext context, String docId, String title, DataProvider dataProvider, Function(String) t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('campaigns_delete')),
        content: Text(t('campaigns_delete_confirm').replaceAll('{name}', title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('menu_cancel')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await dataProvider.deleteCampaign(docId);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Aksiýa üstünlikli pozuldy.')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Ýalňyşlyk: $e')),
                );
              }
            },
            child: Text(t('campaigns_delete'), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showAddCampaignDialog(BuildContext context, DataProvider dataProvider, Function(String) t) {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final valueController = TextEditingController();
    final minAmountController = TextEditingController();
    final codeController = TextEditingController();
    String selectedType = 'percentage';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(t('campaigns_add')),
          content: Container(
            width: 450,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Aksiýa sözbaşysy *', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Düşündiriş *', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedType,
                    decoration: const InputDecoration(labelText: 'Aksiýa görnüşi *', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'percentage', child: Text('Göterimli arzanladyş (%)')),
                      DropdownMenuItem(value: 'fixed', child: Text('Bellenen möçberde arzanladyş (TMT)')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          selectedType = val;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: valueController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: selectedType == 'percentage' ? 'Arzanladyş göterimi (%) *' : 'Arzanladyş möçberi (TMT) *',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: minAmountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Iň az sebet möçberi (TMT) *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: codeController,
                    decoration: const InputDecoration(
                      labelText: 'Aksiýa kody (Hökman däl)',
                      hintText: 'Meselem: KUPON20',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Bes et'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5D3EBC), foregroundColor: Colors.white),
              onPressed: () async {
                final title = titleController.text.trim();
                final desc = descController.text.trim();
                final value = double.tryParse(valueController.text) ?? 0.0;
                final minAmount = double.tryParse(minAmountController.text) ?? 0.0;
                final code = codeController.text.trim();

                if (title.isEmpty || desc.isEmpty || value <= 0.0 || minAmount < 0.0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ähli hökmany meýdanlary (*) dolduryň.')),
                  );
                  return;
                }

                if (selectedType == 'percentage' && value > 100) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Göterimli arzanladyş 100-den uly bolup bilmez.')),
                  );
                  return;
                }

                Navigator.pop(ctx);

                try {
                  final bType = appProvider.isMarketMode ? 'market' : (appProvider.isWaterMode ? 'water' : 'restaurant');
                  final sName = appProvider.shopInfo?.restaurantName ?? '';
                  final dId = appProvider.shopDocId ?? '';
                  await dataProvider.addCampaign(
                    title: title,
                    description: desc,
                    type: selectedType,
                    value: value,
                    minAmount: minAmount,
                    code: code,
                    businessType: bType,
                    shopName: sName,
                    shopDocId: dId,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Aksiýa üstünlikli goşuldy.')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Säwlik: $e')),
                  );
                }
              },
              child: const Text('Ýatda sakla'),
            ),
          ],
        ),
      ),
    );
  }
}
