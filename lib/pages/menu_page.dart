import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../providers/data_provider.dart';
import '../providers/app_provider.dart';
import '../translations/translations.dart';

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class MenuCategoryOption {
  final String key;
  final String translationKey;
  final String emoji;
  final IconData icon;

  const MenuCategoryOption({
    required this.key,
    required this.translationKey,
    required this.emoji,
    required this.icon,
  });
}

const List<MenuCategoryOption> kMenuFilterCategories = [
  MenuCategoryOption(
    key: 'all',
    translationKey: 'categories_all',
    emoji: '🌟',
    icon: Icons.stars_rounded,
  ),
  MenuCategoryOption(
    key: 'Pizzalar',
    translationKey: 'categories_pizza',
    emoji: '🍕',
    icon: Icons.local_pizza_rounded,
  ),
  MenuCategoryOption(
    key: 'Dönerler & Dürümler',
    translationKey: 'categories_doner',
    emoji: '🥙',
    icon: Icons.kebab_dining_rounded,
  ),
  MenuCategoryOption(
    key: 'Burgerler',
    translationKey: 'categories_burger',
    emoji: '🍔',
    icon: Icons.lunch_dining_rounded,
  ),
  MenuCategoryOption(
    key: 'Çorbalar',
    translationKey: 'categories_soup',
    emoji: '🍲',
    icon: Icons.soup_kitchen_rounded,
  ),
  MenuCategoryOption(
    key: 'Esasy tagamlar',
    translationKey: 'categories_main',
    emoji: '🥩',
    icon: Icons.dinner_dining_rounded,
  ),
  MenuCategoryOption(
    key: 'Salatlar',
    translationKey: 'categories_salad',
    emoji: '🥗',
    icon: Icons.eco_rounded,
  ),
  MenuCategoryOption(
    key: 'Desertler',
    translationKey: 'categories_desserts',
    emoji: '🍰',
    icon: Icons.cake_rounded,
  ),
  MenuCategoryOption(
    key: 'Içgiler',
    translationKey: 'categories_drinks',
    emoji: '🥤',
    icon: Icons.local_drink_rounded,
  ),
];

const List<MenuCategoryOption> kMenuProductCategories = [
  MenuCategoryOption(
    key: 'Pizzalar',
    translationKey: 'categories_pizza',
    emoji: '🍕',
    icon: Icons.local_pizza_rounded,
  ),
  MenuCategoryOption(
    key: 'Dönerler & Dürümler',
    translationKey: 'categories_doner',
    emoji: '🥙',
    icon: Icons.kebab_dining_rounded,
  ),
  MenuCategoryOption(
    key: 'Burgerler',
    translationKey: 'categories_burger',
    emoji: '🍔',
    icon: Icons.lunch_dining_rounded,
  ),
  MenuCategoryOption(
    key: 'Çorbalar',
    translationKey: 'categories_soup',
    emoji: '🍲',
    icon: Icons.soup_kitchen_rounded,
  ),
  MenuCategoryOption(
    key: 'Esasy tagamlar',
    translationKey: 'categories_main',
    emoji: '🥩',
    icon: Icons.dinner_dining_rounded,
  ),
  MenuCategoryOption(
    key: 'Salatlar',
    translationKey: 'categories_salad',
    emoji: '🥗',
    icon: Icons.eco_rounded,
  ),
  MenuCategoryOption(
    key: 'Desertler',
    translationKey: 'categories_desserts',
    emoji: '🍰',
    icon: Icons.cake_rounded,
  ),
  MenuCategoryOption(
    key: 'Içgiler',
    translationKey: 'categories_drinks',
    emoji: '🥤',
    icon: Icons.local_drink_rounded,
  ),
];

const List<MenuCategoryOption> kMarketFilterCategories = [
  MenuCategoryOption(
    key: 'all',
    translationKey: 'categories_all',
    emoji: '🌟',
    icon: Icons.stars_rounded,
  ),
  MenuCategoryOption(
    key: 'Miwe & Gök önüm',
    translationKey: 'cat_fruit_veg',
    emoji: '🍎',
    icon: Icons.eco_rounded,
  ),
  MenuCategoryOption(
    key: 'Içgiler',
    translationKey: 'categories_drinks',
    emoji: '🥤',
    icon: Icons.local_drink_rounded,
  ),
  MenuCategoryOption(
    key: 'Süýjülikler & Çipsi',
    translationKey: 'cat_snacks_sweets',
    emoji: '🥨',
    icon: Icons.cookie_rounded,
  ),
  MenuCategoryOption(
    key: 'Süýt & Ertirlik',
    translationKey: 'cat_dairy_breakfast',
    emoji: '🥛',
    icon: Icons.egg_alt_rounded,
  ),
  MenuCategoryOption(
    key: 'Çörek & Unaş',
    translationKey: 'cat_bread_bakery',
    emoji: '🍞',
    icon: Icons.bakery_dining_rounded,
  ),
  MenuCategoryOption(
    key: 'Ýaglar & Konserwa',
    translationKey: 'cat_oils_canned',
    emoji: '🥫',
    icon: Icons.soup_kitchen_rounded,
  ),
  MenuCategoryOption(
    key: 'Arassalaýyş & Gidiyena',
    translationKey: 'cat_cleaning_hygiene',
    emoji: '🧼',
    icon: Icons.cleaning_services_rounded,
  ),
  MenuCategoryOption(
    key: 'Çaga önümleri',
    translationKey: 'cat_baby_care',
    emoji: '👶',
    icon: Icons.child_care_rounded,
  ),
  MenuCategoryOption(
    key: 'Öý haýwanlary',
    translationKey: 'cat_pet_care',
    emoji: '🐱',
    icon: Icons.pets_rounded,
  ),
];

