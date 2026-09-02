import 'package:flutter/material.dart';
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

class ShellPage extends StatelessWidget {
  const ShellPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);
    final dataProvider = Provider.of<DataProvider>(context);
    final activePage = appProvider.activePage;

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

    // Floating Audio Unlock Banner for Web/Mobile Browsers (similar to React's lock audio popup)
    Widget? audioUnlockBanner;
    if (!dataProvider.isAudioEnabled) {
      audioUnlockBanner = Positioned(
        bottom: 20,
        right: 20,
        left: isDesktop ? null : 20,
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(30),
          color: const Color(0xFF5D3EBC),
          child: InkWell(
            onTap: () => dataProvider.enableAudio(),
            borderRadius: BorderRadius.circular(30),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Simple heartbeat indicator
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
                    style: TextStyle(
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
      // Mobile structure with AppBar and Drawer
      return Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF5D3EBC),
          foregroundColor: Colors.white,
          elevation: 1,
          title: const Text(
            'Mugyt gelsin',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Colors.white),
          ),
          centerTitle: true,
        ),
        drawer: const AppSidebar(isDrawer: true),
        body: Stack(
          children: [
            content,
            if (audioUnlockBanner != null) audioUnlockBanner,
          ],
        ),
      );
    }
  }
}
