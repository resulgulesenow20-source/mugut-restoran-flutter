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

class _MenuPageState extends State<MenuPage> {
  final Map<String, String> _categoryMap = {
    'Tümü': 'categories_all',
    'Ana Yemekler': 'categories_main',
    'Ara Sıcaklar': 'categories_appetizers',
    'Tatlılar': 'categories_desserts',
    'İçecekler': 'categories_drinks',
  };
  String _activeCategory = 'Tümü';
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
      final matchesCategory = _activeCategory == 'Tümü' || item.category == _activeCategory;
      final matchesSearch = item.name.toLowerCase().contains(_searchQuery.toLowerCase());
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
                      child: Row(
                        children: _categoryMap.keys.map((catKey) {
                          final active = _activeCategory == catKey;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: ChoiceChip(
                              label: Text(t(_categoryMap[catKey]!)),
                              selected: active,
                              selectedColor: const Color(0xFFEBE6F8),
                              backgroundColor: Colors.grey.shade100,
                              labelStyle: TextStyle(
                                color: active ? const Color(0xFF5D3EBC) : Colors.grey.shade700,
                                fontWeight: active ? FontWeight.bold : FontWeight.normal,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: BorderSide(color: active ? const Color(0xFF5D3EBC) : Colors.transparent),
                              ),
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() {
                                    _activeCategory = catKey;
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
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        item.category,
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
                      '${item.price.toStringAsFixed(2)} TL',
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
    
    String category = editingProduct?.category ?? (_activeCategory == 'Ählisi / Все' ? 'Esasy Naharlar / Главные блюда' : _activeCategory);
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
                  DropdownButtonFormField<String>(
                    value: category,
                    decoration: InputDecoration(labelText: t('menu_product_category'), border: const OutlineInputBorder()),
                    items: [
                      DropdownMenuItem(value: 'Ana Yemekler', child: Text(t('categories_main'))),
                      DropdownMenuItem(value: 'Ara Sıcaklar', child: Text(t('categories_appetizers'))),
                      DropdownMenuItem(value: 'Tatlılar', child: Text(t('categories_desserts'))),
                      DropdownMenuItem(value: 'İçecekler', child: Text(t('categories_drinks'))),
                    ],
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