const List<MenuCategoryOption> kMarketProductCategories = [
  MenuCategoryOption(
    key: 'Miwe & Gök önüm',
    translationKey: 'cat_fruit_veg',
    emoji: '🍎',
    icon: Icons.eco_rounded,
  ),
  MenuCategoryOption(
    key: 'Içgiler',
    translationKey: 'categories_drinks',
    emoji: '🥤',
    icon: Icons.local_drink_rounded,
  ),
  MenuCategoryOption(
    key: 'Süýjülikler & Çipsi',
    translationKey: 'cat_snacks_sweets',
    emoji: '🥨',
    icon: Icons.cookie_rounded,
  ),
  MenuCategoryOption(
    key: 'Süýt & Ertirlik',
    translationKey: 'cat_dairy_breakfast',
    emoji: '🥛',
    icon: Icons.egg_alt_rounded,
  ),
  MenuCategoryOption(
    key: 'Çörek & Unaş',
    translationKey: 'cat_bread_bakery',
    emoji: '🍞',
    icon: Icons.bakery_dining_rounded,
  ),
  MenuCategoryOption(
    key: 'Ýaglar & Konserwa',
    translationKey: 'cat_oils_canned',
    emoji: '🥫',
    icon: Icons.soup_kitchen_rounded,
  ),
  MenuCategoryOption(
    key: 'Arassalaýyş & Gidiyena',
    translationKey: 'cat_cleaning_hygiene',
    emoji: '🧼',
    icon: Icons.cleaning_services_rounded,
  ),
  MenuCategoryOption(
    key: 'Çaga önümleri',
    translationKey: 'cat_baby_care',
    emoji: '👶',
    icon: Icons.child_care_rounded,
  ),
  MenuCategoryOption(
    key: 'Öý haýwanlary',
    translationKey: 'cat_pet_care',
    emoji: '🐱',
    icon: Icons.pets_rounded,
  ),
];

const List<MenuCategoryOption> kWaterFilterCategories = [
  MenuCategoryOption(
    key: 'all',
    translationKey: 'categories_all',
    emoji: '🌟',
    icon: Icons.stars_rounded,
  ),
  MenuCategoryOption(
    key: '19L Damajana',
    translationKey: 'cat_water_19l',
    emoji: '💧',
    icon: Icons.water_drop_rounded,
  ),
  MenuCategoryOption(
    key: 'Kiçi Çüýşeler',
    translationKey: 'cat_water_small',
    emoji: '🧴',
    icon: Icons.local_drink_rounded,
  ),
  MenuCategoryOption(
    key: 'Uly Çüýşeler',
    translationKey: 'cat_water_large',
    emoji: '🪣',
    icon: Icons.opacity_rounded,
  ),
  MenuCategoryOption(
    key: 'Pompalar & Enjamlar',
    translationKey: 'cat_water_pumps',
    emoji: '⚡',
    icon: Icons.power_rounded,
  ),
  MenuCategoryOption(
    key: 'Boş Gaplar',
    translationKey: 'cat_water_empty',
    emoji: '🔄',
    icon: Icons.change_circle_rounded,
  ),
  MenuCategoryOption(
    key: 'Gazly & Mineral Suwlar',
    translationKey: 'cat_water_mineral',
    emoji: '🧊',
    icon: Icons.bubble_chart_rounded,
  ),
];

const List<MenuCategoryOption> kWaterProductCategories = [
  MenuCategoryOption(
    key: '19L Damajana',
    translationKey: 'cat_water_19l',
    emoji: '💧',
    icon: Icons.water_drop_rounded,
  ),
  MenuCategoryOption(
    key: 'Kiçi Çüýşeler',
    translationKey: 'cat_water_small',
    emoji: '🧴',
    icon: Icons.local_drink_rounded,
  ),
  MenuCategoryOption(
    key: 'Uly Çüýşeler',
    translationKey: 'cat_water_large',
    emoji: '🪣',
    icon: Icons.opacity_rounded,
  ),
  MenuCategoryOption(
    key: 'Pompalar & Enjamlar',
    translationKey: 'cat_water_pumps',
    emoji: '⚡',
    icon: Icons.power_rounded,
  ),
  MenuCategoryOption(
    key: 'Boş Gaplar',
    translationKey: 'cat_water_empty',
    emoji: '🔄',
    icon: Icons.change_circle_rounded,
  ),
  MenuCategoryOption(
    key: 'Gazly & Mineral Suwlar',
    translationKey: 'cat_water_mineral',
    emoji: '🧊',
    icon: Icons.bubble_chart_rounded,
  ),
];

