import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../translations/translations.dart';
import 'brand_logo.dart';

class AppSidebar extends StatelessWidget {
  final bool isDrawer;

  const AppSidebar({super.key, this.isDrawer = false});

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final shop = appProvider.shopInfo;
    final lang = appProvider.language;
    final activePage = appProvider.activePage;

    String t(String key) => AppTranslations.translate(key, lang);

    final List<Map<String, dynamic>> menuItems = [
      {'id': 'home', 'label': t('nav_home'), 'icon': Icons.dashboard_rounded},
      {'id': 'history', 'label': t('nav_history'), 'icon': Icons.history_rounded},
      if (!appProvider.isTaxiMode)
        {
          'id': 'menu',
          'label': appProvider.isWaterMode
              ? (lang == 'ru' ? 'Каталог Воды' : 'Suw Katalogy')
              : (appProvider.isMarketMode
                  ? (lang == 'ru' ? 'Товары (Маркет)' : 'Harytlar (Market)')
                  : t('nav_menu')),
          'icon': appProvider.isWaterMode
              ? Icons.water_drop_rounded
              : (appProvider.isMarketMode ? Icons.inventory_2_rounded : Icons.restaurant_menu_rounded),
        },
      if (!appProvider.isTaxiMode)
        {'id': 'campaigns', 'label': t('nav_campaigns'), 'icon': Icons.campaign_rounded},
      if (!appProvider.isTaxiMode)
        {
          'id': 'courier',
          'label': t('nav_courier'),
          'icon': Icons.delivery_dining_rounded,
        },
      if (!appProvider.isTaxiMode)
        {'id': 'reports', 'label': t('nav_reports'), 'icon': Icons.assessment_rounded},
      {'id': 'reviews', 'label': t('nav_reviews'), 'icon': Icons.rate_review_rounded},
      {'id': 'live-support', 'label': t('nav_support'), 'icon': Icons.chat_bubble_rounded},
      {
        'id': 'regions',
        'label': appProvider.isTaxiMode
            ? (lang == 'ru' ? 'Зоны обслуживания' : 'Hyzmat zolaklary')
            : t('nav_regions'),
        'icon': Icons.map_rounded,
      },
      {
        'id': 'settings',
        'label': appProvider.isTaxiMode
            ? (lang == 'ru' ? 'Настройки такси' : 'Taksi sazlamalary')
            : (appProvider.isMarketMode
                ? (lang == 'ru' ? 'Управление маркетом' : 'Market dolandyryş')
                : t('nav_settings')),
        'icon': Icons.settings_rounded,
      },
    ];

    final double topPadding = isDrawer ? MediaQuery.of(context).padding.top : 0.0;

