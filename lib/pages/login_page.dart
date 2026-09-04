import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../translations/translations.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  String _phoneNumber = '';
  String _step = 'phone'; // 'phone' or 'shop'
  bool _isLoading = false;

  // Shop registration state
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ownerController = TextEditingController();
  final _addressController = TextEditingController();
  final _taxController = TextEditingController();
  String _cuisineType = 'Fast Food';
  String _region = 'Aşgabat';
  double _latitude = 37.96;
  double _longitude = 58.326;

  void _handleNumberClick(String num) {
    if (_phoneNumber.length < 8) {
      setState(() {
        _phoneNumber += num;
      });
    }
  }

  void _handleClear() {
    setState(() {
      _phoneNumber = '';
    });
  }

  void _handleBackspace() {
    if (_phoneNumber.isNotEmpty) {
      setState(() {
        _phoneNumber = _phoneNumber.substring(0, _phoneNumber.length - 1);
      });
    }
  }

  Future<void> _handleLogin() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);

    if (_phoneNumber.length >= 8) {
      setState(() => _isLoading = true);
      try {
        final fullPhone = '+993$_phoneNumber';
        final exists = await appProvider.checkShopExists(fullPhone);

        if (exists) {
          await appProvider.handleLogin(fullPhone, {});
        } else {
          setState(() {
            _step = 'shop';
          });
        }
      } catch (e) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Hata'),
            content: Text(e.toString()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tamam'),
              ),
            ],
          ),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t('phone_error'))),
      );
    }
  }

  Future<void> _handleShopSubmit() async {
    if (_formKey.currentState!.validate()) {
      final appProvider = Provider.of<AppProvider>(context, listen: false);
      setState(() => _isLoading = true);
      try {
        final fullPhone = '+993$_phoneNumber';
        final shopData = {
          'restaurantName': _nameController.text.trim(),
          'ownerName': _ownerController.text.trim(),
          'address': _addressController.text.trim(),
          'taxNumber': _taxController.text.trim(),
          'cuisineType': _cuisineType,
          'region': _region,
          'latitude': _latitude,
          'longitude': _longitude,
        };
        await appProvider.handleLogin(fullPhone, shopData);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Kayıt oluşturulamadı: $e')),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ownerController.dispose();
    _addressController.dispose();
    _taxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final lang = appProvider.language;
    final isWaiting = appProvider.isWaitingApproval;
    final shop = appProvider.shopInfo;

    String t(String key, {Map<String, String>? params}) =>
        AppTranslations.translate(key, lang, params: params);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 450,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
            padding: const EdgeInsets.all(32.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Header logo & Language switcher
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Small Logo Icon
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEBE6F8),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.restaurant_menu,
                        color: Color(0xFF5D3EBC),
                        size: 24,
                      ),
                    ),
                    // Language buttons
                    Row(
                      children: [
                        _buildLangBtn('TM', 'tm', lang),
                        const SizedBox(width: 4),
                        _buildLangBtn('RU', 'ru', lang),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                if (isWaiting) ...[
                  _buildWaitingScreen(t, shop)
                ] else if (_step == 'phone') ...[
                  _buildPhoneScreen(t)
                ] else ...[
                  _buildShopRegisterScreen(t)
                ],

                const SizedBox(height: 24),
                // Footer
                Text(
                  t('login_footer'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLangBtn(String label, String value, String currentLang) {
    final active = currentLang == value;
    return InkWell(
      onTap: () => Provider.of<AppProvider>(context, listen: false).setLanguage(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF5D3EBC) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: active ? const Color(0xFF5D3EBC) : Colors.grey.shade300),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : Colors.grey.shade700,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildWaitingScreen(String Function(String, {Map<String, String>? params}) t, ShopModel? shop) {
    return Column(
      children: [
        const SizedBox(height: 20),
        Stack(
          alignment: Alignment.center,
          children: [
            // Pulse circle animation placeholder (using circular progress or custom widget)
            SizedBox(
              width: 80,
              height: 80,
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(const Color(0xFF5D3EBC).withOpacity(0.3)),
                strokeWidth: 2,
              ),
            ),
            const Icon(
              Icons.security,
              color: Color(0xFF5D3EBC),
              size: 40,
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          t('waiting_approval'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Color(0xFF5D3EBC)),
        ),
        const SizedBox(height: 16),
        Text(
          t('waiting_message', params: {
            'name': shop?.ownerName ?? '...',
            'restaurant': shop?.restaurantName ?? '...'
          }),
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade700, fontSize: 14, height: 1.5),
        ),
        const SizedBox(height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3EBC)),
            ),
            const SizedBox(width: 12),
            Text(
              t('checking'),
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 24),
        TextButton(
          onPressed: () => Provider.of<AppProvider>(context, listen: false).handleLogout(),
          child: const Text('Geri Dön', style: TextStyle(color: Colors.red)),
        ),
      ],
    );
  }

  Widget _buildPhoneScreen(String Function(String) t) {
    final keypadKeys = [
      '1', '2', '3',
      '4', '5', '6',
      '7', '8', '9',
      'C', '0', 'backspace'
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t('login_title'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 28, letterSpacing: 1.5, color: Color(0xFF5D3EBC)),
        ),
        Text(
          t('login_subtitle'),
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
        ),
        const SizedBox(height: 32),

        // Phone Input Display
        Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F3F5),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t('phone_label'),
                style: TextStyle(color: Colors.grey.shade600, fontSize: 11, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text(
                    '+993 ',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black87),
                  ),
                  Text(
                    _phoneNumber.isEmpty ? ' ' : _phoneNumber,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, letterSpacing: 1.5),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Keypad Grid
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.5,
          ),
          itemCount: keypadKeys.length,
          itemBuilder: (ctx, idx) {
            final val = keypadKeys[idx];
            if (val == 'backspace') {
              return Material(
                color: const Color(0xFFE9ECEF),
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  onTap: _handleBackspace,
                  borderRadius: BorderRadius.circular(8),
                  child: const Center(child: Icon(Icons.backspace_outlined)),
                ),
              );
            }
            if (val == 'C') {
              return Material(
                color: const Color(0xFFEBE6F8),
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  onTap: _handleClear,
                  borderRadius: BorderRadius.circular(8),
                  child: const Center(
                    child: Text(
                      'C',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Color(0xFF5D3EBC)),
                    ),
                  ),
                ),
              );
            }
            return Material(
              color: const Color(0xFFE9ECEF),
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                onTap: () => _handleNumberClick(val),
                borderRadius: BorderRadius.circular(8),
                child: Center(
                  child: Text(
                    val,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 24),

        ElevatedButton(
          onPressed: _isLoading ? null : _handleLogin,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF5D3EBC),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            elevation: 0,
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(
                  t('continue'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
        ),
      ],
    );
  }

  void _openMapSelectionDialog(String Function(String) t) {
    LatLng tempLocation = LatLng(_latitude, _longitude);
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return Dialog(
              insetPadding: EdgeInsets.zero,
              child: SizedBox(
                width: MediaQuery.of(context).size.width,
                height: MediaQuery.of(context).size.height,
                child: Stack(
                  children: [
                    FlutterMap(
                      options: MapOptions(
                        initialCenter: tempLocation,
                        initialZoom: 15.0,
                        onTap: (tapPosition, point) {
                          setStateDialog(() {
                            tempLocation = point;
                          });
                        },
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
                          subdomains: const ['a', 'b', 'c', 'd'],
                          userAgentPackageName: 'com.mugutgelsin.mugut_restoran_flutter',
                          maxZoom: 20,
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: tempLocation,
                              width: 50,
                              height: 50,
                              alignment: Alignment.topCenter,
                              child: const Icon(Icons.location_pin, color: Color(0xFF5B21B6), size: 42),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Positioned(
                      top: 40,
                      left: 16,
                      child: CircleAvatar(
                        backgroundColor: Colors.white,
                        child: IconButton(
                          icon: const Icon(Icons.close, color: Colors.black),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 40,
                      left: 20,
                      right: 20,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5D3EBC),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        onPressed: () {
                          setState(() {
                            _latitude = tempLocation.latitude;
                            _longitude = tempLocation.longitude;
                          });
                          Navigator.pop(context);
                        },
                        child: Text(t('login_map_button'), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  Widget _buildShopRegisterScreen(String Function(String) t) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t('login_shop_info'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
          ),
          const SizedBox(height: 4),
          Text(
            t('login_shop_info_desc'),
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
          const SizedBox(height: 20),

          // Restoran Adi
          TextFormField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: t('login_restaurant_name'),
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
            validator: (v) => v == null || v.isEmpty ? 'Lütfen restoran adını girin' : null,
          ),
          const SizedBox(height: 12),

          // Sahip Adi Soyadi
          TextFormField(
            controller: _ownerController,
            decoration: InputDecoration(
              labelText: t('login_owner_name'),
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
          const SizedBox(height: 12),

          // Adres
          TextFormField(
            controller: _addressController,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: t('login_full_address'),
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
            validator: (v) => v == null || v.isEmpty ? 'Lütfen adres girin' : null,
          ),
          const SizedBox(height: 12),

          // Vergi Numarasi
          TextFormField(
            controller: _taxController,
            decoration: InputDecoration(
              labelText: t('login_tax_number'),
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
          const SizedBox(height: 12),



          // Bölge
          DropdownButtonFormField<String>(
            value: _region,
            decoration: InputDecoration(
              labelText: t('login_region'),
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
            items: const [
              DropdownMenuItem(value: 'Aşgabat', child: Text('Aşgabat')),
              DropdownMenuItem(value: 'Ahal', child: Text('Ahal')),
              DropdownMenuItem(value: 'Balkan', child: Text('Balkan')),
              DropdownMenuItem(value: 'Mary', child: Text('Mary')),
              DropdownMenuItem(value: 'Lebap', child: Text('Lebap')),
              DropdownMenuItem(value: 'Daşoguz', child: Text('Daşoguz')),
            ],
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _region = val;
                });
              }
            },
          ),
          const SizedBox(height: 16),

          // Haritadan konum seçme
          Text(
            t('login_map_select'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _openMapSelectionDialog(t),
            child: Container(
              height: 250,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade400),
              ),
              clipBehavior: Clip.antiAlias,
              child: AbsorbPointer(
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: LatLng(_latitude, _longitude),
                    initialZoom: 13.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
                      subdomains: const ['a', 'b', 'c', 'd'],
                      userAgentPackageName: 'com.mugutgelsin.mugut_restoran_flutter',
                      maxZoom: 20,
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(_latitude, _longitude),
                          width: 44,
                          height: 44,
                          alignment: Alignment.topCenter,
                          child: const Icon(
                            Icons.location_pin,
                            color: Color(0xFF5B21B6),
                            size: 38,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              '${t('login_location')}${_latitude.toStringAsFixed(5)}, ${_longitude.toStringAsFixed(5)}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
            ),
          ),
          const SizedBox(height: 20),

          // Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _step = 'phone'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(t('login_back'), style: const TextStyle(color: Colors.black87)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleShopSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D3EBC),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(t('login_save_enter'), style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
