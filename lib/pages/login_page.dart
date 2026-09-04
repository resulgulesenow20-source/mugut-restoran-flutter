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

  static const Map<String, LatLng> _regionCoordinates = {
    'Aşgabat': LatLng(37.9600, 58.3260),
    'Ahal': LatLng(37.8967, 58.5283),
    'Balkan': LatLng(39.5108, 54.3671),
    'Balkanabat': LatLng(39.5108, 54.3671),
    'Türkmenbaşy': LatLng(40.0222, 52.9553),
    'Mary': LatLng(37.5997, 61.8317),
    'Lebap': LatLng(39.0733, 63.5786),
    'Türkmenabat': LatLng(39.0733, 63.5786),
    'Daşoguz': LatLng(41.8363, 59.9666),
  };

  void _setRegion(String regionName) {
    setState(() {
      _region = regionName;
      final coords = _regionCoordinates[regionName];
      if (coords != null) {
        _latitude = coords.latitude;
        _longitude = coords.longitude;
      }
    });
  }

  void _detectRegionFromPhone(String phone) {
    if (phone.startsWith('12')) {
      _setRegion('Aşgabat');
    } else if (phone.startsWith('13')) {
      _setRegion('Ahal');
    } else if (phone.startsWith('22')) {
      _setRegion('Balkanabat');
    } else if (phone.startsWith('24')) {
      _setRegion('Türkmenbaşy');
    } else if (phone.startsWith('52') || phone.startsWith('55') || phone.startsWith('56')) {
      _setRegion('Mary');
    } else if (phone.startsWith('42') || phone.startsWith('43') || phone.startsWith('44')) {
      _setRegion('Türkmenabat');
    } else if (phone.startsWith('32') || phone.startsWith('34')) {
      _setRegion('Daşoguz');
    }
  }

  void _handleNumberClick(String num) {
    if (_phoneNumber.length < 8) {
      setState(() {
        _phoneNumber += num;
        _detectRegionFromPhone(_phoneNumber);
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
        _detectRegionFromPhone(_phoneNumber);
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
          _detectRegionFromPhone(_phoneNumber);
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
        const SizedBox(height: 12),

        // Region quick selector on phone screen
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 13, color: Color(0xFF64748B)),
                const SizedBox(width: 4),
                const Text(
                  'Sebit / Şäher saýlaň:',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                ),
                const Spacer(),
                Text(
                  _region,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF5B21B6)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  'Aşgabat',
                  'Ahal',
                  'Balkanabat',
                  'Türkmenbaşy',
                  'Mary',
                  'Türkmenabat',
                  'Daşoguz',
                ].map((r) {
                  final isSelected = _region == r || (_region == 'Balkan' && r == 'Balkanabat') || (_region == 'Lebap' && r == 'Türkmenabat');
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      onTap: () => _setRegion(r),
                      borderRadius: BorderRadius.circular(16),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF5B21B6) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF5B21B6) : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Text(
                          r,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? Colors.white : const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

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
    int selectedLayer = 0;
    final MapController dialogMapController = MapController();

    final List<Map<String, dynamic>> cities = [
      {'name': 'Aşgabat', 'pos': const LatLng(37.9600, 58.3260)},
      {'name': 'Ahal', 'pos': const LatLng(37.8967, 58.5283)},
      {'name': 'Balkanabat', 'pos': const LatLng(39.5108, 54.3671)},
      {'name': 'Türkmenbaşy', 'pos': const LatLng(40.0222, 52.9553)},
      {'name': 'Mary', 'pos': const LatLng(37.5997, 61.8317)},
      {'name': 'Türkmenabat', 'pos': const LatLng(39.0733, 63.5786)},
      {'name': 'Daşoguz', 'pos': const LatLng(41.8363, 59.9666)},
    ];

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
                      mapController: dialogMapController,
                      options: MapOptions(
                        initialCenter: tempLocation,
                        initialZoom: 15.0,
                        minZoom: 4.0,
                        maxZoom: 19.0,
                        onTap: (tapPosition, point) {
                          setStateDialog(() {
                            tempLocation = point;
                          });
                        },
                      ),
                      children: [
                        if (selectedLayer == 0)
                          TileLayer(
                            urlTemplate: 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
                            subdomains: const ['a', 'b', 'c', 'd'],
                            userAgentPackageName: 'com.mugutgelsin.mugut_restoran_flutter',
                            maxZoom: 20,
                          )
                        else
                          TileLayer(
                            urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                            userAgentPackageName: 'com.mugutgelsin.mugut_restoran_flutter',
                            maxZoom: 19,
                          ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: tempLocation,
                              width: 60,
                              height: 60,
                              alignment: Alignment.topCenter,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF5B21B6),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF5B21B6).withValues(alpha: 0.4),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 22),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Top Bar (Close Button & Title)
                    Positioned(
                      top: 40,
                      left: 16,
                      right: 16,
                      child: Row(
                        children: [
                          Material(
                            shape: const CircleBorder(),
                            color: Colors.white,
                            elevation: 3,
                            child: IconButton(
                              icon: const Icon(Icons.close, color: Color(0xFF0F172A)),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Text(
                                'Kartadan dükanyňyzyň nokadyny saýlaň',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF0F172A)),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // City Chips
                    Positioned(
                      top: 96,
                      left: 16,
                      right: 16,
                      child: SizedBox(
                        height: 34,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: cities.length,
                          separatorBuilder: (ctx, i) => const SizedBox(width: 6),
                          itemBuilder: (ctx, i) {
                            final c = cities[i];
                            final pos = c['pos'] as LatLng;
                            final isNear = (pos.latitude - tempLocation.latitude).abs() < 0.1 &&
                                (pos.longitude - tempLocation.longitude).abs() < 0.1;
                            return Material(
                              color: isNear ? const Color(0xFF5B21B6) : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              elevation: 2,
                              child: InkWell(
                                onTap: () {
                                  dialogMapController.move(pos, 14.5);
                                  setStateDialog(() {
                                    tempLocation = pos;
                                  });
                                },
                                borderRadius: BorderRadius.circular(20),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.location_city_rounded,
                                        size: 12,
                                        color: isNear ? Colors.white : const Color(0xFF5B21B6),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        c['name'] as String,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: isNear ? Colors.white : const Color(0xFF0F172A),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                    // Bottom Confirm Card
                    Positioned(
                      bottom: 30,
                      left: 16,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEDE9FE),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.pin_drop_rounded, color: Color(0xFF5B21B6), size: 20),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Saýlanan Koordinata',
                                        style: TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${tempLocation.latitude.toStringAsFixed(5)}, ${tempLocation.longitude.toStringAsFixed(5)}',
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                              label: const Text(
                                'Bu Ýeri Tassykla',
                                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF5B21B6),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 48),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 0,
                              ),
                              onPressed: () {
                                setState(() {
                                  _latitude = tempLocation.latitude;
                                  _longitude = tempLocation.longitude;
                                  // Find closest region to auto-update _region
                                  String matched = _region;
                                  double minD = double.infinity;
                                  _regionCoordinates.forEach((reg, pos) {
                                    final d = (pos.latitude - tempLocation.latitude).abs() +
                                        (pos.longitude - tempLocation.longitude).abs();
                                    if (d < minD) {
                                      minD = d;
                                      matched = reg;
                                    }
                                  });
                                  if (minD < 0.8) {
                                    _region = matched;
                                  }
                                });
                                Navigator.pop(context);
                              },
                            ),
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
    );
  }

  Widget _buildShopRegisterScreen(String Function(String) t) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Restoran maglumatlary',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 22,
              color: Color(0xFF0F172A),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Haýyş, restoran maglumatlaryny doly giriziň.',
            style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
          ),
          const SizedBox(height: 18),

          // 1. Restoran Ady
          _buildFormInputField(
            label: 'Restoran ady *',
            controller: _nameController,
            icon: Icons.storefront_outlined,
            hint: 'Meselem: Lezzet Kafe',
            validator: (v) => v == null || v.isEmpty ? 'Lütfen restoran adını girin' : null,
          ),
          const SizedBox(height: 12),

          // 2. Eyesinin Ady Familiyasy
          _buildFormInputField(
            label: 'Eýesiniň ady familiýasy',
            controller: _ownerController,
            icon: Icons.person_outline_rounded,
            hint: 'Meselem: Aman Amanow',
          ),
          const SizedBox(height: 12),

          // 3. Doly Salgy
          _buildFormInputField(
            label: 'Doly salgyny gir *',
            controller: _addressController,
            icon: Icons.edit_location_alt_outlined,
            hint: 'Köçe, jaý belgisi, etrap',
            maxLines: 2,
            validator: (v) => v == null || v.isEmpty ? 'Lütfen adres girin' : null,
          ),
          const SizedBox(height: 12),

          // 4. Salgyt Belgisi
          _buildFormInputField(
            label: 'Salgyt belgisi (Patent / ÝG)',
            controller: _taxController,
            icon: Icons.badge_outlined,
            hint: 'Patent / Şahadatnama belgisi',
          ),
          const SizedBox(height: 12),

          // 5. Şäher / Welaýat Dropdown & Quick Chips
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ýerleşýän zolagyňyz (Şäher) *',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: [
                      'Aşgabat',
                      'Ahal',
                      'Balkan',
                      'Balkanabat',
                      'Türkmenbaşy',
                      'Mary',
                      'Lebap',
                      'Türkmenabat',
                      'Daşoguz',
                    ].contains(_region) ? _region : 'Aşgabat',
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF64748B)),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Aşgabat', child: Text('Aşgabat')),
                      DropdownMenuItem(value: 'Ahal', child: Text('Ahal')),
                      DropdownMenuItem(value: 'Balkan', child: Text('Balkan')),
                      DropdownMenuItem(value: 'Balkanabat', child: Text('Balkanabat')),
                      DropdownMenuItem(value: 'Türkmenbaşy', child: Text('Türkmenbaşy')),
                      DropdownMenuItem(value: 'Mary', child: Text('Mary')),
                      DropdownMenuItem(value: 'Lebap', child: Text('Lebap')),
                      DropdownMenuItem(value: 'Türkmenabat', child: Text('Türkmenabat')),
                      DropdownMenuItem(value: 'Daşoguz', child: Text('Daşoguz')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        _setRegion(val);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      'Aşgabat',
                      'Ahal',
                      'Balkanabat',
                      'Türkmenbaşy',
                      'Mary',
                      'Türkmenabat',
                      'Daşoguz',
                    ].map((r) {
                      final isSelected = _region == r ||
                          (_region == 'Balkan' && r == 'Balkanabat') ||
                          (_region == 'Lebap' && r == 'Türkmenabat');
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: InkWell(
                          onTap: () => _setRegion(r),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFEDE9FE) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF8B5CF6) : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Text(
                              r,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                                color: isSelected ? const Color(0xFF5B21B6) : const Color(0xFF64748B),
                              ),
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

          // 6. Modern Interactive Map Preview Card
          Container(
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
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE9FE),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.map_rounded, color: Color(0xFF5B21B6), size: 16),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Kartadan ýeriňizi saýlaň *',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF0F172A)),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: () => _openMapSelectionDialog(t),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F3FF),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFDDD6FE)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.touch_app_rounded, size: 12, color: Color(0xFF5B21B6)),
                            SizedBox(width: 4),
                            Text('Üýtget', style: TextStyle(color: Color(0xFF5B21B6), fontSize: 11, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => _openMapSelectionDialog(t),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      height: 170,
                      child: Stack(
                        children: [
                          FlutterMap(
                            key: ValueKey('preview_${_latitude}_${_longitude}'),
                            options: MapOptions(
                              initialCenter: LatLng(_latitude, _longitude),
                              initialZoom: 14.5,
                              interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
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
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF5B21B6),
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF5B21B6).withValues(alpha: 0.4),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 18),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Positioned(
                            bottom: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${_region} (${_latitude.toStringAsFixed(4)}, ${_longitude.toStringAsFixed(4)})',
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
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
                    foregroundColor: const Color(0xFF0F172A),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Yza gaýt', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  icon: _isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.check_circle_rounded, size: 18),
                  label: const Text(
                    'Ýatda sakla we gir',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B21B6),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  onPressed: _isLoading ? null : _handleShopSubmit,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildFormInputField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    String? hint,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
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
            maxLines: maxLines,
            validator: validator,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8), fontWeight: FontWeight.normal),
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
              border: InputBorder.none,
              prefixIcon: Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: Icon(icon, size: 18, color: const Color(0xFF64748B)),
              ),
              prefixIconConstraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            ),
          ),
        ],
      ),
    );
  }
}
