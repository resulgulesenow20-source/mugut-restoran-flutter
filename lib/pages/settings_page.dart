import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../translations/translations.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _cuisineController;
  late TextEditingController _phoneController;
  late TextEditingController _instagramController;
  late TextEditingController _websiteController;
  late TextEditingController _addressController;
  late TextEditingController _minOrderController;
  late TextEditingController _prepTimeController;

  // Selected visual
  Uint8List? _pickedImageBytes;
  String? _pickedImageName;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    final shop = Provider.of<AppProvider>(context, listen: false).shopInfo;
    _nameController = TextEditingController(text: shop?.restaurantName ?? '');
    _cuisineController = TextEditingController(text: shop?.cuisineType ?? '');
    _phoneController = TextEditingController(text: shop?.phone ?? '');
    _instagramController = TextEditingController(text: '@mugutgelsin'); // default or from firebase if added
    _websiteController = TextEditingController(text: 'www.mugutgelsin.com');
    _addressController = TextEditingController(text: shop?.address ?? '');
    _minOrderController = TextEditingController(text: shop?.minOrderAmount.toString() ?? '50.0');
    
    int prepTime = 30;
    if (shop != null && shop.deliveryTime.isNotEmpty) {
      final str = shop.deliveryTime.replaceAll(RegExp(r'[^0-9]'), '');
      if (str.isNotEmpty) {
        prepTime = int.tryParse(str) ?? 30;
      }
    }
    _prepTimeController = TextEditingController(text: prepTime.toString());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cuisineController.dispose();
    _phoneController.dispose();
    _instagramController.dispose();
    _websiteController.dispose();
    _addressController.dispose();
    _addressController.dispose();
    _minOrderController.dispose();
    _prepTimeController.dispose();
    super.dispose();
  }

  Future<void> _handleImagePick() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 500,
      maxHeight: 500,
      imageQuality: 70,
    );
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _pickedImageBytes = bytes;
        _pickedImageName = image.name;
      });
    }
  }

  Future<void> _handleImageUpload() async {
    if (_pickedImageBytes == null || _pickedImageName == null) return;
    
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final dataProvider = Provider.of<DataProvider>(context, listen: false);

    setState(() => _isUploadingImage = true);
    try {
      final downloadUrl = await dataProvider.uploadLogoOrCover(_pickedImageBytes!, _pickedImageName!, false);
      
      // Update shop info locally & in Firestore
      await appProvider.updateShopSettings({
        'coverUrl': downloadUrl,
        'cover': downloadUrl,
        'logoUrl': downloadUrl,
        'logo': downloadUrl,
      });

      setState(() {
        _pickedImageBytes = null;
        _pickedImageName = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resim başarıyla güncellendi! ✅')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hata: $e')),
      );
    } finally {
      setState(() => _isUploadingImage = false);
    }
  }

  Future<void> _handleSave() async {
    if (_formKey.currentState!.validate()) {
      final appProvider = Provider.of<AppProvider>(context, listen: false);
      try {
        final double minOrder = double.tryParse(_minOrderController.text) ?? 50.0;
        final settingsMap = {
          'restaurantName': _nameController.text.trim(),
          'cuisineType': _cuisineController.text.trim(),
          'address': _addressController.text.trim(),
          'minOrderAmount': minOrder,
          'minOrderValue': minOrder.toString(),
          'Minimum Sipariş Tutarı': minOrder,
          'instagram': _instagramController.text.trim(),
          'website': _websiteController.text.trim(),
          'avgPrepTime': int.tryParse(_prepTimeController.text) ?? 30,
          'deliveryTime': '${_prepTimeController.text.trim()} dk',
        };
        await appProvider.updateShopSettings(settingsMap);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ayarlar başarıyla kaydedildi! ✨')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);
    final shop = appProvider.shopInfo;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.settings, color: Color(0xFF5D3EBC)),
                      SizedBox(width: 8),
                      Text(
                        t('settings_title'),
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: Text(t('settings_save')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5D3EBC),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    onPressed: _handleSave,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Language Selection
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        "Dil Seçimi / Выбор языка",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _buildLangBtn(context, 'TM', 'tm', appProvider.language),
                          const SizedBox(width: 8),
                          _buildLangBtn(context, 'RU', 'ru', appProvider.language),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Image Section
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        t('settings_img_title'),
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 16),
                      // Visual cover
                      Container(
                        height: 100,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                          image: _pickedImageBytes != null
                              ? DecorationImage(image: MemoryImage(_pickedImageBytes!), fit: BoxFit.cover)
                              : (shop?.coverUrl != null && shop!.coverUrl.isNotEmpty)
                                  ? DecorationImage(image: NetworkImage(shop.coverUrl), fit: BoxFit.cover)
                                  : null,
                        ),
                        alignment: Alignment.center,
                        child: (_pickedImageBytes == null && (shop?.coverUrl == null || shop!.coverUrl.isEmpty))
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.camera_alt_outlined, size: 48, color: Colors.grey),
                                  SizedBox(height: 8),
                                  Text(t('settings_img_upload'), style: TextStyle(color: Colors.grey)),
                                ],
                              )
                            : _isUploadingImage
                                ? Container(
                                    color: Colors.black.withOpacity(0.5),
                                    child: const Center(
                                      child: CircularProgressIndicator(color: Colors.white),
                                    ),
                                  )
                                : null,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Dükanyň esasy suraty / Главное фото', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                SizedBox(height: 4),
                                Text(
                                  t('settings_img_desc'),
                                  style: TextStyle(color: Colors.grey, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          OutlinedButton(
                            onPressed: _isUploadingImage ? null : _handleImagePick,
                            child: Text(_pickedImageBytes != null ? t('settings_img_change') : t('settings_img_select')),
                          ),
                          if (_pickedImageBytes != null) ...[
                            const SizedBox(width: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5D3EBC), foregroundColor: Colors.white),
                              onPressed: _isUploadingImage ? null : _handleImageUpload,
                              child: Text(t('settings_img_update')),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Corporate Profile
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(t('settings_corp_profile'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(4)),
                            child: Row(
                              children: [
                                Icon(Icons.check_circle, size: 12, color: Colors.green.shade700),
                                const SizedBox(width: 4),
                                Text(t('settings_verified'), style: TextStyle(color: Colors.green.shade700, fontSize: 9, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Fields Grid
                      LayoutBuilder(
                        builder: (ctx, constraints) {
                          final columns = constraints.maxWidth > 600 ? 2 : 1;
                          return GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: columns,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: columns == 2 ? 3.5 : 4,
                            children: [
                              TextFormField(
                                controller: _nameController,
                                decoration: InputDecoration(labelText: t('settings_shop_name'), border: OutlineInputBorder()),
                                validator: (v) => v == null || v.isEmpty ? t('settings_shop_name_error') : null,
                              ),
                              TextFormField(
                                controller: _cuisineController,
                                decoration: InputDecoration(labelText: t('settings_cuisine'), border: OutlineInputBorder()),
                              ),
                              TextFormField(
                                controller: _phoneController,
                                decoration: InputDecoration(labelText: t('settings_phone'), border: OutlineInputBorder()),
                                readOnly: true,
                              ),
                              TextFormField(
                                controller: _instagramController,
                                decoration: const InputDecoration(labelText: 'Instagram', border: OutlineInputBorder()),
                              ),
                              TextFormField(
                                controller: _websiteController,
                                decoration: InputDecoration(labelText: t('settings_website'), border: OutlineInputBorder()),
                              ),
                              TextFormField(
                                controller: _addressController,
                                decoration: InputDecoration(labelText: t('settings_address'), border: OutlineInputBorder()),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Operations Section
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(t('settings_operations'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 16),
                      // Min order
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(t('settings_min_order'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          SizedBox(
                            width: 150,
                            child: TextFormField(
                              controller: _minOrderController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 32),
                      // Prep time
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(t('settings_prep_time'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          SizedBox(
                            width: 150,
                            child: TextFormField(
                              controller: _prepTimeController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Danger Zone
              Card(
                elevation: 0,
                color: Colors.red.shade50,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.red.shade100),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t('settings_danger_zone'),
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red.shade800),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        t('settings_danger_desc'),
                        style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.delete),
                        label: Text(t('settings_delete_account')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          elevation: 0,
                        ),
                        onPressed: () {
                          // Simple dialog
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Mugut Restoran Panel - v1.0.4',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _buildLangBtn(BuildContext context, String label, String value, String currentLang) {
    final active = currentLang == value;
    return InkWell(
      onTap: () => Provider.of<AppProvider>(context, listen: false).setLanguage(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF5D3EBC) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? const Color(0xFF5D3EBC) : Colors.grey.shade300),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : Colors.grey.shade800,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
