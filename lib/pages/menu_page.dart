import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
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

bool matchesMenuCategory(MenuItemModel item, String filterKey) {
  if (filterKey == 'all') return true;
  final itemCat = item.category.trim().toLowerCase();
  final fKey = filterKey.toLowerCase();
  
  if (itemCat == fKey) return true;
  
  if (fKey.contains('pizza') && (itemCat.contains('pizza') || itemCat.contains('пицц'))) return true;
  if (fKey.contains('döner') && (itemCat.contains('döner') || itemCat.contains('doner') || itemCat.contains('dürüm') || itemCat.contains('шаурм') || itemCat.contains('донер'))) return true;
  if (fKey.contains('burger') && (itemCat.contains('burger') || itemCat.contains('бургер') || itemCat.contains('fast'))) return true;
  if (fKey.contains('çorba') && (itemCat.contains('çorba') || itemCat.contains('corba') || itemCat.contains('суп'))) return true;
  if (fKey.contains('esasy') && (itemCat.contains('esasy') || itemCat.contains('ana') || itemCat.contains('основ'))) return true;
  if (fKey.contains('salat') && (itemCat.contains('salat') || itemCat.contains('салат') || itemCat.contains('işdä') || itemCat.contains('meze'))) return true;
  if (fKey.contains('desert') && (itemCat.contains('desert') || itemCat.contains('tatlı') || itemCat.contains('tatli') || itemCat.contains('десерт') || itemCat.contains('süýji'))) return true;
  if (fKey.contains('içgi') && (itemCat.contains('içgi') || itemCat.contains('içecek') || itemCat.contains('напит') || itemCat.contains('drink'))) return true;

  return false;
}