bool matchesMenuCategory(MenuItemModel item, String filterKey) {
  if (filterKey == 'all') return true;
  final itemCat = item.category.trim().toLowerCase();
  final fKey = filterKey.toLowerCase();
  
  if (itemCat == fKey) return true;
  if (itemCat.contains(fKey) || fKey.contains(itemCat)) return true;
  
  // Water matching
  if ((fKey.contains('19l') || fKey.contains('damajana')) &&
      (itemCat.contains('19') || itemCat.contains('damajana') || itemCat.contains('бутыл'))) return true;
  if ((fKey.contains('kiçi') || fKey.contains('kici') || fKey.contains('çüýşe')) &&
      (itemCat.contains('kiçi') || itemCat.contains('kici') || itemCat.contains('0.5') || itemCat.contains('1.5') || itemCat.contains('мален'))) return true;
  if ((fKey.contains('uly') || fKey.contains('5l') || fKey.contains('10l')) &&
      (itemCat.contains('uly') || itemCat.contains('5l') || itemCat.contains('10l') || itemCat.contains('больш'))) return true;
  if ((fKey.contains('pompa') || fKey.contains('enjam') || fKey.contains('kuler')) &&
      (itemCat.contains('pomp') || itemCat.contains('enjam') || itemCat.contains('kuler') || itemCat.contains('кулер'))) return true;
  if ((fKey.contains('boş') || fKey.contains('gap') || fKey.contains('çalyş')) &&
      (itemCat.contains('boş') || itemCat.contains('bos') || itemCat.contains('gap') || itemCat.contains('тара'))) return true;
  if ((fKey.contains('mineral') || fKey.contains('gazly')) &&
      (itemCat.contains('mineral') || itemCat.contains('gazly') || itemCat.contains('газ'))) return true;

  if (fKey.contains('pizza') && (itemCat.contains('pizza') || itemCat.contains('пицц'))) return true;
  if (fKey.contains('döner') && (itemCat.contains('döner') || itemCat.contains('doner') || itemCat.contains('dürüm') || itemCat.contains('шаурм') || itemCat.contains('донер'))) return true;
  if (fKey.contains('burger') && (itemCat.contains('burger') || itemCat.contains('бургер') || itemCat.contains('fast'))) return true;
  if (fKey.contains('çorba') && (itemCat.contains('çorba') || itemCat.contains('corba') || itemCat.contains('суп'))) return true;
  if (fKey.contains('esasy') && (itemCat.contains('esasy') || itemCat.contains('ana') || itemCat.contains('основ'))) return true;
  if (fKey.contains('salat') && (itemCat.contains('salat') || itemCat.contains('салат') || itemCat.contains('işdä') || itemCat.contains('meze'))) return true;
  if (fKey.contains('desert') && (itemCat.contains('desert') || itemCat.contains('tatlı') || itemCat.contains('tatli') || itemCat.contains('десерт') || itemCat.contains('süýji'))) return true;
  if (fKey.contains('içgi') && (itemCat.contains('içgi') || itemCat.contains('içecek') || itemCat.contains('напит') || itemCat.contains('drink'))) return true;

  // Market matching
  if (fKey.contains('miwe') && (itemCat.contains('miwe') || itemCat.contains('gök') || itemCat.contains('frukt') || itemCat.contains('owo'))) return true;
  if (fKey.contains('süýt') && (itemCat.contains('süýt') || itemCat.contains('ertirlik') || itemCat.contains('molok'))) return true;
  if (fKey.contains('çörek') && (itemCat.contains('çörek') || itemCat.contains('unaş') || itemCat.contains('hleb'))) return true;
  if (fKey.contains('ýag') && (itemCat.contains('ýag') || itemCat.contains('konserwa') || itemCat.contains('masl'))) return true;
  if (fKey.contains('arassa') && (itemCat.contains('arassa') || itemCat.contains('gidiyena') || itemCat.contains('ubork'))) return true;

  return false;
}

String getCategoryBadgeText(String cat) {
  final l = cat.toLowerCase();
  if (l.contains('19l') || l.contains('damajana')) return '💧 $cat';
  if (l.contains('kiçi') || l.contains('kici') || l.contains('0.5') || l.contains('1.5')) return '🧴 $cat';
  if (l.contains('uly') || l.contains('5l') || l.contains('10l')) return '🪣 $cat';
  if (l.contains('pompa') || l.contains('kuler') || l.contains('enjam')) return '⚡ $cat';
  if (l.contains('boş') || l.contains('gap') || l.contains('çalyş')) return '🔄 $cat';
  if (l.contains('mineral') || l.contains('gazly')) return '🧊 $cat';
  if (l.contains('miwe') || l.contains('gök') || l.contains('frukt') || l.contains('owo')) return '🍎 $cat';
  if (l.contains('süýt') || l.contains('ertirlik') || l.contains('molok')) return '🥛 $cat';
  if (l.contains('çörek') || l.contains('unaş') || l.contains('hleb')) return '🍞 $cat';
  if (l.contains('ýag') || l.contains('konserwa') || l.contains('masl')) return '🥫 $cat';
  if (l.contains('arassa') || l.contains('gidiyena') || l.contains('ubork')) return '🧼 $cat';
  if (l.contains('çaga') || l.contains('det')) return '👶 $cat';
  if (l.contains('haýwan') || l.contains('zoo')) return '🐱 $cat';
  if (l.contains('pizza') || l.contains('пицц')) return '🍕 $cat';
  if (l.contains('döner') || l.contains('doner') || l.contains('dürüm') || l.contains('шаурм') || l.contains('донер')) return '🥙 $cat';
  if (l.contains('burger') || l.contains('бургер')) return '🍔 $cat';
  if (l.contains('çorba') || l.contains('corba') || l.contains('суп')) return '🍲 $cat';
  if (l.contains('esasy') || l.contains('ana') || l.contains('основ')) return '🥩 $cat';
  if (l.contains('salat') || l.contains('салат') || l.contains('işdä')) return '🥗 $cat';
  if (l.contains('desert') || l.contains('tatlı') || l.contains('десерт') || l.contains('süýji')) return '🍰 $cat';
  if (l.contains('içgi') || l.contains('içecek') || l.contains('напит') || l.contains('drink')) return '🥤 $cat';
  return '📦 $cat';
}

class _MenuPageState extends State<MenuPage> {
  String _activeCategory = 'all';
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dataProvider = Provider.of<DataProvider>(context);
    final appProvider = Provider.of<AppProvider>(context);
    String t(String k) => AppTranslations.translate(k, appProvider.language);
    final menuItems = dataProvider.menuItems;

    final filterCategories = appProvider.isWaterMode
        ? kWaterFilterCategories
        : (appProvider.isMarketMode ? kMarketFilterCategories : kMenuFilterCategories);

