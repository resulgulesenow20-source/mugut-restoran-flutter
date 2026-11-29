import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../widgets/sidebar.dart';
import '../translations/translations.dart';
import 'dashboard_page.dart';
import 'menu_page.dart';
import 'courier_page.dart';
import 'reports_page.dart';
import 'live_support_page.dart';
import 'settings_page.dart';
import 'regions_page.dart';
import 'reviews_page.dart';
import 'history_page.dart';
import 'campaigns_page.dart';
import '../widgets/brand_logo.dart';
import '../widgets/shop_notifications_dialog.dart';

class ShellPage extends StatelessWidget {
  const ShellPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    String t(String k) => AppTranslations.translate(k, appProvider.language);
    final dataProvider = Provider.of<DataProvider>(context);
    final activePage = appProvider.activePage;

    // Responsive design widths
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isDesktop = screenWidth > 900;

    Widget getActivePageWidget() {
      if (appProvider.isTaxiMode && const ['menu', 'courier', 'reports', 'campaigns'].contains(activePage)) {
        return const DashboardPage();
      }
      switch (activePage) {
        case 'home':
        case 'orders':
          return const DashboardPage();
        case 'menu':
          return const MenuPage();
        case 'courier':
          return const CourierPage();
        case 'reports':
          return const ReportsPage();
        case 'live-support':
          return const LiveSupportPage();
        case 'regions':
          return const RegionsPage();
        case 'settings':
          return const SettingsPage();
        case 'reviews':
          return const ReviewsPage();
        case 'history':
          return const HistoryPage();
        case 'campaigns':
          return const CampaignsPage();
        default:
          return const DashboardPage();
      }
    }

    Widget content = getActivePageWidget();

    // Floating Notification & Background Audio Permission Card
    Widget? audioUnlockBanner;
    if (!dataProvider.isNotificationGranted || !dataProvider.isAudioEnabled) {
      audioUnlockBanner = Positioned(
        bottom: isDesktop ? 24 : 76,
        right: isDesktop ? 24 : 12,
        left: isDesktop ? null : 12,
        child: Material(
          elevation: 10,
          shadowColor: Colors.black45,
          borderRadius: BorderRadius.circular(16),
          color: const Color(0xFF531ABF),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFD500), width: 1.5),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD500).withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_active_rounded,
                    color: Color(0xFFFFD500),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        t('bg_alert_banner'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        t('bg_alert_desc'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD500),
                    foregroundColor: const Color(0xFF2B0F6B),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  onPressed: () async {
                    final ok = await dataProvider.requestAndEnableBackgroundAlerts();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: const Color(0xFF16A34A),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          content: Row(
                            children: [
                              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 22),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  ok ? t('bell_permission_granted') : t('bell_test_playing'),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                  },
                  child: Text(
                    t('bg_alert_btn'),
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (isDesktop) {
      return Scaffold(
        body: Stack(
          children: [
            Row(
              children: [
                const AppSidebar(),
                VerticalDivider(width: 1, color: Colors.grey.shade200),
                Expanded(child: content),
              ],
            ),
            ?audioUnlockBanner,
          ],
        ),
      );
    } else {
      // Mobile structure with white AppBar & purple top status bar
      return Container(
        color: const Color(0xFF531ABF),
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          backgroundColor: const Color(0xFFF8FAFC),
          drawerScrimColor: Colors.black.withValues(alpha: 0.25),
          appBar: AppBar(
            backgroundColor: const Color(0xFF531ABF),
            foregroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0,
            systemOverlayStyle: const SystemUiOverlayStyle(
              statusBarColor: Color(0xFF531ABF),
              statusBarIconBrightness: Brightness.light,
              statusBarBrightness: Brightness.dark,
            ),
            leading: Builder(
              builder: (ctx) => activePage == 'live-support'
                  ? IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 24),
                      onPressed: () => appProvider.setActivePage('home'),
                    )
                  : IconButton(
                      icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 24),
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                    ),
            ),
            title: GelsinLogo(
              fontSize: 22,
              onDark: true,
              suffixText: appProvider.isTaxiMode
                  ? 'taxi'
                  : (appProvider.isWaterMode
                      ? 'su'
                      : (appProvider.isMarketMode ? 'market' : 'sargyt')),
            ),
            centerTitle: true,
            actions: [
              // Bell & Notifications button
              IconButton(
                tooltip: dataProvider.isAudioEnabled ? t('bell_test') : t('bell_sound_off'),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      dataProvider.isAudioEnabled ? Icons.notifications_active_rounded : Icons.notifications_off_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                    if (dataProvider.unreadShopNotificationsCount > 0)
                      Positioned(
                        top: -3,
                        right: -4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFF531ABF), width: 1.5),
                          ),
                          constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                          child: Center(
                            child: Text(
                              dataProvider.unreadShopNotificationsCount > 9
                                  ? '9+'
                                  : '${dataProvider.unreadShopNotificationsCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      )
                    else if (!dataProvider.isNotificationGranted)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFD500),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                onPressed: () {
                  ShopNotificationsDialog.show(context);
                },
              ),
              // Restaurant rating badge
              Builder(
                builder: (ctx) {
                  final rating = (appProvider.shopInfo != null && appProvider.shopInfo!.rating > 0)
                      ? appProvider.shopInfo!.rating.toStringAsFixed(1)
                      : '0.0';
                  return InkWell(
                    onTap: () => appProvider.setActivePage('reviews'),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, color: Color(0xFFFFD500), size: 18),
                          const SizedBox(width: 3),
                          Text(
                            rating,
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
        drawer: const AppSidebar(isDrawer: true),
        body: Stack(
          children: [
            MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: content,
            ),
            ?audioUnlockBanner,
          ],
        ),
        bottomNavigationBar: (isDesktop || activePage == 'live-support') ? null : Builder(
          builder: (ctx) {
            final bottomPadding = MediaQuery.of(ctx).padding.bottom;
            final extraPad = bottomPadding > 0 ? bottomPadding + 10.0 : 22.0;
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFF1F5F9), width: 1)),
              ),
              padding: EdgeInsets.only(top: 10, bottom: extraPad),
              child: SafeArea(
                top: false,
                bottom: false,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildBottomNavItem(
                      context,
                      icon: Icons.home_rounded,
                      activeIcon: Icons.home_rounded,
                      label: t('nav_home'),
                      pageKey: 'home',
                      isActive: activePage == 'home',
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    }
  }

  Widget _buildBottomNavItem(
    BuildContext context, {
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required String pageKey,
    required bool isActive,
  }) {
    final appProvider = Provider.of<AppProvider>(context, listen: false);

    return InkWell(
      onTap: () => appProvider.setActivePage(pageKey),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFF3E8FF) : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? const Color(0xFF531ABF) : const Color(0xFF64748B),
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isActive ? const Color(0xFF531ABF) : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
