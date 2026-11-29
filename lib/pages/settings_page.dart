import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../widgets/brand_logo.dart';
import '../translations/translations.dart';
import '../models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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
  late TextEditingController _ratingController;
  late TextEditingController _deliveryTimeController;
  late TextEditingController _deliveryFeeController;
  bool _isFreeDelivery = true;

  late TextEditingController _cityFareController;
  late TextEditingController _outOfCityFareController;
  late TextEditingController _nightFareController;
  late TextEditingController _carModelController;
  late TextEditingController _carPlateController;

  Uint8List? _pickedImageBytes;
  String? _pickedImageName;
  bool _isUploadingImage = false;
  bool _isSaving = false;

  static const Map<String, List<String>> _turkmenistanRegions = {
    'Balkan': [
      'Balkanabat',
      'Türkmenbaşy',
      'Serdar',
      'Bereket',
      'Etrek',
      'Magtymguly',
      'Esenguly',
      'Garabogaz',
      'Hazar',
    ],
    'Aşgabat': [
      'Bagtyýarlyk',
      'Berkararlyk',
      'Büzmeýin',
      'Köpetdag',
    ],
    'Ahal': [
      'Ak bugdaý',
      'Bäherden',
      'Gökdepe',
      'Kaka',
      'Sarahs',
      'Tejen',
      'Babadaýhan',
    ],
    'Mary': [
      'Mary',
      'Baýramaly',
      'Murgap',
      'Sakarçäge',
      'Türkmengala',
      'Ýolöten',
      'Wekilbazar',
      'Tagtabazar',
    ],
    'Lebap': [
      'Türkmenabat',
      'Saýat',
      'Çärjew',
      'Dänew',
      'Darganata',
      'Kerki',
      'Hojambaz',
      'Halaç',
      'Köýtendag',
    ],
    'Daşoguz': [
      'Daşoguz',
      'Akdepe',
      'Boldumsaz',
      'Görogly',
      'Gubadag',
      'Gurbansoltan Eje',
      'Köneürgenç',
      'Saparmyrat Türkmenbaşy',
      'Ruhybelent',
      'S.A.Nyýazow',
    ],
  };

  String _selectedRegion = 'Balkan';
  String _selectedCity = 'Balkanabat';
  List<String> _selectedDistricts = [];

  final List<String> _cuisineOptions = [
    'Kafe we restoran',
    'Fast Food & Burger',
    'Milli Tagamlar',
    'Pizza & Pasta',
    'Kofe & Süjji Tagamlar',
    'Kebap & Şaşlyk',
  ];

  @override
  void initState() {
    super.initState();
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final shop = appProvider.shopInfo;
    final defaultName = appProvider.isTaxiMode ? 'Gelsin Taxi' : 'lezzet kafe';
    final defaultCuisine = appProvider.isTaxiMode ? 'Taksi Hyzmaty' : 'Kafe we restoran';
    _nameController = TextEditingController(text: shop?.restaurantName.isNotEmpty == true ? shop!.restaurantName : defaultName);
    _cuisineController = TextEditingController(text: shop?.cuisineType.isNotEmpty == true ? shop!.cuisineType : defaultCuisine);
    _phoneController = TextEditingController(text: shop?.phone.isNotEmpty == true ? shop!.phone : '+993 65 12 34 56');
    _instagramController = TextEditingController(text: '@gelsin.tm');
    _websiteController = TextEditingController(text: 'www.gelsin.tm');
    _addressController = TextEditingController(text: shop?.address.isNotEmpty == true ? shop!.address : 'Magtymguly şaýoly, Balkanabat');
    _minOrderController = TextEditingController(text: (shop?.minOrderAmount ?? 0.0).toInt().toString());

    // Sebit we Şäher sazlamalary
    final initialRegion = shop?.region?.isNotEmpty == true ? shop!.region! : 'Balkan';
    _selectedRegion = _turkmenistanRegions.containsKey(initialRegion) ? initialRegion : 'Balkan';
    final districtList = _turkmenistanRegions[_selectedRegion] ?? ['Balkanabat'];
    final initialCity = shop?.city?.isNotEmpty == true ? shop!.city! : districtList.first;
    _selectedCity = districtList.contains(initialCity) ? initialCity : districtList.first;
    if (shop != null && shop.deliveryDistricts.isNotEmpty) {
      _selectedDistricts = List<String>.from(shop.deliveryDistricts);
    } else {
      _selectedDistricts = [_selectedCity];
    }

    _cityFareController = TextEditingController(text: (shop?.cityFare ?? 15.0).toStringAsFixed(0));
    _outOfCityFareController = TextEditingController(text: (shop?.outOfCityFare ?? 30.0).toStringAsFixed(0));
    _nightFareController = TextEditingController(text: (shop?.nightFare ?? 20.0).toStringAsFixed(0));
    _carModelController = TextEditingController(text: shop?.carModel.isNotEmpty == true ? shop!.carModel : 'Toyota Corolla');
    _carPlateController = TextEditingController(text: shop?.carPlate.isNotEmpty == true ? shop!.carPlate : '10 AG 777');

    int prepTime = 30;
    if (shop != null && shop.deliveryTime.isNotEmpty) {
      final str = shop.deliveryTime.replaceAll(RegExp(r'[^0-9]'), '');
      if (str.isNotEmpty) {
        prepTime = int.tryParse(str) ?? 30;
      }
    }
    _prepTimeController = TextEditingController(text: prepTime.toString());

    final currentRating = shop?.rating ?? 5.0;
    _ratingController = TextEditingController(text: currentRating == 0.0 ? '5.0' : currentRating.toStringAsFixed(1));

    _deliveryTimeController = TextEditingController(
      text: shop?.deliveryTime.isNotEmpty == true ? shop!.deliveryTime : '30-45 min',
    );

    final currentFee = shop?.deliveryFee ?? 0.0;
    _isFreeDelivery = currentFee == 0.0;
    _deliveryFeeController = TextEditingController(text: currentFee > 0 ? currentFee.toInt().toString() : '0');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cuisineController.dispose();
    _phoneController.dispose();
    _instagramController.dispose();
    _websiteController.dispose();
    _addressController.dispose();
    _minOrderController.dispose();
    _prepTimeController.dispose();
    _ratingController.dispose();
    _deliveryTimeController.dispose();
    _deliveryFeeController.dispose();
    _cityFareController.dispose();
    _outOfCityFareController.dispose();
    _nightFareController.dispose();
    _carModelController.dispose();
    _carPlateController.dispose();
    super.dispose();
  }

  Future<void> _handleImagePick() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _pickedImageBytes = bytes;
        _pickedImageName = image.name;
      });
      await _handleImageUpload();
    }
  }

  Future<void> _handleImageUpload() async {
    if (_pickedImageBytes == null || _pickedImageName == null) return;

    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final dataProvider = Provider.of<DataProvider>(context, listen: false);

    setState(() => _isUploadingImage = true);
    try {
      final downloadUrl = await dataProvider.uploadLogoOrCover(_pickedImageBytes!, _pickedImageName!, false);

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

      if (mounted) {
        final lang = appProvider.language;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppTranslations.translate('settings_img_success', lang)),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final currentLang = Provider.of<AppProvider>(context, listen: false).language;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(currentLang == 'ru' ? 'Ошибка: $e' : 'Ýalňyşlyk: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploadingImage = false);
      }
    }
  }

  Future<void> _handleSave() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSaving = true);
      final appProvider = Provider.of<AppProvider>(context, listen: false);
      try {
        final double feeVal = _isFreeDelivery ? 0.0 : (double.tryParse(_deliveryFeeController.text) ?? 0.0);
        final String deliveryTimeStr = _deliveryTimeController.text.trim().isNotEmpty
            ? _deliveryTimeController.text.trim()
            : '30-45 min';

        final settingsMap = {
          'restaurantName': appProvider.shopInfo?.restaurantName.isNotEmpty == true ? appProvider.shopInfo!.restaurantName : _nameController.text.trim(),
          'cuisineType': _cuisineController.text.trim(),
          if (appProvider.isTaxiMode) 'businessType': 'taxi',
          if (appProvider.isTaxiMode) 'isTaxi': true,
          if (appProvider.isTaxiMode) ...{
            'cityFare': double.tryParse(_cityFareController.text) ?? 15.0,
            'standartPrice': double.tryParse(_cityFareController.text) ?? 15.0,
            'deliveryFee': double.tryParse(_cityFareController.text) ?? 15.0,
            'price': double.tryParse(_cityFareController.text) ?? 15.0,
            'priceEstimate': '${(double.tryParse(_cityFareController.text) ?? 15.0).toInt()} TMT',
            'outOfCityFare': double.tryParse(_outOfCityFareController.text) ?? 30.0,
            'nightFare': double.tryParse(_nightFareController.text) ?? 20.0,
            'carModel': _carModelController.text.trim(),
            'carPlate': _carPlateController.text.trim(),
          },
          if (!appProvider.isTaxiMode) ...{
            'deliveryFee': feeVal,
            'teslimatUcreti': feeVal,
            'isFreeDelivery': _isFreeDelivery,
          },
          if (appProvider.isWaterMode) 'businessType': 'su',
          if (appProvider.isWaterMode) 'isWater': true,
          if (appProvider.isMarketMode) 'businessType': 'market',
          'region': _selectedRegion,
          'city': _selectedCity,
          'deliveryDistricts': _selectedDistricts.isNotEmpty ? _selectedDistricts : [_selectedCity],
          'address': _addressController.text.trim(),
          'phone': appProvider.shopInfo?.phone.isNotEmpty == true ? appProvider.shopInfo!.phone : _phoneController.text.trim(),
          'instagram': _instagramController.text.trim(),
          'website': _websiteController.text.trim(),
          'deliveryTime': deliveryTimeStr,
        };
        await appProvider.updateShopSettings(settingsMap);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(appProvider.language == 'ru' ? 'Настройки успешно сохранены! ✨' : 'Sazlamalar üstünlikli ýatda saklandy! ✨'),
              backgroundColor: const Color(0xFF5B21B6),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          final currentLang = Provider.of<AppProvider>(context, listen: false).language;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(currentLang == 'ru' ? 'Ошибка: $e' : 'Ýalňyşlyk: $e'), backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isSaving = false);
        }
      }
    }
  }

  void _showRequestChangeDialog(BuildContext context, ShopModel? shop) {
    if (shop == null) return;
    final isRu = Provider.of<AppProvider>(context, listen: false).language == 'ru';
    final nameCtrl = TextEditingController(text: shop.restaurantName);
    final phoneCtrl = TextEditingController(text: shop.phone);
    final reasonCtrl = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE9FE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.storefront_rounded, color: Color(0xFF6D28D9), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isRu ? 'Запрос на изменение данных' : 'Maglumatlary Üýtgetmek Talaby',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFF6D28D9)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isRu
                                  ? 'Имя ресторана и номер телефона защищены. Запрос поступит в панель администратора, после подтверждения данные обновятся автоматически.'
                                  : 'Restoran ady we telefon belgisi howpsuzlyk üçin berkidilendir. Ugradylan talap admin paneline düşer we tassyklanyndan soň derrew täzelener.',
                              style: const TextStyle(color: Color(0xFF475569), fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: isRu ? 'Новое название ресторана' : 'Täze Restoran / Mağaza Ady',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        prefixIcon: const Icon(Icons.business_rounded, size: 20),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: isRu ? 'Новый номер телефона' : 'Täze Telefon Belgisi',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        prefixIcon: const Icon(Icons.phone_rounded, size: 20),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: reasonCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: isRu ? 'Причина / Примечание (необязательно)' : 'Sebäbi / Düşündiriş (Gerek bolsa)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        prefixIcon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                child: Text(isRu ? 'Отмена' : 'Bes et', style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
              ),
              ElevatedButton.icon(
                icon: isSubmitting
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded, size: 16),
                label: Text(isRu ? 'Отправить запрос' : 'Talebi Ugrat'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6D28D9),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final newName = nameCtrl.text.trim();
                        final newPhone = phoneCtrl.text.trim();
                        if (newName.isEmpty && newPhone.isEmpty) {
                          return;
                        }
                        setDialogState(() => isSubmitting = true);
                        try {
                          final appProvider = Provider.of<AppProvider>(context, listen: false);
                          await FirebaseFirestore.instance.collection('DukkanTalepleri').add({
                            'shopId': shop.mugutId,
                            'shopDocId': appProvider.shopDocId ?? shop.phone,
                            'currentName': shop.restaurantName,
                            'requestedName': newName,
                            'currentPhone': shop.phone,
                            'requestedPhone': newPhone,
                            'reason': reasonCtrl.text.trim(),
                            'status': 'pending',
                            'createdAt': FieldValue.serverTimestamp(),
                            'updatedAt': FieldValue.serverTimestamp(),
                          });
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(isRu
                                    ? 'Запрос успешно отправлен администратору!'
                                    : 'Talap üstünlikli ugradyldy! Admin tassyklanyndan soň güýje girer.'),
                                backgroundColor: const Color(0xFF10B981),
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => isSubmitting = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Ýalňyşlyk: $e'), backgroundColor: Colors.red),
                            );
                          }
                        }
                      },
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final shop = appProvider.shopInfo;
    final lang = appProvider.language;
    String t(String key) => AppTranslations.translate(key, appProvider.language);

    if (shop != null && shop.restaurantName.isNotEmpty && _nameController.text != shop.restaurantName) {
      _nameController.text = shop.restaurantName;
    }
    if (shop != null && shop.phone.isNotEmpty && _phoneController.text != shop.phone) {
      _phoneController.text = shop.phone;
    }

    return Container(
      color: const Color(0xFFF8FAFC),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ==========================================
              // 1. SAVE BUTTON ROW
              // ==========================================
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    icon: _isSaving
                        ? const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined, size: 14),
                    label: const Text(
                      'Ýatda sakla',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B21B6),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    onPressed: _isSaving ? null : _handleSave,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ==========================================
              // 4. CARD: Mağaza Görseli (Taksi için gereksiz olduğundan gizlendi)
              // ==========================================
              if (!appProvider.isTaxiMode) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE9FE),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.image_outlined,
                            color: Color(0xFF6D28D9),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          t('settings_img_section'),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Cover Banner Image with Floating Edit Camera Badge
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            height: 70,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: _isUploadingImage
                                ? const Center(
                                    child: CircularProgressIndicator(color: Color(0xFF5B21B6)),
                                  )
                                : _pickedImageBytes != null
                                    ? Image.memory(
                                        _pickedImageBytes!,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                      )
                                    : (shop?.coverUrl.isNotEmpty == true)
                                        ? Image.network(
                                            shop!.coverUrl,
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            errorBuilder: (ctx, err, stack) => _buildDefaultPizzaCover(),
                                          )
                                        : _buildDefaultPizzaCover(),
                          ),
                        ),
                        // Small floating camera badge on cover
                        Positioned(
                          bottom: 6,
                          right: 6,
                          child: Material(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(20),
                            child: InkWell(
                              onTap: _isUploadingImage ? null : _handleImagePick,
                              borderRadius: BorderRadius.circular(20),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 13),
                                    const SizedBox(width: 4),
                                    Text(
                                      t('settings_change_btn'),
                                      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Bottom info & Sleek Half-Sized Compact Button
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            t('settings_img_hint'),
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF94A3B8),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Compact, half-sized elegant button
                        Material(
                          color: const Color(0xFFF5F3FF),
                          borderRadius: BorderRadius.circular(8),
                          child: InkWell(
                            onTap: _isUploadingImage ? null : _handleImagePick,
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFDDD6FE), width: 1),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.upload_rounded, size: 13, color: Color(0xFF6D28D9)),
                                  const SizedBox(width: 5),
                                  Text(
                                    t('settings_img_change'),
                                    style: TextStyle(
                                      color: Color(0xFF6D28D9),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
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
              const SizedBox(height: 16),
            ],

              // ==========================================
              // 5. CARD: Kurumsal Profil
              // ==========================================
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE9FE),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.business_outlined,
                            color: Color(0xFF6D28D9),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          appProvider.isTaxiMode
                              ? (appProvider.language == 'ru' ? 'Профиль такси' : 'Taksi Profili')
                              : 'Kurumsal profil',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // StreamBuilder for active pending update request
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('DukkanTalepleri')
                          .where('shopId', isEqualTo: shop?.mugutId ?? '')
                          .where('status', isEqualTo: 'pending')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                          final reqData = snapshot.data!.docs.first.data() as Map<String, dynamic>;
                          final reqName = reqData['requestedName']?.toString() ?? '';
                          final reqPhone = reqData['requestedPhone']?.toString() ?? '';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFF59E0B)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.hourglass_top_rounded, color: Color(0xFFD97706), size: 22),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        lang == 'ru' ? 'Запрос на изменение на рассмотрении' : 'Tassyklama garaşylýan talabyňyz bar',
                                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF92400E), fontSize: 13),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${reqName.isNotEmpty ? "Täze ad: $reqName  " : ""}${reqPhone.isNotEmpty ? "Täze telefon: $reqPhone" : ""}',
                                        style: const TextStyle(color: Color(0xFFB45309), fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF59E0B),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    lang == 'ru' ? 'В ожидании' : 'Garaşylýar',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),

                    // Input 1: Mağaza / Taksi Adı (Read-only with Lock icon & Change Request button)
                    _buildInputField(
                      label: appProvider.isTaxiMode
                          ? (appProvider.language == 'ru' ? 'Название службы такси / Водитель' : 'Taksi Şirketiniň / Sürüjiniň Ady')
                          : t('settings_shop_name'),
                      controller: _nameController,
                      readOnly: true,
                      suffixIcon: Tooltip(
                        message: lang == 'ru' ? 'Имя защищено' : 'Ady howpsuzlyk üçin gulply',
                        child: const Icon(Icons.lock_outline_rounded, color: Color(0xFF64748B), size: 18),
                      ),
                      validator: (v) => v == null || v.isEmpty ? t('settings_shop_name_required') : null,
                    ),
                    const SizedBox(height: 8),

                    // Talep Ugrat Butonu
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InkWell(
                        onTap: () => _showRequestChangeDialog(context, shop),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F3FF),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFDDD6FE)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.edit_note_rounded, color: Color(0xFF6D28D9), size: 18),
                              const SizedBox(width: 6),
                              Text(
                                lang == 'ru' ? 'Запросить смену названия или номера' : 'Ady ýa-da telefon belgisini üýtgetmek üçin talap ugrat',
                                style: const TextStyle(
                                  color: Color(0xFF6D28D9),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (appProvider.isTaxiMode) ...[
                      // Taksi için sadece doğrudan telefon numarası
                      _buildInputField(
                        label: appProvider.language == 'ru' ? 'Номер телефона' : 'Telefon belgisi',
                        controller: _phoneController,
                        readOnly: true,
                        suffixIcon: Tooltip(
                          message: lang == 'ru' ? 'Номер защищен' : 'Telefon belgisi howpsuzlyk üçin gulply',
                          child: const Icon(Icons.lock_outline_rounded, color: Color(0xFF64748B), size: 18),
                        ),
                      ),
                    ] else ...[
                      // Input 2 & 3: Kategori (Dropdown) & Telefon (Row)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildDropdownField(
                              label: 'Kategoriýa',
                              value: _cuisineOptions.contains(_cuisineController.text)
                                  ? _cuisineController.text
                                  : _cuisineOptions.first,
                              items: _cuisineOptions,
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _cuisineController.text = val);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildInputField(
                              label: 'Telefon belgisi',
                              controller: _phoneController,
                              readOnly: true,
                              suffixIcon: Tooltip(
                                message: lang == 'ru' ? 'Номер защищен' : 'Telefon belgisi howpsuzlyk üçin gulply',
                                child: const Icon(Icons.lock_outline_rounded, color: Color(0xFF64748B), size: 18),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Input 4: Adres with Map Pin Icon
                      _buildInputField(
                        label: 'Salgy',
                        controller: _addressController,
                        suffixIcon: const Icon(
                          Icons.location_on_outlined,
                          color: Color(0xFF6D28D9),
                          size: 20,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ==========================================
              // 5.5 CARD: Sebit we Hyzmat Bölgeleri (Hizmet Alanı)
              // ==========================================
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0E7FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.map_rounded,
                            color: Color(0xFF4338CA),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lang == 'ru' ? 'Регион и Зоны Обслуживания' : 'Sebit we Hyzmat Bölgeleri',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                lang == 'ru'
                                    ? 'Выберите регион и районы, где будет отображаться ваш магазин/служба'
                                    : 'Dükanyňyzyň/hyzmatyňyzyň mobil goşundysynda haýsy sebitlerde çykmagyny isleýändigiňizi saýlaň',
                                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: _buildDropdownField(
                            label: lang == 'ru' ? 'Велаят / Регион' : 'Welaýat / Sebit',
                            value: _selectedRegion,
                            items: _turkmenistanRegions.keys.toList(),
                            onChanged: (val) {
                              if (val != null && val != _selectedRegion) {
                                setState(() {
                                  _selectedRegion = val;
                                  final newDistricts = _turkmenistanRegions[val] ?? [];
                                  _selectedCity = newDistricts.isNotEmpty ? newDistricts.first : val;
                                  _selectedDistricts = [_selectedCity];
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildDropdownField(
                            label: lang == 'ru' ? 'Основной город' : 'Esasy şäher / Merkez',
                            value: _selectedCity,
                            items: _turkmenistanRegions[_selectedRegion] ?? [_selectedCity],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _selectedCity = val;
                                  if (!_selectedDistricts.contains(val)) {
                                    _selectedDistricts.add(val);
                                  }
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Hizmet Verilen İlçeler Seçimi (Multi-select Chips)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          lang == 'ru' ? 'Районы обслуживания (доставки):' : 'Hyzmat berilýän etraplar (eltip bermek):',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF334155),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            final allDist = _turkmenistanRegions[_selectedRegion] ?? [];
                            setState(() {
                              if (_selectedDistricts.length == allDist.length) {
                                _selectedDistricts = [_selectedCity];
                              } else {
                                _selectedDistricts = List<String>.from(allDist);
                              }
                            });
                          },
                          child: Text(
                            _selectedDistricts.length == (_turkmenistanRegions[_selectedRegion]?.length ?? 0)
                                ? (lang == 'ru' ? 'Только центр' : 'Diňe merkez')
                                : (lang == 'ru' ? 'Выбрать все' : 'Hemmesini saýla'),
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: (_turkmenistanRegions[_selectedRegion] ?? []).map((district) {
                        final isSelected = _selectedDistricts.contains(district);
                        return FilterChip(
                          label: Text(district),
                          selected: isSelected,
                          selectedColor: const Color(0xFFEDE9FE),
                          checkmarkColor: const Color(0xFF6D28D9),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? const Color(0xFF6D28D9) : const Color(0xFF475569),
                          ),
                          backgroundColor: const Color(0xFFF8FAFC),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(
                              color: isSelected ? const Color(0xFF8B5CF6) : const Color(0xFFE2E8F0),
                            ),
                          ),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                if (!_selectedDistricts.contains(district)) {
                                  _selectedDistricts.add(district);
                                }
                              } else {
                                if (_selectedDistricts.length > 1) {
                                  _selectedDistricts.remove(district);
                                }
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ==========================================
              // 6. CARD: Operasyonel / Taksi Ayarları
              // ==========================================
              if (appProvider.isTaxiMode)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.local_taxi_rounded,
                              color: Color(0xFFD97706),
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            lang == 'ru' ? 'Тарифы такси и Автомобиль' : 'Taksi nyrhlary we Ulag maglumatlary',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildInputField(
                              label: lang == 'ru' ? 'Стандартный тариф (ТМТ)' : 'Şäher içi standart (TMT)',
                              controller: _cityFareController,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildInputField(
                              label: lang == 'ru' ? 'Загородный тариф (ТМТ)' : 'Şäher daşy nyrh (TMT)',
                              controller: _outOfCityFareController,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildInputField(
                              label: lang == 'ru' ? 'Ночной тариф (ТМТ)' : 'Gijeki tarife (TMT)',
                              controller: _nightFareController,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildInputField(
                              label: lang == 'ru' ? 'Модель авто' : 'Ulag modeli',
                              controller: _carModelController,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildInputField(
                        label: lang == 'ru' ? 'Номерной знак авто' : 'Ulag belgisi (Nomeri)',
                        controller: _carPlateController,
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEDE9FE),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.tune_rounded,
                              color: Color(0xFF6D28D9),
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Operasion sazlamalar',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildInputField(
                        label: t('settings_delivery_time'),
                        controller: _deliveryTimeController,
                      ),
                      const SizedBox(height: 14),
                      // Teslimat Tölegi: Mugt ýa-da Tölegli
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
                            Text(
                              t('settings_delivery_fee'),
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF1E293B)),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () {
                                      setState(() {
                                        _isFreeDelivery = true;
                                        _deliveryFeeController.text = '0';
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                                      decoration: BoxDecoration(
                                        color: _isFreeDelivery ? const Color(0xFFDCFCE7) : Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: _isFreeDelivery ? const Color(0xFF16A34A) : const Color(0xFFCBD5E1),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            _isFreeDelivery ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                                            size: 16,
                                            color: _isFreeDelivery ? const Color(0xFF16A34A) : Colors.grey,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            t('settings_free_delivery'),
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12.5,
                                              color: _isFreeDelivery ? const Color(0xFF166534) : const Color(0xFF475569),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: InkWell(
                                    onTap: () {
                                      setState(() {
                                        _isFreeDelivery = false;
                                        if (_deliveryFeeController.text == '0' || _deliveryFeeController.text.isEmpty) {
                                          _deliveryFeeController.text = '10';
                                        }
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                                      decoration: BoxDecoration(
                                        color: !_isFreeDelivery ? const Color(0xFFFEF3C7) : Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: !_isFreeDelivery ? const Color(0xFFD97706) : const Color(0xFFCBD5E1),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            !_isFreeDelivery ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                                            size: 16,
                                            color: !_isFreeDelivery ? const Color(0xFFD97706) : Colors.grey,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            t('settings_paid_delivery'),
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12.5,
                                              color: !_isFreeDelivery ? const Color(0xFF92400E) : const Color(0xFF475569),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (!_isFreeDelivery) ...[
                              const SizedBox(height: 12),
                              _buildInputField(
                                label: t('settings_delivery_fee'),
                                controller: _deliveryFeeController,
                                keyboardType: TextInputType.number,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),

              // ==========================================
              // 7. CARD: Danger Zone
              // ==========================================
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFEE2E2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('settings_danger_zone_title'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFDC2626),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      t('settings_danger_subtext'),
                      style: TextStyle(color: Color(0xFFB91C1C), fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        side: const BorderSide(color: Color(0xFFDC2626)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(t('settings_support_contact'))),
                        );
                      },
                      child: Text(t('settings_suspend_btn'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
              const Center(
                child: GelsinLogo(
                  fontSize: 20,
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'v1.2.0',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    bool readOnly = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: readOnly ? const Color(0xFFF8FAFC) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          TextFormField(
            controller: controller,
            readOnly: readOnly,
            keyboardType: keyboardType,
            validator: validator,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
              border: InputBorder.none,
              suffixIcon: suffixIcon != null
                  ? Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: suffixIcon,
                    )
                  : null,
              suffixIconConstraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : items.first,
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Color(0xFF64748B),
                size: 20,
              ),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0F172A),
              ),
              onChanged: onChanged,
              items: items.map((item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(
                    item,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDefaultPizzaCover() {
    return Image.network(
      'https://images.unsplash.com/photo-1513104890138-7c749659a591?q=80&w=800&auto=format&fit=crop',
      fit: BoxFit.cover,
      width: double.infinity,
      errorBuilder: (ctx, err, stack) => Container(
        color: const Color(0xFFF1F5F9),
        child: const Center(
          child: Icon(Icons.restaurant, color: Color(0xFF94A3B8), size: 40),
        ),
      ),
    );
  }
}