    // Filter items
    final filteredItems = menuItems.where((item) {
      final matchesCategory = matchesMenuCategory(item, _activeCategory);
      final matchesSearch = _searchQuery.isEmpty ||
          item.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.category.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();

    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isDesktop = screenWidth > 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isDesktop ? 32.0 : 16.0,
          vertical: 16.0,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appProvider.isWaterMode
                              ? (appProvider.language == 'ru' ? 'Каталог Воды' : 'Suw Harytlary')
                              : (appProvider.isMarketMode
                                  ? (appProvider.language == 'ru' ? 'Товары Маркета' : 'Market Harytlary')
                                  : t('menu_management')),
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w900,
                            fontSize: 24,
                            color: const Color(0xFF0F172A),
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          t('menu_item_count').replaceAll('{count}', filteredItems.length.toString()),
                          style: GoogleFonts.nunito(
                            color: const Color(0xFF64748B),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton(
                      onPressed: () => _showAddEditProductDialog(context, null),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF531ABF),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add_rounded, size: 20, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            appProvider.isWaterMode
                                ? (appProvider.language == 'ru' ? 'Добавить воду' : 'Suw Harydy Goş')
                                : t('new_product'),
                            style: GoogleFonts.nunito(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Search & Filter Box Card
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(14.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Search Box
                      Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            const Icon(Icons.search_rounded, color: Color(0xFF64748B), size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                style: GoogleFonts.nunito(
                                  color: const Color(0xFF0F172A),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                                decoration: InputDecoration(
                                  hintText: t('search_placeholder'),
                                  hintStyle: GoogleFonts.nunito(
                                    color: const Color(0xFF94A3B8),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                                onChanged: (v) {
                                  setState(() {
                                    _searchQuery = v;
                                  });
                                },
                              ),
                            ),
                            if (_searchQuery.isNotEmpty)
                              GestureDetector(
                                onTap: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                  });
                                },
                                child: const Icon(Icons.close_rounded, color: Color(0xFF94A3B8), size: 18),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Category Chips Horizontal Scroll
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: filterCategories.map((catOpt) {
                            final active = _activeCategory == catOpt.key;
                            final count = catOpt.key == 'all'
                                ? menuItems.length
                                : menuItems.where((i) => matchesMenuCategory(i, catOpt.key)).length;

                            return Padding(
                              padding: const EdgeInsets.only(right: 8.0),
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    _activeCategory = catOpt.key;
                                  });
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: active ? const Color(0xFF531ABF) : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        t(catOpt.translationKey),
                                        style: GoogleFonts.nunito(
                                          color: active ? Colors.white : const Color(0xFF334155),
                                          fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: active
                                              ? Colors.white.withValues(alpha: 0.25)
                                              : const Color(0xFFE2E8F0),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          count.toString(),
                                          style: GoogleFonts.nunito(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w900,
                                            color: active ? Colors.white : const Color(0xFF475569),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Products Grid (2 columns on mobile!)
                if (filteredItems.isEmpty) ...[
                  Container(
                    height: 240,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          appProvider.isWaterMode ? Icons.water_drop_outlined : Icons.inventory_2_outlined,
                          size: 44,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          appProvider.isWaterMode
                              ? (appProvider.language == 'ru'
                                  ? 'В каталоге воды пока нет товаров'
                                  : 'Suw katalogynda entek haryt ýok')
                              : t('menu_no_items_found'),
                          style: GoogleFonts.nunito(
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        if (appProvider.isWaterMode && menuItems.isEmpty) ...[
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: () => _seedStandardWaterProducts(dataProvider, appProvider),
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: Text(appProvider.language == 'ru'
                                ? 'Загрузить стандартные товары воды'
                                : '💧 Standart Suw Harytlaryny Ýükle'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0284C7),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ] else ...[
                  LayoutBuilder(
                    builder: (ctx, constraints) {
                      final double maxWidth = constraints.maxWidth;
                      int columns = 2;
                      if (maxWidth > 1100) {
                        columns = 5;
                      } else if (maxWidth > 800) {
                        columns = 4;
                      } else if (maxWidth > 550) {
                        columns = 3;
                      }

                      final double colWidth = (maxWidth - (columns - 1) * 12) / columns;
                      final double childAspectRatio = (colWidth / 258.0).clamp(0.60, 0.85);

                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: childAspectRatio,
                        ),
                        itemCount: filteredItems.length,
                        itemBuilder: (ctx, idx) {
                          final item = filteredItems[idx];
                          return _buildProductCard(context, item, dataProvider, t);
                        },
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, MenuItemModel item, DataProvider dataProvider, String Function(String) t) {
    final hasStock = item.stock > 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Product Image (Height 122)
          SizedBox(
            height: 122,
            child: Stack(
              fit: StackFit.expand,
              children: [
                item.imageUrl.isNotEmpty
                    ? Image.network(
                        item.imageUrl,
                        fit: BoxFit.cover,
                        loadingBuilder: (ctx, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            color: const Color(0xFFF1F5F9),
                            child: const Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF531ABF)),
                              ),
                            ),
                          );
                        },
                        errorBuilder: (ctx, err, stack) => Container(
                          color: const Color(0xFFF1F5F9),
                          child: const Icon(Icons.fastfood_rounded, size: 36, color: Color(0xFF94A3B8)),
                        ),
                      )
                    : Container(
                        color: const Color(0xFFF1F5F9),
                        child: const Icon(Icons.fastfood_rounded, size: 36, color: Color(0xFF94A3B8)),
                      ),
              ],
            ),
          ),

          // Card Body
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category
                      Text(
                        item.category.isNotEmpty ? item.category : 'Dönerler & Dürümler',
                        style: GoogleFonts.nunito(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),

                      // Title / Name
                      Text(
                        item.name,
                        style: GoogleFonts.nunito(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),

                      // Description
                      Text(
                        item.description.isNotEmpty ? item.description : ' ',
                        style: GoogleFonts.nunito(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF94A3B8),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),

                      // Price
                      Text(
                        '${item.price.toStringAsFixed(2).replaceAll('.', ',')} TMT',
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF531ABF),
                        ),
                      ),
                    ],
                  ),

                  // Bottom Action Row: [🟢 Yayında (toggle)] | [✏️ Düzenle]
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Status Pill with mini toggle
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: hasStock ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: hasStock ? const Color(0xFFDCFCE7) : const Color(0xFFE2E8F0),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: hasStock ? const Color(0xFF16A34A) : const Color(0xFF94A3B8),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              hasStock ? 'Yayında' : 'Kapalı',
                              style: GoogleFonts.nunito(
                                color: hasStock ? const Color(0xFF16A34A) : const Color(0xFF64748B),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 6),
                            // Smooth toggle switch
                            GestureDetector(
                              onTap: () {
                                dataProvider.toggleMenuItemStock(item.firestoreId, hasStock ? 0 : 1);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 28,
                                height: 16,
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: hasStock ? const Color(0xFF16A34A) : const Color(0xFFCBD5E1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                alignment: hasStock ? Alignment.centerRight : Alignment.centerLeft,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Edit Button
                      InkWell(
                        onTap: () => _showAddEditProductDialog(context, item),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.mode_edit_outline_outlined,
                                size: 14,
                                color: Color(0xFF531ABF),
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'Düzenle',
                                style: GoogleFonts.nunito(
                                  color: const Color(0xFF531ABF),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, String id, Function(String) t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('menu_delete_product')),
        content: Text(t('menu_delete_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('menu_cancel')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await Provider.of<DataProvider>(context, listen: false).deleteMenuItem(id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(t('menu_delete'))),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${t('menu_error_occurred')}: $e')),
                );
              }
            },
            child: Text(t('menu_delete'), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _seedStandardWaterProducts(DataProvider dataProvider, AppProvider appProvider) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const Center(
          child: CircularProgressIndicator(color: Color(0xFF0284C7)),
        ),
      );

      final items = [
        {
          'name': '19L Damajana Suw (Çalyşmak)',
          'category': '19L Damajana',
          'price': 15.0,
          'description': '19 litrlik doly damajana suwy (boş gap çalyşylýar).'
        },
        {
          'name': '19L Damajana Täze Gap Bilen',
          'category': '19L Damajana',
          'price': 65.0,
          'description': 'Täze 19 litrlik gap we arassa agyz suwy.'
        },
        {
          'name': 'Suw 0.5L (Gaplanan, 12 sany)',
          'category': 'Kiçi Çüýşeler',
          'price': 24.0,
          'description': '12 sany 0.5 litrlik çüýşe suw toplumy.'
        },
        {
          'name': 'Suw 1.5L (Gaplanan, 6 sany)',
          'category': 'Kiçi Çüýşeler',
          'price': 18.0,
          'description': '6 sany 1.5 litrlik arassa agyz suwy.'
        },
        {
          'name': 'Suw 5L Çüýşe',
          'category': 'Uly Çüýşeler',
          'price': 10.0,
          'description': '5 litrlik tebigy arassa çeşme suwy.'
        },
        {
          'name': 'Suw 10L Çüýşe',
          'category': 'Uly Çüýşeler',
          'price': 18.0,
          'description': '10 litrlik uly göwrümli amatly agyz suwy.'
        },
        {
          'name': 'Mehaniki Suw Pompasy',
          'category': 'Pompalar & Enjamlar',
          'price': 35.0,
          'description': '19L damajana üçin amatly mehaniki el pompasy.'
        },
        {
          'name': 'Elektronik USB Akkumulýatorly Pompa',
          'category': 'Pompalar & Enjamlar',
          'price': 85.0,
          'description': 'USB arkaly zarýad alýan awtomatiki elektrik suw pompasy.'
        },
      ];

      for (final item in items) {
        await dataProvider.addMenuItem(
          name: item['name'] as String,
          description: item['description'] as String,
          price: item['price'] as double,
          category: item['category'] as String,
          variants: [],
          extras: [],
          isCampaign: false,
          isDailyOffer: false,
        );
      }

      // Also sync to Dukkanlar document menu array for instant fallback
      final targetDocId = appProvider.shopDocId ?? dataProvider.shopMugutId;
      if (targetDocId.isNotEmpty) {
        try {
          await FirebaseFirestore.instance.collection('Dukkanlar').doc(targetDocId).set({
            'menu': items.map((e) => {
              'id': 'water_${e['name'].toString().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}',
              'name': e['name'],
              'price': e['price'],
              'description': e['description'],
              'category': e['category'],
            }).toList(),
          }, SetOptions(merge: true));
        } catch (_) {}
      }
      if (appProvider.shopInfo?.phone.isNotEmpty == true && appProvider.shopInfo!.phone != targetDocId) {
        try {
          await FirebaseFirestore.instance.collection('Dukkanlar').doc(appProvider.shopInfo!.phone).set({
            'menu': items.map((e) => {
              'id': 'water_${e['name'].toString().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}',
              'name': e['name'],
              'price': e['price'],
              'description': e['description'],
              'category': e['category'],
            }).toList(),
          }, SetOptions(merge: true));
        } catch (_) {}
      }

      if (mounted) {
        Navigator.pop(context); // close loader
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(appProvider.language == 'ru'
                ? 'Стандартные товары воды успешно добавлены!'
                : 'Standart suw harytlary üstünlikli goşuldy!'),
            backgroundColor: const Color(0xFF0284C7),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // close loader
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showAddEditProductDialog(BuildContext context, MenuItemModel? editingProduct) {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);

    final nameController = TextEditingController(text: editingProduct?.name ?? '');
    final priceController = TextEditingController(text: editingProduct?.price.toString() ?? '');
    final descController = TextEditingController(text: editingProduct?.description ?? '');

    final productCategories = appProvider.isWaterMode
        ? kWaterProductCategories
        : (appProvider.isMarketMode ? kMarketProductCategories : kMenuProductCategories);
    String defaultCat = appProvider.isWaterMode
        ? '19L Damajana'
        : (appProvider.isMarketMode ? 'Miwe & Gök önüm' : 'Pizzalar');
    String category = editingProduct?.category ?? (_activeCategory != 'all' ? _activeCategory : defaultCat);
    if (appProvider.isWaterMode) {
      if (!kWaterProductCategories.any((c) => c.key == category)) {
        category = '19L Damajana';
      }
    } else if (!appProvider.isMarketMode) {
      if (category == 'Ana Yemekler' || category == 'Esasy naharlar' || category == 'Основные блюда') {
        category = 'Esasy tagamlar';
      } else if (category == 'Tatlılar' || category == 'Süýjülikler' || category == 'Десерты') {
        category = 'Desertler';
      } else if (category == 'İçecekler' || category == 'Içgiler' || category == 'Напитки') {
        category = 'Içgiler';
      } else if (category == 'Ara Sıcaklar' || category == 'Işdäaçarlar' || category == 'Закуски') {
        category = 'Salatlar';
      }
    }
    bool isCampaign = editingProduct?.isCampaign ?? false;
    bool isDailyOffer = editingProduct?.isDailyOffer ?? false;
    final oldPriceController = TextEditingController(text: editingProduct?.oldPrice?.toString() ?? '');

    List<Map<String, dynamic>> variants = List<Map<String, dynamic>>.from(editingProduct?.variants ?? []);
    List<Map<String, dynamic>> extras = List<Map<String, dynamic>>.from(editingProduct?.extras ?? []);

    final variantNameController = TextEditingController();
    final variantPriceController = TextEditingController();

    final extraNameController = TextEditingController();
    final extraPriceController = TextEditingController();

    Uint8List? pickedImageBytes;
    String? pickedImageName;
    String? currentImageUrl = editingProduct?.imageUrl;

    String? nameError;
    String? priceError;
    final dialogScrollCtrl = ScrollController();

    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: Container(
            width: 480,
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.90,
            ),
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. Header (Icon, Title, Subtitle, Close X)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF3E8FF),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.add_a_photo_outlined,
                          color: Color(0xFF5D3EBC),
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            editingProduct != null ? "Harydy Düzediň" : "Täze Haryt Goş",
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                              color: const Color(0xFF1E1B4B),
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "Önümiň suratyny we maglumatyny giriziň",
                            style: GoogleFonts.nunito(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: Color(0xFF1E1B4B), size: 22),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // 2. Scrollable Form Content
                Flexible(
                  child: SingleChildScrollView(
                    controller: dialogScrollCtrl,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Image Upload Box (Dashed border, light purple bg)
                        GestureDetector(
                          onTap: () async {
                            final picker = ImagePicker();
                            final image = await picker.pickImage(
                              source: ImageSource.gallery,
                              maxWidth: 500,
                              maxHeight: 500,
                              imageQuality: 70,
                            );
                            if (image != null) {
                              final bytes = await image.readAsBytes();
                              setDialogState(() {
                                pickedImageBytes = bytes;
                                pickedImageName = image.name;
                              });
                            }
                          },
                          child: CustomPaint(
                            painter: const _DashedBorderPainter(
                              color: Color(0xFFDDD6FE),
                              strokeWidth: 1.5,
                              radius: 16.0,
                            ),
                            child: Container(
                              height: 135,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFAF8FF),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: (pickedImageBytes != null || (currentImageUrl != null && currentImageUrl!.isNotEmpty))
                                  ? Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(15),
                                          child: SizedBox(
                                            width: double.infinity,
                                            height: 135,
                                            child: pickedImageBytes != null
                                                ? Image.memory(pickedImageBytes!, fit: BoxFit.cover)
                                                : Image.network(currentImageUrl!, fit: BoxFit.cover),
                                          ),
                                        ),
                                        Positioned(
                                          right: 8,
                                          top: 8,
                                          child: Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                                decoration: BoxDecoration(
                                                  color: Colors.black.withValues(alpha: 0.65),
                                                  borderRadius: BorderRadius.circular(14),
                                                ),
                                                child: Row(
                                                  children: const [
                                                    Icon(Icons.edit_rounded, color: Colors.white, size: 13),
                                                    SizedBox(width: 4),
                                                    Text("Üýtget", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              GestureDetector(
                                                onTap: () {
                                                  setDialogState(() {
                                                    pickedImageBytes = null;
                                                    pickedImageName = null;
                                                    currentImageUrl = '';
                                                  });
                                                },
                                                child: Container(
                                                  padding: const EdgeInsets.all(5),
                                                  decoration: BoxDecoration(
                                                    color: Colors.red.withValues(alpha: 0.85),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(Icons.close_rounded, color: Colors.white, size: 14),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    )
                                  : Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF3E8FF),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Center(
                                            child: Icon(Icons.add_a_photo_outlined, size: 22, color: Color(0xFF5D3EBC)),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        const Text(
                                          "Surat goşuň",
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                            color: Color(0xFF5D3EBC),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        const Text(
                                          "Bas we surat sala",
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: Color(0xFF9CA3AF),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Field 1: Haryt Ady *
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: nameError != null ? Colors.red : const Color(0xFFE5E7EB),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3E8FF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Center(
                                  child: Icon(Icons.local_offer_outlined, color: Color(0xFF5D3EBC), size: 18),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      "Haryt Ady *",
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF4B5563),
                                      ),
                                    ),
                                    TextField(
                                      controller: nameController,
                                      onChanged: (val) {
                                        if (nameError != null && val.trim().isNotEmpty) {
                                          setDialogState(() => nameError = null);
                                        }
                                      },
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1E1B4B),
                                      ),
                                      decoration: const InputDecoration(
                                        hintText: "Mysal: Pitsa Margarita",
                                        hintStyle: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF9CA3AF),
                                        ),
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(vertical: 2),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (nameError != null)
                          Padding(
                            padding: const EdgeInsets.only(left: 14, top: 4),
                            child: Text(nameError!, style: const TextStyle(color: Colors.red, fontSize: 11)),
                          ),
                        const SizedBox(height: 12),

                        // Field 2: Bahasy (TMT) *
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: priceError != null ? Colors.red : const Color(0xFFE5E7EB),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3E8FF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Center(
                                  child: Icon(Icons.layers_outlined, color: Color(0xFF5D3EBC), size: 18),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      "Bahasy (TMT) *",
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF4B5563),
                                      ),
                                    ),
                                    TextField(
                                      controller: priceController,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      onChanged: (val) {
                                        if (priceError != null && val.trim().isNotEmpty) {
                                          setDialogState(() => priceError = null);
                                        }
                                      },
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1E1B4B),
                                      ),
                                      decoration: const InputDecoration(
                                        hintText: "Mysal: 25",
                                        hintStyle: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF9CA3AF),
                                        ),
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(vertical: 2),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (priceError != null)
                          Padding(
                            padding: const EdgeInsets.only(left: 14, top: 4),
                            child: Text(priceError!, style: const TextStyle(color: Colors.red, fontSize: 11)),
                          ),
                        const SizedBox(height: 16),

                        // Section 3: Kategoriýa
                        Row(
                          children: [
                            const Icon(Icons.grid_view_rounded, size: 20, color: Color(0xFF5D3EBC)),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t('menu_product_category'),
                                  style: GoogleFonts.nunito(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14.5,
                                    color: const Color(0xFF1E1B4B),
                                  ),
                                ),
                                const SizedBox(height: 1),
                                const Text(
                                  "Harytňyza degişli kategoriýany saýlaň",
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Category Chips (3-column layout matching screenshot)
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final itemWidth = (constraints.maxWidth - 16) / 3;
                            return Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: productCategories.map((cat) {
                                final isSelected = category == cat.key;
                                return InkWell(
                                  onTap: () {
                                    setDialogState(() {
                                      category = cat.key;
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    width: itemWidth,
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFFF5F3FF),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFFEDE9FE),
                                        width: 1.0,
                                      ),
                                      boxShadow: isSelected
                                          ? [
                                              BoxShadow(
                                                color: const Color(0xFF5D3EBC).withValues(alpha: 0.3),
                                                blurRadius: 6,
                                                offset: const Offset(0, 2),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(cat.emoji, style: const TextStyle(fontSize: 15)),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            t(cat.translationKey),
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              color: isSelected ? Colors.white : const Color(0xFF1E1B4B),
                                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                              fontSize: 11.5,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (isSelected) ...[
                                          const SizedBox(width: 4),
                                          const Icon(Icons.check_circle_rounded, color: Colors.white, size: 14),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                        const SizedBox(height: 10),

                        // Dropdown for Category (as in screenshot)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3E8FF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Center(
                                  child: Icon(Icons.folder_outlined, color: Color(0xFF5D3EBC), size: 18),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: productCategories.any((c) => c.key == category) ? category : productCategories.first.key,
                                    isExpanded: true,
                                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF1E1B4B)),
                                    items: productCategories.map((cat) {
                                      return DropdownMenuItem<String>(
                                        value: cat.key,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              t('menu_product_category'),
                                              style: const TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF6B7280),
                                              ),
                                            ),
                                            Text(
                                              t(cat.translationKey),
                                              style: const TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF1E1B4B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setDialogState(() {
                                          category = val;
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Field 4: Description (Goşmaça düşündiriş)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF3E8FF),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Center(
                                      child: Icon(Icons.description_outlined, color: Color(0xFF5D3EBC), size: 18),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: descController,
                                      maxLines: 3,
                                      maxLength: 500,
                                      onChanged: (_) => setDialogState(() {}),
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 13.5,
                                        color: Color(0xFF1E1B4B),
                                      ),
                                      decoration: const InputDecoration(
                                        hintText: "Goşmaça düşündiriş (islegiňiz bolsa)",
                                        hintStyle: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 13,
                                          color: Color(0xFF9CA3AF),
                                        ),
                                        border: InputBorder.none,
                                        counterText: "",
                                        isDense: true,
                                        contentPadding: EdgeInsets.only(top: 2),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                "${descController.text.length}/500",
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11,
                                  color: Color(0xFF9CA3AF),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Expandable Advanced Options (Variants, Extras, Campaign)
                        Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                            childrenPadding: const EdgeInsets.only(bottom: 12),
                            collapsedBackgroundColor: const Color(0xFFFAF8FF),
                            backgroundColor: const Color(0xFFFAF8FF),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFEDE9FE))),
                            collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFEDE9FE))),
                            leading: const Icon(Icons.tune_rounded, color: Color(0xFF5D3EBC), size: 18),
                            title: const Text(
                              "Goşmaça sazlamalar (Wariantlar, Aksiýa, Goşundylar)",
                              style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF5D3EBC)),
                            ),
                            children: [
                              // Campaign option
                              CheckboxListTile(
                                title: Text(t('menu_is_campaign'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                subtitle: Text(t('menu_campaign_desc'), style: const TextStyle(fontSize: 11)),
                                value: isCampaign,
                                activeColor: const Color(0xFF5D3EBC),
                                onChanged: (val) {
                                  setDialogState(() {
                                    isCampaign = val ?? false;
                                  });
                                },
                                controlAffinity: ListTileControlAffinity.leading,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              if (isCampaign) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: TextField(
                                    controller: oldPriceController,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    decoration: InputDecoration(
                                      labelText: t('menu_old_price'),
                                      border: const OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              CheckboxListTile(
                                title: Text(t('menu_daily_deal'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                subtitle: Text(t('menu_daily_deal_desc'), style: const TextStyle(fontSize: 11)),
                                value: isDailyOffer,
                                activeColor: const Color(0xFF5D3EBC),
                                onChanged: (val) {
                                  setDialogState(() {
                                    isDailyOffer = val ?? false;
                                  });
                                },
                                controlAffinity: ListTileControlAffinity.leading,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              const SizedBox(height: 10),

                              // Variants
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(t('menu_variants'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 8,
                                      children: List.generate(variants.length, (idx) {
                                        final v = variants[idx];
                                        return Chip(
                                          label: Text('${v["name"]} (${v["price"]} TMT)'),
                                          deleteIcon: const Icon(Icons.close, size: 14),
                                          onDeleted: () {
                                            setDialogState(() {
                                              variants.removeAt(idx);
                                            });
                                          },
                                        );
                                      }),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: variantNameController,
                                            decoration: InputDecoration(
                                              hintText: t('menu_variant_name'),
                                              border: const OutlineInputBorder(),
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: TextField(
                                            controller: variantPriceController,
                                            keyboardType: TextInputType.number,
                                            decoration: InputDecoration(
                                              hintText: t('menu_variant_price'),
                                              border: const OutlineInputBorder(),
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFFEBE6F8),
                                            foregroundColor: const Color(0xFF5D3EBC),
                                            elevation: 0,
                                          ),
                                          onPressed: () {
                                            if (variantNameController.text.isNotEmpty) {
                                              setDialogState(() {
                                                variants.add({
                                                  'name': variantNameController.text.trim(),
                                                  'price': double.tryParse(variantPriceController.text.trim().replaceAll(',', '.')) ?? 0.0,
                                                });
                                              });
                                              variantNameController.clear();
                                              variantPriceController.clear();
                                            }
                                          },
                                          child: Text(t('menu_add')),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),

                                    // Extras
                                    Text(t('menu_extras'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 8,
                                      children: List.generate(extras.length, (idx) {
                                        final e = extras[idx];
                                        return Chip(
                                          label: Text('${e["name"]} (+${e["price"]})'),
                                          deleteIcon: const Icon(Icons.close, size: 14),
                                          onDeleted: () {
                                            setDialogState(() {
                                              extras.removeAt(idx);
                                            });
                                          },
                                        );
                                      }),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: extraNameController,
                                            decoration: InputDecoration(
                                              hintText: t('menu_extra_hint'),
                                              border: const OutlineInputBorder(),
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: TextField(
                                            controller: extraPriceController,
                                            keyboardType: TextInputType.number,
                                            decoration: InputDecoration(
                                              hintText: t('menu_variant_price'),
                                              border: const OutlineInputBorder(),
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFFEBE6F8),
                                            foregroundColor: const Color(0xFF5D3EBC),
                                            elevation: 0,
                                          ),
                                          onPressed: () {
                                            if (extraNameController.text.isNotEmpty) {
                                              setDialogState(() {
                                                extras.add({
                                                  'name': extraNameController.text.trim(),
                                                  'price': double.tryParse(extraPriceController.text.trim().replaceAll(',', '.')) ?? 0.0,
                                                });
                                              });
                                              extraNameController.clear();
                                              extraPriceController.clear();
                                            }
                                          },
                                          child: Text(t('menu_add')),
                                        ),
                                      ],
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
                ),
                const SizedBox(height: 18),

                // 3. Action Buttons (Bes et & Ýatda sakla)
                Row(
                  children: [
                    if (editingProduct != null) ...[
                      IconButton(
                        tooltip: t('menu_delete_product'),
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 22),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _confirmDelete(context, editingProduct.firestoreId, t);
                        },
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF5F3FF),
                            foregroundColor: const Color(0xFF5D3EBC),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: const Text(
                            "Bes et",
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: Color(0xFF5D3EBC),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () async {
                            final name = nameController.text.trim();
                            final rawPriceStr = priceController.text.trim().replaceAll(',', '.');
                            final price = double.tryParse(rawPriceStr) ?? 0.0;
                            final desc = descController.text.trim();

                            bool hasError = false;
                            if (name.isEmpty) {
                              hasError = true;
                              setDialogState(() {
                                nameError = t('menu_error_fill');
                              });
                            }
                            if (price <= 0.0) {
                              hasError = true;
                              setDialogState(() {
                                priceError = appProvider.language == 'ru'
                                    ? 'Укажите правильную цену товара'
                                    : 'Haýyş, dogry baha giriziň';
                              });
                            }

                            if (hasError) {
                              if (dialogScrollCtrl.hasClients) {
                                dialogScrollCtrl.animateTo(
                                  0,
                                  duration: const Duration(milliseconds: 250),
                                  curve: Curves.easeOut,
                                );
                              }
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(t('menu_error_fill')),
                                  backgroundColor: Colors.red.shade700,
                                ),
                              );
                              return;
                            }

                            double? oldPrice;
                            if (isCampaign) {
                              final rawOldPriceStr = oldPriceController.text.trim().replaceAll(',', '.');
                              oldPrice = double.tryParse(rawOldPriceStr);
                              if (oldPrice == null || oldPrice <= 0.0) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(t('menu_error_invalid_old_price'))),
                                );
                                return;
                              }
                              if (oldPrice <= price) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(t('menu_error_old_price_low'))),
                                );
                                return;
                              }
                            }

                            Navigator.pop(ctx);
                            
                            try {
                              if (editingProduct != null) {
                                await dataProvider.editMenuItem(
                                  firestoreId: editingProduct.firestoreId,
                                  name: name,
                                  description: desc,
                                  price: price,
                                  category: category,
                                  currentImageUrl: currentImageUrl ?? '',
                                  variants: variants,
                                  extras: extras,
                                  isCampaign: isCampaign,
                                  oldPrice: oldPrice,
                                  isDailyOffer: isDailyOffer,
                                  newImageBytes: pickedImageBytes,
                                  newImageName: pickedImageName,
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(t('menu_success_updated'))),
                                );
                              } else {
                                await dataProvider.addMenuItem(
                                  name: name,
                                  description: desc,
                                  price: price,
                                  category: category,
                                  variants: variants,
                                  extras: extras,
                                  isCampaign: isCampaign,
                                  oldPrice: oldPrice,
                                  isDailyOffer: isDailyOffer,
                                  imageBytes: pickedImageBytes,
                                  imageName: pickedImageName,
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(t('menu_success_added'))),
                                );
                              }
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('${t('menu_error_occurred')}: $e')),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF5D3EBC),
                            foregroundColor: Colors.white,
                            elevation: 3,
                            shadowColor: const Color(0xFF5D3EBC).withValues(alpha: 0.4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.add, size: 14, color: Color(0xFF5D3EBC)),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                "Ýatda sakla",
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double radius;
  final double dashWidth;
  final double dashSpace;

  const _DashedBorderPainter({
    required this.color,
    this.strokeWidth = 1.5,
    this.radius = 16.0,
    this.dashWidth = 6.0,
    this.dashSpace = 4.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(strokeWidth / 2, strokeWidth / 2, size.width - strokeWidth, size.height - strokeWidth),
      Radius.circular(radius),
    );

    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final length = (distance + dashWidth < metric.length) ? dashWidth : metric.length - distance;
        canvas.drawPath(metric.extractPath(distance, distance + length), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