    Widget sidebarContent = Container(
      width: 315,
      color: Colors.white,
      child: Column(
        children: [
          // Header: Solid Gelsin brand purple (0xFF531ABF) matching AppBar & logo exactly
          Container(
            padding: EdgeInsets.only(
              top: topPadding > 0 ? topPadding + 14 : 20.0,
              bottom: 18.0,
              left: 18.0,
              right: 18.0,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFF531ABF),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: GelsinLogo(
                    fontSize: 22,
                    onDark: true,
                    suffixText: appProvider.isTaxiMode
                        ? 'taxi'
                        : (appProvider.isWaterMode
                            ? 'su'
                            : (appProvider.isMarketMode ? 'market' : 'sargyt')),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFFFD500), width: 2),
                      ),
                      child: CircleAvatar(
                        radius: 23,
                        backgroundColor: Colors.white.withValues(alpha: 0.15),
                        backgroundImage: (shop?.logoUrl.isNotEmpty == true)
                            ? NetworkImage(shop!.logoUrl)
                            : null,
                        child: (shop?.logoUrl.isNotEmpty != true)
                            ? Icon(
                                appProvider.isTaxiMode
                                    ? Icons.local_taxi_rounded
                                    : (appProvider.isWaterMode
                                        ? Icons.water_drop_rounded
                                        : (appProvider.isMarketMode
                                            ? Icons.storefront_rounded
                                            : Icons.restaurant_rounded)),
                                color: const Color(0xFFFFD500),
                                size: 22,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (shop != null && shop.restaurantName.isNotEmpty)
                                ? shop.restaurantName
                                : (appProvider.isTaxiMode
                                    ? 'Gelsin Taxi'
                                    : (appProvider.isWaterMode
                                        ? 'Gelsin Su'
                                        : (appProvider.isMarketMode ? 'Gelsin Market' : 'Restoran'))),
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 16.5,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            (shop != null && shop.ownerName.isNotEmpty)
                                ? shop.ownerName
                                : (appProvider.isTaxiMode
                                    ? 'Aşgabat Taksi'
                                    : (appProvider.isWaterMode
                                        ? 'Aşgabat Suw'
                                        : (appProvider.isMarketMode ? 'Aşgabat Merkez' : t('admin_role')))),
                            style: GoogleFonts.nunito(
                              color: const Color(0xFFFFD500).withValues(alpha: 0.95),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Toggle Switch: Görsel 1 stili (Yeşil Açyk / Kırmızı Ýapyk + Yanında Durum Yazısı)
                ShopStatusSliderSwitch(
                  isOpen: shop?.isOpen == true,
                  openText: t('shop_open'),
                  closedText: t('shop_closed'),
                  onStatusChanged: (newStatus) async {
                    try {
                      await appProvider.setShopStatus(newStatus);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(
                              children: [
                                Icon(
                                  newStatus ? Icons.check_circle_rounded : Icons.power_settings_new_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    newStatus
                                        ? t('shop_status_open_toast')
                                        : t('shop_status_closed_toast'),
                                    style: GoogleFonts.nunito(
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            backgroundColor: newStatus ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 2),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(t('shop_status_error')),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
          
          // Navigation Menu Items (Büyük, Okunaklı ve Şık Yazı Tipleri)
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 10),
              children: menuItems.map((item) {
                final isSelected = activePage == item['id'];
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFEDE9FE) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    leading: Icon(
                      item['icon'],
                      color: isSelected ? const Color(0xFF531ABF) : const Color(0xFF475569),
                      size: 25,
                    ),
                    title: Text(
                      item['label'],
                      style: GoogleFonts.nunito(
                        color: isSelected ? const Color(0xFF531ABF) : const Color(0xFF0F172A),
                        fontWeight: isSelected ? FontWeight.w900 : FontWeight.w800,
                        fontSize: 16.5,
                        letterSpacing: -0.2,
                      ),
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    onTap: () {
                      appProvider.setActivePage(item['id']);
                      if (isDrawer) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          // Footer & Logout
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              leading: const Icon(Icons.logout_rounded, color: Color(0xFFEF4444), size: 25),
              title: Text(
                t('nav_logout'),
                style: GoogleFonts.nunito(
                  color: const Color(0xFFEF4444),
                  fontWeight: FontWeight.w900,
                  fontSize: 16.5,
                ),
              ),
              onTap: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(t('logout_dialog_title'), style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
                    content: Text(t('logout_dialog_msg'), style: GoogleFonts.nunito()),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(t('cancel'), style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          appProvider.handleLogout();
                        },
                        child: Text(t('logout'), style: GoogleFonts.nunito(color: Colors.red, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );

    return isDrawer
        ? Drawer(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.horizontal(right: Radius.circular(20)),
            ),
            clipBehavior: Clip.antiAlias,
            child: sidebarContent,
          )
        : sidebarContent;
  }
}

/// Görsel 1 Benzeri Toggle Switch (Yeşil / Kırmızı Pill + Kayan Beyaz Düğme) ve Yanında Açık / Kapalı Durumu
class ShopStatusSliderSwitch extends StatelessWidget {
  final bool isOpen;
  final ValueChanged<bool> onStatusChanged;
  final String openText;
  final String closedText;

  const ShopStatusSliderSwitch({
    super.key,
    required this.isOpen,
    required this.onStatusChanged,
    required this.openText,
    required this.closedText,
  });

  @override
  Widget build(BuildContext context) {
    final Color statusColor = isOpen ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    return GestureDetector(
      onTap: () => onStatusChanged(!isOpen),
      onHorizontalDragEnd: (details) {
        if (details.primaryVelocity != null) {
          if (details.primaryVelocity! > 30) {
            onStatusChanged(true); // Sağa kaydırınca -> AÇIK
          } else if (details.primaryVelocity! < -30) {
            onStatusChanged(false); // Sola kaydırınca -> KAPALI
          }
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF381282), // Uyumlu koyu mor arka plan
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Yanındaki Açık / Kapalı Durum Yazısı (AÇYK Onlaýn / ÝAPYK Oflaýn)
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: statusColor.withValues(alpha: 0.75),
                          blurRadius: 6,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      isOpen ? openText : closedText,
                      style: GoogleFonts.nunito(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // Görsel 1: Oval Pill Toggle Switch (Yeşil / Kırmızı arka plan, içinde kayan beyaz yuvarlak düğme)
            Container(
              width: 58,
              height: 32,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: isOpen ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: (isOpen ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                        .withValues(alpha: 0.4),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                alignment: isOpen ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 4,
                        offset: const Offset(0, 1.5),
                      ),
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
}
