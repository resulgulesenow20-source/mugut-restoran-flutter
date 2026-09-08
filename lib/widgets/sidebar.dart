import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../translations/translations.dart';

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
      {'id': 'home', 'label': t('nav_home'), 'icon': Icons.dashboard},
      {'id': 'orders', 'label': t('nav_orders'), 'icon': Icons.shopping_bag},
      {'id': 'history', 'label': t('nav_history'), 'icon': Icons.history},
      {'id': 'menu', 'label': t('nav_menu'), 'icon': Icons.restaurant_menu},
      {'id': 'campaigns', 'label': t('nav_campaigns'), 'icon': Icons.campaign},
      {'id': 'courier', 'label': t('nav_courier'), 'icon': Icons.delivery_dining},
      {'id': 'reports', 'label': t('nav_reports'), 'icon': Icons.assessment},
      {'id': 'live-support', 'label': t('nav_support'), 'icon': Icons.chat_bubble},
      {'id': 'regions', 'label': t('nav_regions'), 'icon': Icons.map},
      {'id': 'settings', 'label': t('nav_settings'), 'icon': Icons.settings},
    ];

    Widget sidebarContent = Container(
      width: 280,
      color: Colors.grey.shade100,
      child: Column(
        children: [
          // Logo & Shop Details
          Container(
            padding: const EdgeInsets.all(20.0),
            decoration: const BoxDecoration(
              color: Color(0xFF2B0F6B),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      backgroundImage: (shop?.logoUrl.isNotEmpty == true)
                          ? NetworkImage(shop!.logoUrl)
                          : null,
                      child: (shop?.logoUrl.isNotEmpty != true)
                          ? const Icon(Icons.storefront_rounded, color: Color(0xFFFFD500), size: 24)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (shop != null && shop.restaurantName.isNotEmpty)
                                ? shop.restaurantName
                                : 'Restoran',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                              letterSpacing: 0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            (shop != null && shop.ownerName.isNotEmpty)
                                ? shop.ownerName
                                : 'Yönetici',
                            style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Shop Open/Closed Toggle button
                InkWell(
                  onTap: () async {
                    try {
                      await appProvider.toggleShopStatus();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            appProvider.shopInfo?.isOpen == true
                                ? 'Dükkan artık AÇIK (Online) 🚀'
                                : 'Dükkan artık KAPALI (Offline) 🚪',
                          ),
                          backgroundColor: appProvider.shopInfo?.isOpen == true ? Colors.green : Colors.red,
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Dükkan durumu güncellenemedi.')),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    decoration: BoxDecoration(
                      color: shop?.isOpen == true ? Colors.green.shade50 : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: shop?.isOpen == true ? Colors.green.shade200 : Colors.red.shade200,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: shop?.isOpen == true ? Colors.green : Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          shop?.isOpen == true ? t('shop_open') : t('shop_closed'),
                          style: TextStyle(
                            color: shop?.isOpen == true ? Colors.green.shade800 : Colors.red.shade800,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Navigation Menu Items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: menuItems.map((item) {
                final isSelected = activePage == item['id'];
                return ListTile(
                  leading: Icon(
                    item['icon'],
                    color: isSelected ? const Color(0xFF5D3EBC) : Colors.black87,
                  ),
                  title: Text(
                    item['label'],
                    style: TextStyle(
                      color: isSelected ? const Color(0xFF5D3EBC) : Colors.black,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  selected: isSelected,
                  selectedTileColor: Colors.grey.shade200,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
                  onTap: () {
                    appProvider.setActivePage(item['id']);
                    if (isDrawer) {
                      Navigator.of(context).pop();
                    }
                  },
                );
              }).toList(),
            ),
          ),

          // Footer & Logout
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Column(
              children: [
                // Sound & Notification Test Tile
                Consumer<DataProvider>(
                  builder: (context, dataProvider, _) {
                    final isPermitted = dataProvider.isNotificationGranted;
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        dataProvider.isAudioEnabled ? Icons.notifications_active_rounded : Icons.notifications_off_rounded,
                        color: dataProvider.isAudioEnabled ? (isPermitted ? const Color(0xFF16A34A) : const Color(0xFFF97316)) : Colors.grey,
                        size: 20,
                      ),
                      title: Text(
                        dataProvider.isAudioEnabled ? (isPermitted ? t('bg_alert_active') : t('bell_sound_on')) : t('bell_sound_off'),
                        style: TextStyle(
                          color: dataProvider.isAudioEnabled ? (isPermitted ? const Color(0xFF16A34A) : const Color(0xFFF97316)) : Colors.grey,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      subtitle: !isPermitted && dataProvider.isAudioEnabled
                          ? Text(
                              t('bg_alert_desc'),
                              style: const TextStyle(fontSize: 10, color: Color(0xFFF97316)),
                            )
                          : null,
                      trailing: InkWell(
                        onTap: () async {
                          if (!dataProvider.isNotificationGranted) {
                            await dataProvider.requestAndEnableBackgroundAlerts();
                          } else {
                            await dataProvider.testSound();
                          }
                          if (context.mounted) {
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
                          }
                        },
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF5D3EBC).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isPermitted ? t('bell_test') : t('bg_alert_btn'),
                            style: const TextStyle(
                              color: Color(0xFF5D3EBC),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                // Logout Tile
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: Text(
                    t('nav_logout'),
                    style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                  ),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Çıkış Yap'),
                        content: const Text('Çıkış yapmak istediğinize emin misiniz?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('İptal'),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              appProvider.handleLogout();
                            },
                            child: const Text('Çıkış', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return isDrawer ? Drawer(child: sidebarContent) : sidebarContent;
  }

}
