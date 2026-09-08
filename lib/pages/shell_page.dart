import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../widgets/sidebar.dart';
import '../translations/translations.dart';
import 'dashboard_page.dart';
import 'orders_page.dart';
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

class ShellPage extends StatelessWidget {
  const ShellPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);
    final dataProvider = Provider.of<DataProvider>(context);
    final activePage = appProvider.activePage;
    final shop = appProvider.shopInfo;

    // Responsive design widths
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isDesktop = screenWidth > 900;

    Widget getActivePageWidget() {
      switch (activePage) {
        case 'home':
          return const DashboardPage();
        case 'orders':
          return const OrdersPage();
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
          return const OrdersPage();
      }
    }

    Widget content = getActivePageWidget();

    // Floating Audio Unlock Banner
    Widget? audioUnlockBanner;
    if (!dataProvider.isAudioEnabled) {
      audioUnlockBanner = Positioned(
        bottom: isDesktop ? 20 : 80,
        right: 20,
        left: isDesktop ? null : 20,
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(30),
          color: const Color(0xFF5D3EBC),
          child: InkWell(
            onTap: () => dataProvider.testSound(),
            borderRadius: BorderRadius.circular(30),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    t('shell_audio'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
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
            if (audioUnlockBanner != null) audioUnlockBanner,
          ],
        ),
      );
    } else {
      // Mobile structure with 1:1 clean White AppBar & Bottom Navigation Bar
      return Container(
        color: const Color(0xFF2B0F6B),
        child: Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            backgroundColor: const Color(0xFF2B0F6B),
            foregroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0,
            systemOverlayStyle: const SystemUiOverlayStyle(
              statusBarColor: Color(0xFF2B0F6B),
              statusBarIconBrightness: Brightness.light,
              statusBarBrightness: Brightness.dark,
            ),
            leading: Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 24),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
            title: const MugtGelsinLogo(
              fontSize: 19,
              onDark: true,
            ),
            centerTitle: true,
          actions: [
            // Bell & Sound Test button
            IconButton(
              tooltip: dataProvider.isAudioEnabled ? t('bell_test') : t('bell_sound_off'),
              icon: Icon(
                dataProvider.isAudioEnabled ? Icons.notifications_active_rounded : Icons.notifications_off_rounded,
                color: dataProvider.isAudioEnabled ? const Color(0xFFFFD500) : Colors.white60,
                size: 24,
              ),
              onPressed: () {
                dataProvider.testSound();
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: const Color(0xFF2B0F6B),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    content: Row(
                      children: [
                        const Icon(Icons.notifications_active, color: Color(0xFFFFD500), size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            t('bell_test_playing'),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    duration: const Duration(seconds: 3),
                  ),
                );
              },
            ),
            Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 24),
                  onPressed: () => appProvider.setActivePage('orders'),
                ),
                if (dataProvider.orders.any((o) => o.type == 'new'))
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF97316),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 4),
          ],
        ),
        drawer: const AppSidebar(isDrawer: true),
        body: Stack(
          children: [
            content,
            if (audioUnlockBanner != null) audioUnlockBanner,
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Colors.grey.shade200, width: 1)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: SafeArea(
            top: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildBottomNavItem(
                  context,
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: 'Ana sayfa',
                  pageKey: 'home',
                  isActive: activePage == 'home',
                ),
                _buildBottomNavItem(
                  context,
                  icon: Icons.assignment_outlined,
                  activeIcon: Icons.assignment_rounded,
                  label: 'Siparişler',
                  pageKey: 'orders',
                  isActive: activePage == 'orders',
                ),
                _buildBottomNavItem(
                  context,
                  icon: Icons.storefront_outlined,
                  activeIcon: Icons.storefront_rounded,
                  label: 'Mağaza',
                  pageKey: 'settings',
                  isActive: activePage == 'settings' || activePage == 'menu',
                ),
                _buildBottomNavItem(
                  context,
                  icon: Icons.settings_outlined,
                  activeIcon: Icons.settings_rounded,
                  label: 'Ayarlar',
                  pageKey: 'reports',
                  isActive: activePage == 'reports' || activePage == 'regions',
                ),
              ],
            ),
          ),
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
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Active Top Indicator Bar
            Container(
              height: 3,
              width: 32,
              decoration: BoxDecoration(
                color: isActive ? const Color(0xFF5B21B6) : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 6),
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? const Color(0xFF5B21B6) : const Color(0xFF64748B),
              size: 22,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
                color: isActive ? const Color(0xFF5B21B6) : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