String getCategoryBadgeText(String cat) {
  final l = cat.toLowerCase();
  if (l.contains('pizza') || l.contains('пицц')) return '🍕 $cat';
  if (l.contains('döner') || l.contains('doner') || l.contains('dürüm') || l.contains('шаурм') || l.contains('донер')) return '🥙 $cat';
  if (l.contains('burger') || l.contains('бургер')) return '🍔 $cat';
  if (l.contains('çorba') || l.contains('corba') || l.contains('суп')) return '🍲 $cat';
  if (l.contains('esasy') || l.contains('ana') || l.contains('основ')) return '🥩 $cat';
  if (l.contains('salat') || l.contains('салат') || l.contains('işdä')) return '🥗 $cat';
  if (l.contains('desert') || l.contains('tatlı') || l.contains('десерт') || l.contains('süýji')) return '🍰 $cat';
  if (l.contains('içgi') || l.contains('içecek') || l.contains('напит') || l.contains('drink')) return '🥤 $cat';
  return '🍽️ $cat';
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
    final t = (String k) => AppTranslations.translate(k, appProvider.language);
    final menuItems = dataProvider.menuItems;

    // Filter items
    final filteredItems = menuItems.where((item) {
      final matchesCategory = matchesMenuCategory(item, _activeCategory);
      final matchesSearch = _searchQuery.isEmpty ||
          item.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.category.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('menu_management'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.black87),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t('menu_item_count').replaceAll('{count}', menuItems.length.toString()),
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(t('new_product')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D3EBC),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  onPressed: () => _showAddEditProductDialog(context, null),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Search and Category Filters Row
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Search box
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: t('search_placeholder'),
                        prefixIcon: const Icon(Icons.search, size: 20),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                      onChanged: (v) {
                        setState(() {
                          _searchQuery = v;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    // Categories
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: kMenuFilterCategories.map((catOpt) {
                          final active = _activeCategory == catOpt.key;
                          final count = catOpt.key == 'all'
                              ? menuItems.length
                              : menuItems.where((i) => matchesMenuCategory(i, catOpt.key)).length;

                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: ChoiceChip(
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(t(catOpt.translationKey)),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: active ? Colors.white.withOpacity(0.25) : Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      count.toString(),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: active ? Colors.white : Colors.grey.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              selected: active,
                              selectedColor: const Color(0xFF5D3EBC),
                              backgroundColor: Colors.grey.shade100,
                              labelStyle: TextStyle(
                                color: active ? Colors.white : Colors.grey.shade700,
                                fontWeight: active ? FontWeight.bold : FontWeight.normal,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: BorderSide(color: active ? const Color(0xFF5D3EBC) : Colors.transparent),
                              ),
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() {
                                    _activeCategory = catOpt.key;
                                  });
                                }
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Products Grid
            LayoutBuilder(
              builder: (ctx, constraints) {
                int columns = 3;
                if (constraints.maxWidth > 1100) {
                  columns = 6;
                } else if (constraints.maxWidth > 800) {
                  columns = 5;
                } else if (constraints.maxWidth > 500) {
                  columns = 4;
                }

                if (filteredItems.isEmpty) {
                  return Container(
                    height: 200,
                    alignment: Alignment.center,
                    child: Text(
                      'Gözleg kriteriýalaryňyza laýyk önüm tapylmady. / По вашему запросу товары не найдены.',
                      style: TextStyle(color: Colors.grey.shade500),
                    ),
                  );
                }

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.46,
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
        ),
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, MenuItemModel item, DataProvider dataProvider, Function(String) t) {
    final hasStock = item.stock > 0;
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Product Image
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                item.imageUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: item.imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (ctx, url) => Container(color: Colors.grey.shade100, child: const Center(child: CircularProgressIndicator())),
                        errorWidget: (ctx, url, err) => Container(color: Colors.grey.shade100, child: const Icon(Icons.restaurant, size: 40, color: Colors.grey)),
                      )
                    : Container(
                        color: Colors.grey.shade100,
                        child: const Icon(Icons.restaurant, size: 40, color: Colors.grey),
                      ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        getCategoryBadgeText(item.category),
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  if (item.isDailyOffer)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF22C55E), // Green for Daily Offer
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4, offset: const Offset(0, 2))
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.local_offer, color: Colors.white, size: 10),
                            const SizedBox(width: 4),
                            Text(
                              t('Günlük Teklif'),
                              style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          ),

          // Product Info
          Padding(
            padding: const EdgeInsets.all(6.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.description,
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 9),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 4),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${item.price.toStringAsFixed(2)} TMT',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFF5D3EBC)),
                    ),
                    // Stock toggle
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          hasStock ? 'Var' : 'Yok',
                          style: TextStyle(
                            fontSize: 10,
                            color: hasStock ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 2),
                        SizedBox(
                          height: 20,
                          width: 32,
                          child: Transform.scale(
                            scale: 0.65,
                            child: Switch(
                              value: hasStock,
                              activeColor: Colors.green,
                              inactiveTrackColor: Colors.red.shade100,
                              inactiveThumbColor: Colors.red,
                              onChanged: (val) {
                                dataProvider.toggleMenuItemStock(item.firestoreId, val ? 1 : 0);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(height: 6),
                // Card actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.edit, size: 12, color: Colors.blue),
                      label: Text(t('menu_edit_product'), style: const TextStyle(color: Colors.blue, fontSize: 9)),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => _showAddEditProductDialog(context, item),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => _confirmDelete(context, item.firestoreId, t),
                    ),
                  ],
                ),
              ],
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
                  SnackBar(content: Text('Hata: $e')),
                );
              }
            },
            child: Text(t('menu_delete'), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showAddEditProductDialog(BuildContext context, MenuItemModel? editingProduct) {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);

    final nameController = TextEditingController(text: editingProduct?.name ?? '');
    final priceController = TextEditingController(text: editingProduct?.price.toString() ?? '');
    final descController = TextEditingController(text: editingProduct?.description ?? '');

    String category = editingProduct?.category ?? (_activeCategory != 'all' ? _activeCategory : 'Pizzalar');
    if (category == 'Ana Yemekler' || category == 'Esasy naharlar' || category == 'Основные блюда') {
      category = 'Esasy tagamlar';
    } else if (category == 'Tatlılar' || category == 'Süýjülikler' || category == 'Десерты') {
      category = 'Desertler';
    } else if (category == 'İçecekler' || category == 'Içgiler' || category == 'Напитки') {
      category = 'Içgiler';
    } else if (category == 'Ara Sıcaklar' || category == 'Işdäaçarlar' || category == 'Закуски') {
      category = 'Salatlar';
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

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(editingProduct != null ? t('edit_product') : t('add_new_product')),
          content: Container(
            width: 550,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Image selection UI
                  Text(t('product_photo'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 8),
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
                    child: Container(
                      height: 150,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                        image: pickedImageBytes != null
                            ? DecorationImage(image: MemoryImage(pickedImageBytes!), fit: BoxFit.cover)
                            : (currentImageUrl != null && currentImageUrl!.isNotEmpty)
                                ? DecorationImage(image: NetworkImage(currentImageUrl!), fit: BoxFit.cover)
                                : null,
                      ),
                      alignment: Alignment.center,
                      child: (pickedImageBytes == null && (currentImageUrl == null || currentImageUrl!.isEmpty))
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.add_a_photo_outlined, size: 32, color: Colors.grey),
                                const SizedBox(height: 8),
                                Text(t('menu_select_photo'), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                              ],
                            )
                          : null,
                    ),
                  ),
                  if (pickedImageBytes != null || (currentImageUrl != null && currentImageUrl!.isNotEmpty))
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            setDialogState(() {
                              pickedImageBytes = null;
                              pickedImageName = null;
                              currentImageUrl = '';
                            });
                          },
                          child: Text(t('menu_remove_photo'), style: const TextStyle(color: Colors.red, fontSize: 11)),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),

                  // Fields
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(labelText: t('menu_product_name'), border: const OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: priceController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: t('menu_product_price'), border: const OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),

                  // Category Selection Section
                  Row(
                    children: [
                      const Icon(Icons.category_rounded, size: 16, color: Color(0xFF5D3EBC)),
                      const SizedBox(width: 6),
                      Text(
                        t('menu_product_category'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Category Quick Selection Pills
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kMenuProductCategories.map((cat) {
                      final isSelected = category == cat.key;
                      return InkWell(
                        onTap: () {
                          setDialogState(() {
                            category = cat.key;
                          });
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFFF3F0FF),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected ? const Color(0xFF5D3EBC) : const Color(0xFFD6C7FB),
                              width: 1.5,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFF5D3EBC).withOpacity(0.3),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    )
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(cat.emoji, style: const TextStyle(fontSize: 14)),
                              const SizedBox(width: 6),
                              Text(
                                t(cat.translationKey),
                                style: TextStyle(
                                  color: isSelected ? Colors.white : const Color(0xFF371E82),
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),

                  // Dropdown for Category
                  DropdownButtonFormField<String>(
                    value: kMenuProductCategories.any((c) => c.key == category) ? category : kMenuProductCategories.first.key,
                    decoration: InputDecoration(
                      labelText: t('menu_product_category'),
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: kMenuProductCategories.map((cat) {
                      return DropdownMenuItem<String>(
                        value: cat.key,
                        child: Text(
                          t(cat.translationKey),
                          style: const TextStyle(fontSize: 13),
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
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 2,
                    decoration: InputDecoration(labelText: t('menu_product_desc'), border: const OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),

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
                    contentPadding: EdgeInsets.zero,
                  ),
                  if (isCampaign) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: oldPriceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: t('menu_old_price'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  
                  // Daily Offer option
                  CheckboxListTile(
                    title: Text(t('Günün Teklifi Yap'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    subtitle: Text(t('Bu ürün anasayfada Günün Teklifi olarak listelenir'), style: const TextStyle(fontSize: 11)),
                    value: isDailyOffer,
                    activeColor: const Color(0xFF5D3EBC),
                    onChanged: (val) {
                      setDialogState(() {
                        isDailyOffer = val ?? false;
                      });
                    },
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  ),
                  const SizedBox(height: 20),

                  // Variants Section
                  Text(t('menu_variants'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: List.generate(variants.length, (idx) {
                      final v = variants[idx];
                      return Chip(
                        label: Text('${v['name']} (+${v['price']})'),
                        deleteIcon: const Icon(Icons.close, size: 14),
                        onDeleted: () {
                          setDialogState(() {
                            variants.removeAt(idx);
                          });
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: variantNameController,
                          decoration: InputDecoration(hintText: t('menu_variant_hint'), border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: variantPriceController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(hintText: t('menu_variant_price'), border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEBE6F8), foregroundColor: const Color(0xFF5D3EBC), elevation: 0),
                        onPressed: () {
                          if (variantNameController.text.isNotEmpty && variantPriceController.text.isNotEmpty) {
                            setDialogState(() {
                              variants.add({
                                'name': variantNameController.text.trim(),
                                'price': double.tryParse(variantPriceController.text) ?? 0.0,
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
                  const SizedBox(height: 20),

                  // Extras Section
                  Text(t('menu_extras'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: List.generate(extras.length, (idx) {
                      final e = extras[idx];
                      return Chip(
                        label: Text('${e['name']} (+${e['price']})'),
                        deleteIcon: const Icon(Icons.close, size: 14),
                        onDeleted: () {
                          setDialogState(() {
                            extras.removeAt(idx);
                          });
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: extraNameController,
                          decoration: InputDecoration(hintText: t('menu_extra_hint'), border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: extraPriceController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(hintText: t('menu_variant_price'), border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEBE6F8), foregroundColor: const Color(0xFF5D3EBC), elevation: 0),
                        onPressed: () {
                          if (extraNameController.text.isNotEmpty) {
                            setDialogState(() {
                              extras.add({
                                'name': extraNameController.text.trim(),
                                'price': double.tryParse(extraPriceController.text) ?? 0.0,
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
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(t('menu_cancel')),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5D3EBC), foregroundColor: Colors.white),
              onPressed: () async {
                final name = nameController.text.trim();
                final price = double.tryParse(priceController.text) ?? 0.0;
                final desc = descController.text.trim();

                if (name.isEmpty || price <= 0.0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(t('menu_error_fill'))),
                  );
                  return;
                }

                double? oldPrice;
                if (isCampaign) {
                  oldPrice = double.tryParse(oldPriceController.text);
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
              child: Text(t('menu_save')),
            ),
          ],
        ),
      ),
    );
  }
}
