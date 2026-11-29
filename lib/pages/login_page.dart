import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../translations/translations.dart';
import '../widgets/brand_logo.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  String _phoneNumber = '';
  String _step = 'phone'; // 'phone' or 'shop'
  bool _isLoading = false;

  String get lang {
    try {
      return Provider.of<AppProvider>(context, listen: false).language;
    } catch (_) {
      return 'tm';
    }
  }

  String t(String key, {Map<String, String>? params}) {
    return AppTranslations.translate(key, lang, params: params);
  }

  // Shop registration state
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ownerController = TextEditingController();
  final _addressController = TextEditingController();
  final _taxController = TextEditingController();
  String _cuisineType = 'Fast Food';
  String _region = 'Aşgabat';
  bool _userSelectedRegion = false;
  bool _showChangeRegion = false;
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
      _userSelectedRegion = true;
      _region = regionName;
      final coords = _regionCoordinates[regionName];
      if (coords != null) {
        _latitude = coords.latitude;
        _longitude = coords.longitude;
      }
    });
  }

  void _detectRegionFromPhone(String phone) {
    if (_userSelectedRegion) return;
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
        if (!_userSelectedRegion) {
          _detectRegionFromPhone(_phoneNumber);
        }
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
        if (!_userSelectedRegion) {
          _detectRegionFromPhone(_phoneNumber);
        }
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
        if (appProvider.isWaterMode && (_phoneNumber == '64550003' || _phoneNumber == '64550000')) {
          await appProvider.loginAsGelsinSu();
          return;
        }
        final exists = await appProvider.checkShopExists(fullPhone);

        if (exists) {
          await appProvider.handleLogin(fullPhone, {
            if (appProvider.isWaterMode) 'isWater': true,
            if (appProvider.isWaterMode) 'businessType': 'su',
          });
        } else {
          if (!_userSelectedRegion) {
            _detectRegionFromPhone(_phoneNumber);
          }
          final coords = _regionCoordinates[_region];
          if (coords != null) {
            _latitude = coords.latitude;
            _longitude = coords.longitude;
          }
          setState(() {
            _step = 'shop';
          });
        }
      } catch (e) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(lang == 'ru' ? 'Ошибка' : 'Ýalňyşlyk'),
            content: Text(e.toString()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(lang == 'ru' ? 'ОК' : 'Bolýar'),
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
          'cuisineType': appProvider.isMarketMode
              ? 'Market'
              : (appProvider.isTaxiMode
                  ? 'Taxi'
                  : (appProvider.isWaterMode ? 'Su' : _cuisineType)),
          'businessType': appProvider.portalType,
          'isTaxi': appProvider.isTaxiMode,
          'isWater': appProvider.isWaterMode,
          'isMarket': appProvider.isMarketMode,
          'region': _region,
          'city': _region,
          'saher': _region,
          'latitude': _latitude,
          'longitude': _longitude,
        };
        await appProvider.handleLogin(fullPhone, shopData);
      } catch (e) {
        final currentLang = Provider.of<AppProvider>(context, listen: false).language;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(currentLang == 'ru' ? 'Не удалось зарегистрироваться: $e' : 'Hasap döredilmedi: $e')),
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

    final isMobile = MediaQuery.of(context).size.width < 650;

    final topPadding = MediaQuery.of(context).padding.top;
    final header = Container(
      color: const Color(0xFF531ABF),
      padding: EdgeInsets.only(
        top: isMobile ? (topPadding > 0 ? topPadding + 4 : 8) : 10,
        left: 16,
        right: 16,
        bottom: 8,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GelsinLogo(
            fontSize: 20,
            onDark: true,
            suffixText: appProvider.isTaxiMode
                ? 'taxi'
                : (appProvider.isWaterMode
                    ? 'su'
                    : (appProvider.isMarketMode ? 'market' : 'sargyt')),
          ),
          // Language buttons
          Row(
            children: [
              _buildLangBtn('TM', 'tm', lang, onDark: true),
              const SizedBox(width: 6),
              _buildLangBtn('RU', 'ru', lang, onDark: true),
            ],
          ),
        ],
      ),
    );

    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final portalSwitcher = Container(
      margin: const EdgeInsets.fromLTRB(18, 14, 18, 10),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildPortalTab(
              title: t('portal_restoran'),
              icon: Icons.restaurant_rounded,
              isSelected: appProvider.portalType == 'restaurant',
              activeColor: const Color(0xFF531ABF),
              onTap: () => appProvider.setPortalType('restaurant'),
            ),
          ),
          const SizedBox(width: 3),
          Expanded(
            child: _buildPortalTab(
              title: t('portal_market'),
              icon: Icons.shopping_basket_rounded,
              isSelected: appProvider.portalType == 'market',
              activeColor: const Color(0xFF059669),
              onTap: () => appProvider.setPortalType('market'),
            ),
          ),
          const SizedBox(width: 3),
          Expanded(
            child: _buildPortalTab(
              title: t('portal_su'),
              icon: Icons.water_drop_rounded,
              isSelected: appProvider.portalType == 'su',
              activeColor: const Color(0xFF0284C7),
              onTap: () => appProvider.setPortalType('su'),
            ),
          ),
          const SizedBox(width: 3),
          Expanded(
            child: _buildPortalTab(
              title: t('portal_taxi'),
              icon: Icons.local_taxi_rounded,
              isSelected: appProvider.portalType == 'taxi',
              activeColor: const Color(0xFFD97706),
              onTap: () => appProvider.setPortalType('taxi'),
            ),
          ),
        ],
      ),
    );

    final formContent = Padding(
      padding: EdgeInsets.only(
        left: isMobile ? 18.0 : 28.0,
        right: isMobile ? 18.0 : 28.0,
        top: isMobile ? 6.0 : 18.0,
        bottom: isMobile ? (bottomPadding > 0 ? bottomPadding + 20 : 32.0) : 24.0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isWaiting) ...[
            _buildWaitingScreen(t, shop)
          ] else if (_step == 'phone') ...[
            _buildPhoneScreen(t, isMobile)
          ] else ...[
            _buildShopRegisterScreen(t)
          ],

          const SizedBox(height: 16),
          // Footer
          Text(
            t('login_footer'),
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
          ),
        ],
      ),
    );

    if (isMobile) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Color(0xFF531ABF),
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: const Color(0xFF531ABF),
          body: Column(
            children: [
              header,
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_step == 'phone') portalSwitcher,
                        formContent,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0xFF531ABF),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        body: Center(
          child: SingleChildScrollView(
            child: Container(
              width: 450,
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  if (_step == 'phone') portalSwitcher,
                  formContent,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPortalTab({
    required String title,
    required IconData icon,
    required bool isSelected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: activeColor.withOpacity(0.28),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : const Color(0xFF64748B),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.nunito(
                  color: isSelected ? Colors.white : const Color(0xFF64748B),
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLangBtn(String label, String value, String currentLang, {bool onDark = false}) {
    final active = currentLang == value;
    return InkWell(
      onTap: () => Provider.of<AppProvider>(context, listen: false).setLanguage(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? (onDark ? const Color(0xFFFFD500) : const Color(0xFF2B0F6B))
              : (onDark ? Colors.white.withOpacity(0.12) : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active
                ? (onDark ? const Color(0xFFFFD500) : const Color(0xFF2B0F6B))
                : (onDark ? Colors.white24 : Colors.grey.shade300),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active
                ? (onDark ? const Color(0xFF2B0F6B) : Colors.white)
                : (onDark ? Colors.white70 : Colors.grey.shade700),
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildQuickLoginCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color primaryColor,
    required List<Color> bgColors,
    required Color borderColor,
    required String btnText,
    required Future<void> Function() onLogin,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor.withValues(alpha: 0.5), width: 1.2),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isLoading
              ? null
              : () async {
                  setState(() => _isLoading = true);
                  try {
                    await onLogin();
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.toString())),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _isLoading = false);
                  }
                },
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunito(
                          fontSize: 11,
                          color: primaryColor.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (_isLoading)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: primaryColor),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          lang == 'ru' ? 'Войти' : 'Giriş',
                          style: GoogleFonts.nunito(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 14),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDividerOr(String lang) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Divider(color: Colors.grey.shade200, height: 1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              lang == 'ru' ? 'или войти по номеру' : 'ýa-da başga belgi bilen',
              style: GoogleFonts.nunito(color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Divider(color: Colors.grey.shade200, height: 1)),
        ],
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
                valueColor: AlwaysStoppedAnimation<Color>(const Color(0xFF2B0F6B).withOpacity(0.3)),
                strokeWidth: 2,
              ),
            ),
            const Icon(
              Icons.security,
              color: Color(0xFF2B0F6B),
              size: 40,
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          t('waiting_approval'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Color(0xFF2B0F6B)),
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
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2B0F6B)),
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
          child: Text(t('login_back'), style: const TextStyle(color: Colors.red)),
        ),
      ],
    );
  }

  String _formatPhoneDisplay(String phone) {
    if (phone.length <= 2) return phone;
    return '${phone.substring(0, 2)} ${phone.substring(2)}';
  }

  Widget _buildPhoneScreen(String Function(String) t, bool isMobile) {
    final appProvider = Provider.of<AppProvider>(context);
    final keypadKeys = [
      '1', '2', '3',
      '4', '5', '6',
      '7', '8', '9',
      'C', '0', 'backspace'
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (appProvider.isMarketMode) ...[
          _buildQuickLoginCard(
            title: 'Gelsin Market',
            subtitle: 'Aşgabat Merkez • +993 64 550001',
            icon: Icons.storefront_rounded,
            primaryColor: const Color(0xFF059669),
            bgColors: const [Color(0xFFECFDF5), Color(0xFFD1FAE5)],
            borderColor: const Color(0xFF10B981).withValues(alpha: 0.4),
            btnText: t('market_login_quick'),
            onLogin: () => appProvider.loginAsGelsinMarket(),
          ),
          _buildDividerOr(lang),
        ] else if (appProvider.isTaxiMode) ...[
          _buildQuickLoginCard(
            title: 'Gelsin Taxi',
            subtitle: 'Aşgabat Taksi Park • +993 64 550002',
            icon: Icons.local_taxi_rounded,
            primaryColor: const Color(0xFFD97706),
            bgColors: const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
            borderColor: const Color(0xFFF59E0B).withValues(alpha: 0.4),
            btnText: t('taxi_login_quick'),
            onLogin: () => appProvider.loginAsGelsinTaxi(),
          ),
          _buildDividerOr(lang),
        ] else if (appProvider.isWaterMode) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10, top: 2),
            child: Text(
              t('login_subtitle_su'),
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(color: const Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ] else ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10, top: 2),
            child: Text(
              t('login_subtitle_restaurant'),
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(color: const Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],

        // Phone Input Display
        Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _phoneNumber.isNotEmpty ? const Color(0xFF531ABF) : const Color(0xFFE2E8F0),
              width: _phoneNumber.isNotEmpty ? 1.5 : 1.2,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF531ABF).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '+993',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: const Color(0xFF531ABF),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  _phoneNumber.isEmpty ? '6_  _ _ _ _ _ _' : _formatPhoneDisplay(_phoneNumber),
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                    letterSpacing: 1.5,
                    color: _phoneNumber.isEmpty ? const Color(0xFFCBD5E1) : const Color(0xFF1E1B4B),
                  ),
                ),
              ),
              if (_phoneNumber.isNotEmpty)
                InkWell(
                  onTap: _handleClear,
                  borderRadius: BorderRadius.circular(16),
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.cancel_rounded, size: 20, color: Color(0xFF94A3B8)),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Region quick selector on phone screen
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on_rounded, size: 14, color: Color(0xFF531ABF)),
                const SizedBox(width: 4),
                Text(
                  lang == 'ru' ? 'Регион / Город:' : 'Sebit / Şäher:',
                  style: GoogleFonts.nunito(fontSize: 11.5, fontWeight: FontWeight.w700, color: const Color(0xFF64748B)),
                ),
                const Spacer(),
                Text(
                  _region,
                  style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w900, color: const Color(0xFF531ABF)),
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
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF531ABF) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF531ABF) : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Text(
                          r,
                          style: GoogleFonts.nunito(
                            fontSize: 11.5,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected ? Colors.white : const Color(0xFF475569),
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
        const SizedBox(height: 16),

        // Keypad Grid
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: isMobile ? 1.35 : 1.65,
          ),
          itemCount: keypadKeys.length,
          itemBuilder: (ctx, idx) {
            final val = keypadKeys[idx];
            if (val == 'backspace') {
              return Material(
                color: const Color(0xFFF3E8FF),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: _handleBackspace,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFDDD6FE), width: 1.2),
                    ),
                    child: const Center(
                      child: Icon(Icons.backspace_outlined, size: 26, color: Color(0xFF531ABF)),
                    ),
                  ),
                ),
              );
            }
            if (val == 'C') {
              return Material(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: _handleClear,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFECACA), width: 1.2),
                    ),
                    child: Center(
                      child: Text(
                        'C',
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w900,
                          fontSize: 24,
                          color: const Color(0xFFDC2626),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }
            return Material(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () => _handleNumberClick(val),
                borderRadius: BorderRadius.circular(14),
                splashColor: const Color(0xFF531ABF).withValues(alpha: 0.12),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      val,
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w800,
                        fontSize: 26,
                        color: const Color(0xFF1E1B4B),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 20),

        Container(
          height: 54,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF531ABF), Color(0xFF6D28D9)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF531ABF).withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _isLoading ? null : _handleLogin,
              borderRadius: BorderRadius.circular(14),
              child: Center(
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            t('continue').toUpperCase(),
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w900,
                              fontSize: 16.5,
                              letterSpacing: 1.0,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                        ],
                      ),
              ),
            ),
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
                            urlTemplate: 'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.mugutgelsin.mugut_restoran_flutter',
                            maxZoom: 19,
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
    final appProvider = Provider.of<AppProvider>(context);
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            appProvider.isTaxiMode
                ? (lang == 'ru' ? 'Данные службы такси' : 'Taksi maglumatlary')
                : (appProvider.isWaterMode
                    ? (lang == 'ru' ? 'Данные доставки воды' : 'Suw kärhanasy maglumatlary')
                    : (appProvider.isMarketMode
                        ? (lang == 'ru' ? 'Данные маркета' : 'Market maglumatlary')
                        : (lang == 'ru' ? 'Данные ресторана' : 'Restoran maglumatlary'))),
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.w900,
              fontSize: 22,
              color: const Color(0xFF0F172A),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            lang == 'ru' ? 'Пожалуйста, заполните информацию.' : 'Haýyş, maglumatlary doly giriziň.',
            style: GoogleFonts.nunito(color: const Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 18),

          // 1. Business Name
          _buildFormInputField(
            label: appProvider.isTaxiMode
                ? (lang == 'ru' ? 'Название такси / службы *' : 'Taksi ady / gullugy *')
                : (appProvider.isWaterMode
                    ? (lang == 'ru' ? 'Название марки воды *' : 'Suw brendiniň ady *')
                    : (appProvider.isMarketMode
                        ? (lang == 'ru' ? 'Название маркета *' : 'Market ady *')
                        : (lang == 'ru' ? 'Название ресторана *' : 'Restoran ady *'))),
            controller: _nameController,
            icon: appProvider.isTaxiMode
                ? Icons.local_taxi_outlined
                : (appProvider.isWaterMode
                    ? Icons.water_drop_outlined
                    : (appProvider.isMarketMode ? Icons.shopping_basket_outlined : Icons.storefront_outlined)),
            hint: appProvider.isTaxiMode
                ? 'Meselem: Paýtagt Taksi'
                : (appProvider.isWaterMode
                    ? 'Meselem: Arçalyk Suw'
                    : (appProvider.isMarketMode ? 'Meselem: Kamil Market' : 'Meselem: Lezzet Kafe')),
            validator: (v) => v == null || v.isEmpty ? (lang == 'ru' ? 'Пожалуйста, заполните это поле' : 'Haýyş, adyny giriziň') : null,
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
            validator: (v) => v == null || v.isEmpty ? (lang == 'ru' ? 'Пожалуйста, введите адрес' : 'Haýyş, salgyny giriziň') : null,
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

          // 5. Confirmed Region Card (Pre-filled from Screen 1)
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF531ABF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 16),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang == 'ru' ? 'Регион / Город' : 'Ýerleşýän zolagyňyz (Şäher)',
                            style: GoogleFonts.nunito(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Text(
                                _region,
                                style: GoogleFonts.nunito(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF1E1B4B),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.check_circle_rounded, size: 11, color: Color(0xFF16A34A)),
                                    const SizedBox(width: 3),
                                    Text(
                                      lang == 'ru' ? 'Выбран' : 'Saýlanan',
                                      style: GoogleFonts.nunito(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF16A34A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _showChangeRegion = !_showChangeRegion;
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _showChangeRegion ? const Color(0xFF531ABF) : const Color(0xFFEDE9FE),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _showChangeRegion ? Icons.close_rounded : Icons.edit_rounded,
                              size: 13,
                              color: _showChangeRegion ? Colors.white : const Color(0xFF531ABF),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _showChangeRegion ? (lang == 'ru' ? 'Ýap' : 'Ýap') : (lang == 'ru' ? 'Изменить' : 'Üýtget'),
                              style: GoogleFonts.nunito(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: _showChangeRegion ? Colors.white : const Color(0xFF531ABF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (_showChangeRegion) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  const SizedBox(height: 10),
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
                            onTap: () {
                              _setRegion(r);
                              setState(() {
                                _showChangeRegion = false;
                              });
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: isSelected ? const Color(0xFF531ABF) : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected ? const Color(0xFF531ABF) : const Color(0xFFCBD5E1),
                                ),
                              ),
                              child: Text(
                                r,
                                style: GoogleFonts.nunito(
                                  fontSize: 11,
                                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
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
                                urlTemplate: 'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
                                userAgentPackageName: 'com.mugutgelsin.mugut_restoran_flutter',
                                maxZoom: 19,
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
                  child: Text('Yza gaýt', style: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 13)),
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
                  label: Text(
                    'Ýatda sakla we gir',
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 13),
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
            style: GoogleFonts.nunito(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF64748B),
            ),
          ),
          TextFormField(
            controller: controller,
            maxLines: maxLines,
            validator: validator,
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F172A),
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: GoogleFonts.nunito(fontSize: 13, color: const Color(0xFF94A3B8), fontWeight: FontWeight.w500),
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
