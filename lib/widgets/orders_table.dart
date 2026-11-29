import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';
import '../providers/data_provider.dart';
import '../providers/app_provider.dart';
import '../translations/translations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class OrdersTableWidget extends StatefulWidget {
  final List<OrderModel> orders;
  final Function(String orderId, String action, {String? courierName, String? reason}) onAction;

  const OrdersTableWidget({
    super.key,
    required this.orders,
    required this.onAction,
  });

  static void showOrderDetails(
    BuildContext context,
    OrderModel order, {
    Function(String orderId, String action, {String? courierName, String? reason})? onAction,
  }) {
    _OrdersTableWidgetState.showOrderDetails(context, order, onAction: onAction);
  }

  static void showCourierReassignOrRemoveDialog(
    BuildContext context,
    OrderModel order, {
    Function(String orderId, String action, {String? courierName, String? reason})? onAction,
  }) {
    _OrdersTableWidgetState.showCourierReassignOrRemoveDialog(context, order, onAction: onAction);
  }

  @override
  State<OrdersTableWidget> createState() => _OrdersTableWidgetState();
}

class _OrdersTableWidgetState extends State<OrdersTableWidget> {
  Timer? _countdownTicker;

  @override
  void initState() {
    super.initState();
    // Real-time second-by-second ticker for live delivery countdowns
    _countdownTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdownTicker?.cancel();
    super.dispose();
  }

  String _t(BuildContext context, String k, {Map<String, String>? params}) {
    return AppTranslations.translate(k, Provider.of<AppProvider>(context, listen: false).language, params: params);
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final shop = appProvider.shopInfo;
    final t = (String k, {Map<String, String>? params}) => AppTranslations.translate(k, appProvider.language, params: params);

    if (widget.orders.isEmpty) {
      return Container(
        height: 300,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.grid_on_outlined, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              t('no_orders'),
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
          ],
        ),
      );
    }

    final double width = MediaQuery.of(context).size.width;
    final bool isDesktop = width > 900;

    if (isDesktop) {
      return _buildDesktopTable(context, shop);
    } else {
      return _buildMobileCards(context, shop);
    }
  }

  Widget _buildDesktopTable(BuildContext context, ShopModel? shop) {
    final appProvider = Provider.of<AppProvider>(context);
    final t = (String k, {Map<String, String>? params}) => AppTranslations.translate(k, appProvider.language, params: params);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 24,
        headingRowColor: WidgetStateProperty.all(const Color(0xFFF1F3F5)),
        columns: [
          DataColumn(label: Text('${t('table_customer')} & ${t('table_platform')}', style: const TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(label: Text(t('table_summary'), style: const TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(label: Text('${t('table_total')} & ${t('table_payment')}', style: const TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(label: Text(t('table_contact'), style: const TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(label: Text(t('table_status'), style: const TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(label: Text(t('table_action'), style: const TextStyle(fontWeight: FontWeight.bold))),
        ],
        rows: widget.orders.map((order) {
          final isNew = order.status.toLowerCase().contains('yeni') || order.status.toLowerCase().contains('onay');
          
          return DataRow(
            color: WidgetStateProperty.resolveWith<Color?>((states) {
              if (isNew) return const Color(0xFFEBE6F8).withOpacity(0.4);
              return null;
            }),
            cells: [
              // Müşteri & Platform
              DataCell(
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: Color(0xFF5D3EBC),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        order.platform.isNotEmpty ? order.platform[0] : 'M',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(order.customer, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        Text(order.platform, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
              // Sipariş Özeti
              DataCell(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      order.summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 12, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(order.time, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
              // Tutar & Ödeme
              DataCell(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${order.total} TMT', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 2),
                    _buildPaymentPill(order.payment),
                  ],
                ),
              ),
              // İletişim
              DataCell(
                Row(
                  children: [
                    Icon(Icons.phone_iphone, size: 14, color: Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text(order.contact, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                  ],
                ),
              ),
              // Durum & Canlı Geri Sayım & Kurye Rozeti
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildStatusPill(context, order.status),
                    const SizedBox(width: 6),
                    _buildCardCountdownBadge(context, order, shop),
                    if (order.courierName != null && order.courierName!.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () => showCourierReassignOrRemoveDialog(context, order),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF5D3EBC).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF5D3EBC).withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.two_wheeler_rounded, size: 13, color: Color(0xFF5D3EBC)),
                              const SizedBox(width: 4),
                              Text(
                                order.courierName!,
                                style: const TextStyle(color: Color(0xFF5D3EBC), fontWeight: FontWeight.bold, fontSize: 11),
                              ),
                              const SizedBox(width: 3),
                              const Icon(Icons.swap_horiz_rounded, size: 12, color: Color(0xFF5D3EBC)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // İşlemler
              DataCell(
                Row(
                  children: [
                    // Details button
                    IconButton(
                      icon: const Icon(Icons.visibility, color: Colors.blue),
                      tooltip: t('order_tooltip_detail'),
                      onPressed: () => _showOrderDetailsDialog(context, order),
                    ),
                    // Kuryer Çalşyr / Çykar button
                    if (order.type != 'delivered' && order.type != 'cancelled' && (order.courierName != null && order.courierName!.isNotEmpty || order.type == 'on-way'))
                      IconButton(
                        icon: const Icon(Icons.swap_horiz_rounded, color: Color(0xFF5D3EBC)),
                        tooltip: 'Kuryer Çalşyr / Çykar',
                        onPressed: () => showCourierReassignOrRemoveDialog(context, order),
                      ),
                    // Map button if available
                    if (order.timestamp != null)
                      IconButton(
                        icon: const Icon(Icons.map, color: Colors.teal),
                        tooltip: t('order_tooltip_map'),
                        onPressed: () {},
                      ),
                    
                    // Accept/Next Step Button
                    const SizedBox(width: 4),
                    _buildActionButton(context, order),

                    // Reject Button
                    if (order.type != 'delivered' && order.type != 'cancelled')
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        tooltip: t('order_tooltip_cancel'),
                        onPressed: () => _confirmRejectOrder(context, order),
                      ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCardCountdownBadge(BuildContext context, OrderModel order, ShopModel? shop) {
    final statusLower = order.status.toLowerCase();
    final typeLower = order.type.toLowerCase();

    // Do not show on completed or cancelled orders
    if (typeLower == 'delivered' ||
        typeLower == 'cancelled' ||
        statusLower.contains('teslim') ||
        statusLower.contains('delivered') ||
        statusLower.contains('tamam') ||
        statusLower.contains('gowşur') ||
        statusLower.contains('iptal') ||
        statusLower.contains('cancel') ||
        statusLower.contains('red') ||
        statusLower.contains('ýatyr')) {
      return const SizedBox.shrink();
    }

    // 1. Get delivery duration in minutes
    int durationMinutes = 35; // Default 35 mins
    String raw = order.deliveryTime ?? '';
    if (raw.isEmpty && shop != null) {
      raw = shop.deliveryTime;
    }
    if (raw.isNotEmpty) {
      final matches = RegExp(r'\d+')
          .allMatches(raw)
          .map((m) => int.tryParse(m.group(0)!) ?? 0)
          .where((n) => n > 0)
          .toList();
      if (matches.isNotEmpty) {
        durationMinutes = matches.last;
      }
    }

    // 2. Get order start time
    DateTime? startTime;
    if (order.timestamp != null) {
      startTime = order.timestamp!.toDate();
    } else if (order.time.isNotEmpty) {
      try {
        final parts = order.time.split(':');
        if (parts.length >= 2) {
          final h = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          if (h != null && m != null) {
            final now = DateTime.now();
            DateTime dt = DateTime(now.year, now.month, now.day, h, m);
            if (dt.isAfter(now)) {
              dt = dt.subtract(const Duration(days: 1));
            }
            startTime = dt;
          }
        }
      } catch (_) {}
    }
    startTime ??= DateTime.now();

    // 3. Compute remaining
    final deadline = startTime.add(Duration(minutes: durationMinutes));
    final remaining = deadline.difference(DateTime.now());
    final remainingSeconds = remaining.inSeconds;

    Color bgColor;
    Color borderColor;
    Color textColor;
    IconData icon;
    String timeText;

    if (remainingSeconds > 0) {
      final m = remainingSeconds ~/ 60;
      final s = remainingSeconds % 60;
      timeText = '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';

      if (remainingSeconds > (durationMinutes * 60 * 0.5)) {
        // Plenty of time: Fresh light emerald green
        bgColor = const Color(0xFFF0FDF4);
        borderColor = const Color(0xFF86EFAC);
        textColor = const Color(0xFF16A34A);
        icon = Icons.timer_outlined;
      } else if (remainingSeconds > (durationMinutes * 60 * 0.25)) {
        // Decreasing: Warm Amber
        bgColor = const Color(0xFFFEF3C7);
        borderColor = const Color(0xFFFCD34D);
        textColor = const Color(0xFFD97706);
        icon = Icons.hourglass_top_rounded;
      } else {
        // Critical: Bright Orange
        bgColor = const Color(0xFFFFEDD5);
        borderColor = const Color(0xFFFDBA74);
        textColor = const Color(0xFFEA580C);
        icon = Icons.alarm_rounded;
      }
    } else {
      // Overdue: Alert Red
      final overdueSeconds = remainingSeconds.abs();
      final m = overdueSeconds ~/ 60;
      final s = overdueSeconds % 60;
      timeText = '-${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
      bgColor = const Color(0xFFFEE2E2);
      borderColor = const Color(0xFFFCA5A5);
      textColor = const Color(0xFFDC2626);
      icon = Icons.warning_amber_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 1.1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: textColor),
          const SizedBox(width: 3),
          Text(
            '$timeText min',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: textColor,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileCards(BuildContext context, ShopModel? shop) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: widget.orders.length,
      itemBuilder: (ctx, idx) {
        final order = widget.orders[idx];
        final double totalVal = double.tryParse(order.total) ?? 0.0;
        final String priceStr = totalVal.toStringAsFixed(2);
        final String shortId = order.id.length > 5 ? order.id.substring(order.id.length - 5) : order.id;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0).withValues(alpha: 0.8), width: 1),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _showOrderDetailsDialog(context, order),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Row 1: #id + Status badge + Price
                    Row(
                      children: [
                        Text(
                          '#$shortId',
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w900,
                            fontSize: 16.5,
                            color: const Color(0xFF0F172A),
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(width: 10),
                        _buildStatusBadgeCustom(order.status),
                        const Spacer(),
                        Text(
                          '$priceStr TMT',
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w900,
                            fontSize: 16.5,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Row 2: Customer • Summary
                    Text(
                      '${order.customer} • ${order.summary}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Divider line
                    Container(height: 1, color: const Color(0xFFF1F5F9)),
                    const SizedBox(height: 12),

                    // Row 3: Time | Payment
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          order.time,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Container(
                          width: 1,
                          height: 12,
                          color: const Color(0xFFE2E8F0),
                        ),
                        const SizedBox(width: 16),
                        const Icon(
                          Icons.credit_card_outlined,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _getPaymentSimpleTitle(order.payment),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadgeCustom(String status) {
    final s = status.toLowerCase();
    String text = 'Tamamlandy';
    Color bg = const Color(0xFFEDFDF2);
    Color fg = const Color(0xFF16A34A);
    IconData icon = Icons.check_circle_rounded;

    if (s.contains('yeni') || s.contains('onay') || s.contains('täze') || s.contains('garaş')) {
      text = 'Garaşylýar';
      bg = const Color(0xFFFEF3C7);
      fg = const Color(0xFFD97706);
      icon = Icons.access_time_rounded;
    } else if (s.contains('hazır') || s.contains('prep') || s.contains('taýýarlan')) {
      text = 'Taýynlanylýar';
      bg = const Color(0xFFE0F2FE);
      fg = const Color(0xFF0284C7);
      icon = Icons.restaurant_rounded;
    } else if (s.contains('yol') || s.contains('way') || s.contains('ýol')) {
      text = 'Ýolda';
      bg = const Color(0xFFFFEDD5);
      fg = const Color(0xFFEA580C);
      icon = Icons.delivery_dining_rounded;
    } else if (s.contains('iptal') || s.contains('cancel') || s.contains('ýatyr')) {
      text = 'Ýatyryldy';
      bg = const Color(0xFFFEE2E2);
      fg = const Color(0xFFDC2626);
      icon = Icons.cancel_rounded;
    } else {
      // Delivered / Tamamlandy
      text = 'Tamamlandy';
      bg = const Color(0xFFEDFDF2);
      fg = const Color(0xFF16A34A);
      icon = Icons.check_circle_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }

  String _getPaymentSimpleTitle(String payment) {
    final p = payment.toLowerCase();
    if (p.contains('kart') || p.contains('card') || p.contains('terminal')) {
      return 'Kart';
    }
    return 'Nagt';
  }

  Widget _buildStatusPill(BuildContext context, String status) {
    final s = status.toLowerCase();
    final t = (String k, {Map<String, String>? params}) => _t(context, k, params: params);
    String label = t('order_status_completed');
    Color bg = const Color(0xFF16A34A);
    Color fg = Colors.white;
    IconData icon = Icons.check_circle_rounded;
    Gradient? gradient;

    if (s.contains('yeni') || s.contains('onay bekliyor') || s.contains('täze')) {
      label = 'Täze';
      gradient = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF7C3AED), Color(0xFF5D3EBC)],
      );
      fg = Colors.white;
      icon = Icons.bolt_rounded;
    } else if (s.contains('hazır') || s.contains('preparing') || s.contains('hazırlanıyor') || s.contains('taýýarlan')) {
      label = t('order_status_preparing');
      bg = const Color(0xFF0284C7); // Icy Bright Ocean Blue
      fg = Colors.white;
      icon = Icons.access_time_filled_rounded;
    } else if (s.contains('yol') || s.contains('way') || s.contains('on_the_way')) {
      label = t('order_status_onway');
      bg = const Color(0xFFEA580C); // Vibrant Neon Orange
      fg = Colors.white;
      icon = Icons.delivery_dining_rounded;
    } else if (s.contains('iptal') || s.contains('cancel') || s.contains('ýatyr')) {
      label = t('order_status_cancelled');
      bg = const Color(0xFFDC2626); // Vivid Red
      fg = Colors.white;
      icon = Icons.cancel_rounded;
    } else if (s.contains('teslim') || s.contains('delivered') || s.contains('tamam') || s.contains('gowşur')) {
      label = t('order_status_completed');
      bg = const Color(0xFF16A34A); // Emerald Green
      fg = Colors.white;
      icon = Icons.check_circle_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: gradient == null ? bg : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: (gradient != null ? const Color(0xFF5D3EBC) : bg).withValues(alpha: 0.35),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: fg, size: 12),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.nunito(
              color: fg,
              fontWeight: FontWeight.w900,
              fontSize: 11,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentPill(String payment) {
    final p = payment.toLowerCase();
    String label = 'Nagt';
    IconData icon = Icons.payments_rounded;
    Color bg = const Color(0xFFF1F5F9);
    Color fg = const Color(0xFF0F172A);
    Color iconColor = const Color(0xFF16A34A);

    if (p.contains('online') || p.contains('onlaýn')) {
      label = 'Onlaýn';
      icon = Icons.smartphone_rounded;
      bg = const Color(0xFFF0FDFA);
      fg = const Color(0xFF0F766E);
      iconColor = const Color(0xFF0D9488);
    } else if (p.contains('kart')) {
      label = 'Kart';
      icon = Icons.credit_card_rounded;
      bg = const Color(0xFFEFF6FF);
      fg = const Color(0xFF1D4ED8);
      iconColor = const Color(0xFF2563EB);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: iconColor),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: fg, fontSize: 10.5, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, OrderModel order, {bool isMobile = false}) {
    if (order.type == 'delivered' || order.type == 'cancelled') {
      return const SizedBox.shrink();
    }

    final t = (String k, {Map<String, String>? params}) => _t(context, k, params: params);
    String label = 'Tassykla';
    IconData icon = Icons.check;
    Color color = const Color(0xFF5D3EBC);

    if (order.isTaxiOrder) {
      if (order.type == 'new') {
        label = 'Kabul et';
        icon = Icons.check_circle_rounded;
        color = const Color(0xFF16A34A);
      } else if (order.type == 'ready') {
        label = 'Ýola çykdym';
        icon = Icons.local_taxi_rounded;
        color = const Color(0xFF5D3EBC);
      } else if (order.type == 'on-way') {
        if (order.status.contains('Ýetip') || order.status.contains('arrived')) {
          label = 'Tamamlandy';
          icon = Icons.flag_rounded;
          color = const Color(0xFF0D9488);
        } else {
          label = 'Bardym';
          icon = Icons.pin_drop_rounded;
          color = const Color(0xFFD97706);
        }
      }
    } else if (order.type == 'ready') {
      label = t('order_status_onway');
      icon = Icons.local_shipping;
      color = Colors.blue;
    } else if (order.type == 'on-way') {
      label = 'Gowşur';
      icon = Icons.check_circle_outline;
      color = Colors.green;
    }

    final VoidCallback onPressed = () {
      if (order.isTaxiOrder) {
        if (order.type == 'new') {
          widget.onAction(order.firestoreId, 'accept');
        } else if (order.type == 'ready') {
          widget.onAction(order.firestoreId, 'on_way');
        } else if (order.type == 'on-way') {
          if (order.status.contains('Ýetip') || order.status.contains('arrived')) {
            widget.onAction(order.firestoreId, 'delivered');
          } else {
            widget.onAction(order.firestoreId, 'arrived');
          }
        }
        return;
      }

      if (order.type == 'ready') {
        // Ask for courier or direct dispatch
        _showCourierSelectDialog(context, order);
      } else if (order.type == 'on-way') {
        widget.onAction(order.firestoreId, 'delivered');
      } else {
        widget.onAction(order.firestoreId, 'accept');
      }
    };

    if (isMobile) {
      return ElevatedButton.icon(
        icon: Icon(icon, size: 16),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          elevation: 0,
        ),
        onPressed: onPressed,
      );
    }

    return ElevatedButton.icon(
      icon: Icon(icon, size: 14),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 0,
      ),
      onPressed: onPressed,
    );
  }

  static void showCourierSelectDialog(
    BuildContext context,
    OrderModel order, {
    Function(String orderId, String action, {String? courierName, String? reason})? onAction,
  }) {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.directions_bike, color: Color(0xFF5D3EBC)),
            SizedBox(width: 8),
            Text(
              'Kuryer Saýlaň / Ýola Çykar',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Müşderi: ${order.customer} • Jemi: ${order.total} TMT\nSargydy ýola çykarmak üçin aşakdaky görnüşlerden saýlaň:',
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),
              // Direct dispatch / deliver myself option
              Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.flash_on_rounded, color: Colors.white, size: 18),
                  label: const Text(
                    'Özüm eltip berýärin / Göni ýola çykar',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    onAction?.call(order.firestoreId, 'on_way', courierName: 'Özüm');
                  },
                ),
              ),
              if (dataProvider.courierNames.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6.0),
                  child: Text('Kuryerler:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
                ),
                ...dataProvider.courierNames.map((name) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey.shade100,
                        foregroundColor: Colors.black87,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        onAction?.call(order.firestoreId, 'on_way', courierName: name);
                      },
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: const Color(0xFFEBE6F8),
                            child: Text(
                              name.isNotEmpty ? name[0] : 'K',
                              style: const TextStyle(color: Color(0xFF5D3EBC), fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Ýap'),
          ),
        ],
      ),
    );
  }

  /// Kuryeniň üstünden paketi aýyrmak ýa-da başga kuryerä geçirmek dialogy
  static void showCourierReassignOrRemoveDialog(
    BuildContext context,
    OrderModel order, {
    Function(String orderId, String action, {String? courierName, String? reason})? onAction,
  }) {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    final currentCourier = order.courierName?.trim() ?? '';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF5D3EBC).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.swap_horiz_rounded, color: Color(0xFF5D3EBC), size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kuryer Çalşyrmak / Çykarmak',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Paketi başga kuryerä geçiriň ýa-da üstünden aýryň',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.normal),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Info Box (Müşderi & Häzirki kuryer)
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Sargyt #${order.dailyOrderNumber > 0 ? order.dailyOrderNumber : order.id}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B)),
                          ),
                          Text(
                            '${order.total} TMT',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF16A34A)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Müşderi: ${order.customer} • ${order.time}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.delivery_dining_rounded, size: 16, color: Color(0xFFE11D48)),
                          const SizedBox(width: 6),
                          const Text(
                            'Häzirki Kuryer: ',
                            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: currentCourier.isNotEmpty ? const Color(0xFFE11D48).withValues(alpha: 0.1) : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              currentCourier.isNotEmpty ? currentCourier : 'Bellenmedik',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: currentCourier.isNotEmpty ? const Color(0xFFE11D48) : Colors.grey.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 1. BAŞGA KURYERÄ GEÇİR
                const Row(
                  children: [
                    Icon(Icons.person_add_alt_1_rounded, size: 16, color: Color(0xFF2563EB)),
                    SizedBox(width: 6),
                    Text(
                      '1. Başga Kuryerä Geçir (Çalşyr):',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Özüm eltip berýärin
                if (currentCourier != 'Özüm')
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6.0),
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.storefront_rounded, size: 16, color: Color(0xFF2563EB)),
                      label: const Text('Özüm eltip berýärin (Dükanyň özi)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2563EB),
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await dataProvider.changeOrderCourier(order.firestoreId, 'Özüm');
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Paket 'Özüm' kuryerine üstünlikli geçirildi!"),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                    ),
                  ),

                // Kurye listesi
                ...dataProvider.courierNames.map((name) {
                  final isCurrent = name.trim().toLowerCase() == currentCourier.toLowerCase();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6.0),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isCurrent ? Colors.grey.shade200 : Colors.white,
                        foregroundColor: isCurrent ? Colors.grey : const Color(0xFF1E293B),
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: isCurrent ? Colors.grey.shade300 : const Color(0xFFCBD5E1)),
                        ),
                      ),
                      onPressed: isCurrent
                          ? null
                          : () async {
                              Navigator.pop(ctx);
                              await dataProvider.changeOrderCourier(order.firestoreId, name);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Paket '$name' kuryerine üstünlikli geçirildi!"),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            },
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: isCurrent ? Colors.grey.shade300 : const Color(0xFFEBE6F8),
                            child: Text(
                              name.isNotEmpty ? name[0] : 'K',
                              style: TextStyle(
                                color: isCurrent ? Colors.grey.shade600 : const Color(0xFF5D3EBC),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              name,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: isCurrent ? Colors.grey.shade600 : Colors.black87,
                              ),
                            ),
                          ),
                          if (isCurrent)
                            const Text(
                              '(Häzirki)',
                              style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey),
                            )
                          else
                            const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Color(0xFF94A3B8)),
                        ],
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 14),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                const SizedBox(height: 14),

                // 2. KURYEDEN AÝYR / BOŞAT
                const Row(
                  children: [
                    Icon(Icons.person_remove_rounded, size: 16, color: Color(0xFFDC2626)),
                    SizedBox(width: 6),
                    Text(
                      '2. Kuryeniň Üstünden Çykar (Aýyr):',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFFDC2626)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Option A: Kuryeden aýyryp Taýynlanylýar / Mutfaga yzyna al
                InkWell(
                  onTap: () async {
                    Navigator.pop(ctx);
                    await dataProvider.changeOrderCourier(order.firestoreId, null, returnToPreparing: true);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Paket kuryeden aýryldy we taýynlanylýar sanawyna yzyna alyndy."),
                        backgroundColor: Color(0xFFD97706),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.restaurant_rounded, color: Color(0xFFD97706), size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kuryeden aýyr we Taýynlanylýar sanawyna geçir',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFFB45309)),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Ýalňyşlyk bilen ýola çykarylan bolsa, kuryeden çykarylyp aşhana/mutfaga yzyna alnar.',
                                style: TextStyle(fontSize: 11, color: Color(0xFF92400E)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Option B: Diňe kuryeni aýyr (Ýolda galsyn ýöne kuryesiz)
                InkWell(
                  onTap: () async {
                    Navigator.pop(ctx);
                    await dataProvider.changeOrderCourier(order.firestoreId, null, returnToPreparing: false);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Paket kuryeden aýryldy (Kuryer bellenmedik)."),
                        backgroundColor: Colors.blueGrey,
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.person_remove_rounded, color: Color(0xFF64748B), size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Diňe kuryeni aýyr (Kuryersiz ýolda galsyn)',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Paket ýolda galar, emma haýsy kuryerdedigi aýrylar.',
                                style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Ýap', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  static void confirmRejectOrderStatic(
    BuildContext context,
    OrderModel order, {
    Function(String orderId, String action, {String? courierName, String? reason})? onAction,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _OrderCancelReasonDialog(
        order: order,
        onConfirm: (reason) {
          onAction?.call(order.firestoreId, 'reject', reason: reason);
        },
      ),
    );
  }

  void _confirmRejectOrder(BuildContext context, OrderModel order) {
    confirmRejectOrderStatic(context, order, onAction: widget.onAction);
  }

  void _showCourierSelectDialog(BuildContext context, OrderModel order) {
    showCourierSelectDialog(context, order, onAction: widget.onAction);
  }

  static void showOrderDetails(
    BuildContext context,
    OrderModel order, {
    Function(String orderId, String action, {String? courierName, String? reason})? onAction,
    Function(OrderModel order)? onSelectCourier,
    Function(OrderModel order)? onReject,
  }) {
    final isMobile = MediaQuery.of(context).size.width < 650;
    final actionCallback = onAction ?? (id, action, {courierName, reason}) {};
    final courierCallback = onSelectCourier ?? (o) {
      showCourierSelectDialog(context, o, onAction: actionCallback);
    };
    final rejectCallback = onReject ?? (o) {
      confirmRejectOrderStatic(context, o, onAction: actionCallback);
    };

    if (isMobile) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => _OrderDetailsModal(
          order: order,
          onAction: actionCallback,
          onSelectCourier: courierCallback,
          onReject: rejectCallback,
          isMobile: true,
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540, maxHeight: 750),
            child: _OrderDetailsModal(
              order: order,
              onAction: actionCallback,
              onSelectCourier: courierCallback,
              onReject: rejectCallback,
              isMobile: false,
            ),
          ),
        ),
      );
    }
  }

  void _showOrderDetailsDialog(BuildContext context, OrderModel order) {
    showOrderDetails(context, order, onAction: widget.onAction);
  }
}

class _OrderDetailsModal extends StatefulWidget {
  final OrderModel order;
  final Function(String orderId, String action, {String? courierName, String? reason}) onAction;
  final Function(OrderModel order) onSelectCourier;
  final Function(OrderModel order) onReject;
  final bool isMobile;

  const _OrderDetailsModal({
    required this.order,
    required this.onAction,
    required this.onSelectCourier,
    required this.onReject,
    required this.isMobile,
  });

  @override
  State<_OrderDetailsModal> createState() => _OrderDetailsModalState();
}

class _OrderDetailsModalState extends State<_OrderDetailsModal> {
  String? _displayFloor;
  String? _displayDoorNo;
  String? _displayBuildingNo;
  String? _displayStreet;
  String? _displayAddressDescription;
  String? _displayDistrict;
  String? _displayCity;
  bool _isLoadingAddress = false;
  Timer? _countdownTimer;
  String? _deliveryTime;
  int? _customDurationMinutes;

  String t(String k, {Map<String, String>? params}) {
    return AppTranslations.translate(
      k,
      Provider.of<AppProvider>(context, listen: false).language,
      params: params,
    );
  }

  @override
  void initState() {
    super.initState();
    _displayFloor = widget.order.floor;
    _displayDoorNo = widget.order.doorNo;
    _displayBuildingNo = widget.order.buildingNo;
    _displayStreet = widget.order.street;
    _displayAddressDescription = widget.order.addressDescription;
    _displayDistrict = widget.order.district;
    _displayCity = widget.order.city;
    _deliveryTime = widget.order.deliveryTime;

    // Her saniye geri sayımı güncelle
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });

    if ((_displayFloor == null || _displayFloor!.isEmpty) ||
        (_displayDoorNo == null || _displayDoorNo!.isEmpty) ||
        (_displayStreet == null || _displayStreet!.isEmpty) ||
        (_displayBuildingNo == null || _displayBuildingNo!.isEmpty)) {
      _fetchAddressDetails();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchAddressDetails() async {
    final uid = widget.order.customerUid;
    if (uid == null || uid.isEmpty) return;

    if (mounted) setState(() => _isLoadingAddress = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('addresses')
          .get();

      if (snap.docs.isEmpty) {
        if (mounted) setState(() => _isLoadingAddress = false);
        return;
      }

      QueryDocumentSnapshot<Map<String, dynamic>>? matchedDoc;
      for (final doc in snap.docs) {
        final data = doc.data();
        final full = (data['fullAddress'] ?? '').toString();
        if (full.isNotEmpty && widget.order.address.contains(full)) {
          matchedDoc = doc;
          break;
        }
      }
      matchedDoc ??= snap.docs.firstWhere(
        (d) => d.data()['isDefault'] == true,
        orElse: () => snap.docs.first,
      );

      final data = matchedDoc.data();
      final floor = data['floor']?.toString() ?? data['kat']?.toString() ?? data['gat']?.toString() ?? '';
      final doorNo = data['doorNo']?.toString() ?? data['daire']?.toString() ?? data['kapy']?.toString() ?? data['gapy']?.toString() ?? '';
      final buildingNo = data['buildingNo']?.toString() ?? data['jay']?.toString() ?? data['bina']?.toString() ?? '';
      final street = data['street']?.toString() ?? data['koche']?.toString() ?? data['koce']?.toString() ?? data['cadde']?.toString() ?? '';
      final fullAddress = data['fullAddress']?.toString() ?? data['address']?.toString() ?? '';
      final addressDesc = data['addressDescription']?.toString() ?? data['details']?.toString() ?? data['aciklama']?.toString() ?? '';
      final district = data['district']?.toString() ?? data['etrap']?.toString() ?? '';
      final city = data['city']?.toString() ?? data['saher']?.toString() ?? '';

      if (mounted) {
        setState(() {
          if (floor.isNotEmpty) _displayFloor = floor;
          if (doorNo.isNotEmpty) _displayDoorNo = doorNo;
          if (buildingNo.isNotEmpty) _displayBuildingNo = buildingNo;
          if (street.isNotEmpty) _displayStreet = street;
          if (addressDesc.isNotEmpty) {
            _displayAddressDescription = addressDesc;
          } else if (fullAddress.isNotEmpty && fullAddress != widget.order.address) {
            _displayAddressDescription = fullAddress;
          }
          if (district.isNotEmpty) _displayDistrict = district;
          if (city.isNotEmpty) _displayCity = city;
          _isLoadingAddress = false;
        });

        // Cache into Emirler document in Firestore
        try {
          await FirebaseFirestore.instance.collection('Emirler').doc(widget.order.firestoreId).update({
            if (floor.isNotEmpty) 'floor': floor,
            if (doorNo.isNotEmpty) 'doorNo': doorNo,
            if (buildingNo.isNotEmpty) 'buildingNo': buildingNo,
            if (street.isNotEmpty) 'street': street,
            if (_displayAddressDescription?.isNotEmpty == true) 'addressDescription': _displayAddressDescription,
            if (district.isNotEmpty) 'district': district,
            if (city.isNotEmpty) 'city': city,
          });
        } catch (_) {}
      }
    } catch (e) {
      debugPrint("Error fetching customer address details: $e");
      if (mounted) setState(() => _isLoadingAddress = false);
    }
  }

  Future<void> _makeCall(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (clean.isEmpty) return;
    final uri = Uri.parse('tel:$clean');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (_) {}
  }

  Widget _buildAddressBadge(IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          RichText(
            text: TextSpan(
              style: TextStyle(fontSize: 12.5, color: color),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text: value,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem({
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 19),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: rowContent,
      );
    }
    return rowContent;
  }

  int _getDeliveryDurationMinutes() {
    if (_customDurationMinutes != null) {
      return _customDurationMinutes!;
    }
    String raw = _deliveryTime ?? '';
    if (raw.isEmpty) {
      try {
        final shop = Provider.of<AppProvider>(context, listen: false).shopInfo;
        raw = shop?.deliveryTime ?? '';
      } catch (_) {}
    }
    if (raw.isNotEmpty) {
      final matches = RegExp(r'\d+')
          .allMatches(raw)
          .map((m) => int.tryParse(m.group(0)!) ?? 0)
          .where((n) => n > 0)
          .toList();
      if (matches.isNotEmpty) {
        return matches.last;
      }
    }
    return 35; // Varsayılan 35 dakika
  }

  DateTime? _getOrderStartTime() {
    if (widget.order.timestamp != null) {
      return widget.order.timestamp!.toDate();
    }
    if (widget.order.time.isNotEmpty) {
      try {
        final parts = widget.order.time.split(':');
        if (parts.length >= 2) {
          final h = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          if (h != null && m != null) {
            final now = DateTime.now();
            DateTime dt = DateTime(now.year, now.month, now.day, h, m);
            if (dt.isAfter(now)) {
              dt = dt.subtract(const Duration(days: 1));
            }
            return dt;
          }
        }
      } catch (_) {}
    }
    return null;
  }

  Widget _buildDeliveryCountdownBadge() {
    final order = widget.order;
    final statusLower = order.status.toLowerCase();

    // Teslim edilmiş veya iptal edilmiş siparişler
    if (order.type == 'delivered' ||
        statusLower.contains('teslim') ||
        statusLower.contains('tamam')) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF86EFAC), width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.check_circle_rounded, size: 13, color: Color(0xFF15803D)),
            SizedBox(width: 4),
            Text(
              'Gowşuryldy',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF15803D),
              ),
            ),
          ],
        ),
      );
    }

    if (order.type == 'cancelled' || statusLower.contains('iptal')) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFFCA5A5), width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cancel_rounded, size: 13, color: Color(0xFFB91C1C)),
            const SizedBox(width: 4),
            Text(
              t('order_status_cancelled'),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFFB91C1C),
              ),
            ),
          ],
        ),
      );
    }

    final durationMinutes = _getDeliveryDurationMinutes();
    final startTime = _getOrderStartTime() ??
        DateTime.now().subtract(const Duration(minutes: 5));
    final deadline = startTime.add(Duration(minutes: durationMinutes));
    final remaining = deadline.difference(DateTime.now());
    final remainingSeconds = remaining.inSeconds;
    final totalSeconds = durationMinutes * 60;
    final ratio = totalSeconds > 0
        ? (remainingSeconds / totalSeconds).clamp(0.0, 1.0)
        : 0.0;

    Color bgColor;
    Color borderColor;
    Color textColor;
    IconData icon;
    String timeFormatted;
    String statusLabel;

    if (remainingSeconds > 0) {
      final m = remainingSeconds ~/ 60;
      final s = remainingSeconds % 60;
      timeFormatted =
          '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';

      if (ratio > 0.50) {
        // Ýaşyl (Wagt ýeterlik, %50-den köp)
        bgColor = const Color(0xFFDCFCE7);
        borderColor = const Color(0xFF4ADE80);
        textColor = const Color(0xFF15803D);
        icon = Icons.timer_outlined;
        statusLabel = 'Eltip bermek';
      } else if (ratio > 0.25) {
        // Sary / Kehribar (Wagt azalýar, %25-%50 arasy)
        bgColor = const Color(0xFFFEF3C7);
        borderColor = const Color(0xFFFBBF24);
        textColor = const Color(0xFFB45309);
        icon = Icons.hourglass_top_rounded;
        statusLabel = t('order_status_decreasing');
      } else {
        // Mämişi / Gyzyl (Soňky minutlar, %25-iň aşagy)
        bgColor = const Color(0xFFFFEDD5);
        borderColor = const Color(0xFFFB923C);
        textColor = const Color(0xFFC2410C);
        icon = Icons.alarm_rounded;
        statusLabel = 'Gyssagly';
      }
    } else {
      // Goýy Gyzyl (Wagt doldy / Gijikme)
      final overSeconds = remainingSeconds.abs();
      final m = overSeconds ~/ 60;
      final s = overSeconds % 60;
      timeFormatted =
          '+${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
      bgColor = const Color(0xFFFEE2E2);
      borderColor = const Color(0xFFDC2626);
      textColor = const Color(0xFFB91C1C);
      icon = Icons.warning_amber_rounded;
      statusLabel = 'Gijikme';
    }

    return InkWell(
      onTap: () => _showDurationEditDialog(durationMinutes),
      borderRadius: BorderRadius.circular(8),
      child: Tooltip(
        message: '${t("order_duration_label")}: $durationMinutes min (${t("order_change")})',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: borderColor.withValues(alpha: 0.18),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: textColor),
              const SizedBox(width: 4),
              Text(
                timeFormatted,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 12.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 3),
              Text(
                statusLabel,
                style: TextStyle(
                  color: textColor.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w700,
                  fontSize: 9.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDurationEditDialog(int currentDuration) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.access_time_filled_rounded, color: Color(0xFF2B0F6B)),
              const SizedBox(width: 8),
              Text(t('order_duration_popup_title'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('order_duration_current', params: {'minutes': currentDuration.toString()}),
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
              const SizedBox(height: 14),
              Text(t('order_duration_select_new'),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [20, 30, 45, 60].map((min) {
                  return ActionChip(
                    label: Text('$min min'),
                    backgroundColor: currentDuration == min
                        ? const Color(0xFF2B0F6B)
                        : Colors.grey.shade100,
                    labelStyle: TextStyle(
                      color: currentDuration == min
                          ? Colors.white
                          : Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                    onPressed: () => _updateDuration(min, ctx),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _updateDuration(currentDuration + 10, ctx),
                      icon: const Icon(Icons.add, size: 14),
                      label:
                          const Text('+10 min', style: TextStyle(fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2B0F6B),
                        side: const BorderSide(color: Color(0xFF2B0F6B)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _updateDuration(currentDuration + 15, ctx),
                      icon: const Icon(Icons.add, size: 14),
                      label:
                          const Text('+15 min', style: TextStyle(fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2B0F6B),
                        side: const BorderSide(color: Color(0xFF2B0F6B)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Ýap'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _updateDuration(
      int newMinutes, BuildContext dialogContext) async {
    Navigator.pop(dialogContext);
    setState(() {
      _customDurationMinutes = newMinutes;
      _deliveryTime = '$newMinutes min';
    });
    try {
      await FirebaseFirestore.instance
          .collection('Emirler')
          .doc(widget.order.firestoreId)
          .update({'deliveryTime': '$newMinutes min'});
    } catch (e) {
      debugPrint('Error updating delivery time: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final isMobile = widget.isMobile;
    final containerRadius = isMobile
        ? const BorderRadius.vertical(top: Radius.circular(20))
        : BorderRadius.circular(16);

    return Container(
      height: isMobile ? MediaQuery.of(context).size.height * 0.88 : null,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: containerRadius,
      ),
      child: Column(
        mainAxisSize: isMobile ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (isMobile) ...[
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],

          // Top Header Row
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        t('order_detail_title'),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF7C3AED), Color(0xFF5D3EBC)],
                          ),
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF5D3EBC).withValues(alpha: 0.25),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Text(
                          'Sargyt #${order.dailyOrderNumber}',
                          style: GoogleFonts.nunito(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1EDFC),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '#${order.id.length > 5 ? order.id.substring(order.id.length - 5) : order.id}',
                          style: const TextStyle(
                            color: Color(0xFF5D3EBC),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(order.status),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.grey),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Scrollable Body Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Customer & Phone Row
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: const Color(0xFF2B0F6B),
                          child: Text(
                            order.customer.isNotEmpty ? order.customer[0].toUpperCase() : 'M',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.customer,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: Color(0xFF0F172A)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                order.contact.isNotEmpty ? order.contact : t('order_no_phone'),
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildDeliveryCountdownBadge(),
                            if (order.contact.isNotEmpty && order.contact != '-') ...[
                              const SizedBox(height: 6),
                              ElevatedButton.icon(
                                onPressed: () => _makeCall(order.contact),
                                icon: const Icon(Icons.phone_rounded, size: 14),
                                label: const Text('Jaň et', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF16A34A),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  elevation: 0,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. Delivery Address & Map Box
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.location_on_rounded, color: Color(0xFFDC2626), size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t('order_delivery_address'),
                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    order.address.isNotEmpty ? order.address : t('order_no_address'),
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF1E293B)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        // Köçe, Jaý, Gat, Gapy Badges
                        if ((_displayStreet?.isNotEmpty == true) ||
                            (_displayBuildingNo?.isNotEmpty == true) ||
                            (_displayFloor?.isNotEmpty == true) ||
                            (_displayDoorNo?.isNotEmpty == true)) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (_displayStreet?.isNotEmpty == true)
                                _buildAddressBadge(
                                  Icons.add_road_rounded,
                                  'Köçe',
                                  _displayStreet!,
                                  const Color(0xFFE11D48),
                                ),
                              if (_displayBuildingNo?.isNotEmpty == true)
                                _buildAddressBadge(
                                  Icons.home_work_rounded,
                                  'Jaý',
                                  _displayBuildingNo!,
                                  const Color(0xFF2563EB),
                                ),
                              if (_displayFloor?.isNotEmpty == true)
                                _buildAddressBadge(
                                  Icons.layers_rounded,
                                  'Gat',
                                  _displayFloor!,
                                  const Color(0xFF7C3AED),
                                ),
                              if (_displayDoorNo?.isNotEmpty == true)
                                _buildAddressBadge(
                                  Icons.meeting_room_rounded,
                                  'Gapy',
                                  _displayDoorNo!,
                                  const Color(0xFF0D9488),
                                ),
                            ],
                          ),
                        ] else if (_isLoadingAddress) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey.shade400),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                t('order_address_checking'),
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                              ),
                            ],
                          ),
                        ],

                        // Adres Açıklaması / Düşündiriş (Müşterinin girdiği adres tarifi)
                        if ((_displayAddressDescription?.isNotEmpty == true) ||
                            (order.addressDescription?.isNotEmpty == true)) ...[
                          Builder(
                            builder: (context) {
                              final desc = (_displayAddressDescription?.isNotEmpty == true)
                                  ? _displayAddressDescription!
                                  : order.addressDescription!;
                              if (desc.trim().isEmpty || desc.trim() == order.address.trim()) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: const Color(0xFFFDE68A)),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.edit_note_rounded, size: 18, color: Color(0xFFD97706)),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              t('order_address_note'),
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF92400E),
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              desc,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 12.5,
                                                color: Color(0xFF78350F),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],

                        if (order.latitude != null && order.longitude != null) ...[
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              height: 140,
                              width: double.infinity,
                              child: FlutterMap(
                                options: MapOptions(
                                  initialCenter: LatLng(order.latitude!, order.longitude!),
                                  initialZoom: 15.5,
                                  interactionOptions: const InteractionOptions(
                                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                                  ),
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
                                        point: LatLng(order.latitude!, order.longitude!),
                                        width: 44,
                                        height: 44,
                                        alignment: Alignment.topCenter,
                                        child: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEF4444),
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.red.withValues(alpha: 0.4),
                                                blurRadius: 8,
                                                offset: const Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: const Icon(Icons.person_pin_circle_rounded, color: Colors.white, size: 20),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3. Metadata Section (Açık ve Aşağıya Doğru Sıralı)
                  Builder(
                    builder: (context) {
                      final metaDeliveryMinutes = _getDeliveryDurationMinutes();
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          children: [
                            _buildDetailItem(
                              icon: Icons.access_time_rounded,
                              label: t('order_time_label'),
                              value: order.time.isNotEmpty ? order.time : '-',
                              iconColor: const Color(0xFF6366F1),
                            ),
                            Divider(height: 1, color: Colors.grey.shade200),
                            _buildDetailItem(
                              icon: Icons.schedule_rounded,
                              label: t('order_duration_label'),
                              value: '$metaDeliveryMinutes minut',
                              iconColor: const Color(0xFF0D9488),
                              onTap: () => _showDurationEditDialog(metaDeliveryMinutes),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0D9488).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.edit_rounded, size: 12, color: Color(0xFF0D9488)),
                                    const SizedBox(width: 3),
                                    Text(
                                      t('order_change'),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0D9488),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Divider(height: 1, color: Colors.grey.shade200),
                            _buildDetailItem(
                              icon: Icons.payments_rounded,
                              label: t('order_payment_type'),
                              value: order.payment,
                              iconColor: const Color(0xFF16A34A),
                            ),
                            Divider(height: 1, color: Colors.grey.shade200),
                            _buildDetailItem(
                              icon: Icons.storefront_rounded,
                              label: 'PLATFORM',
                              value: order.platform,
                              iconColor: const Color(0xFF2B0F6B),
                            ),
                            Divider(height: 1, color: Colors.grey.shade200),
                            _buildDetailItem(
                              icon: Icons.directions_bike_rounded,
                              label: 'KURYER',
                              value: order.courierName?.isNotEmpty == true
                                  ? order.courierName!
                                  : t('order_not_assigned'),
                              iconColor: const Color(0xFFE11D48),
                              trailing: (order.type != 'delivered' && order.type != 'cancelled')
                                  ? OutlinedButton.icon(
                                      icon: const Icon(Icons.swap_horiz_rounded, size: 14),
                                      label: const Text('Çalşyr / Çykar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(0xFF5D3EBC),
                                        side: const BorderSide(color: Color(0xFF5D3EBC), width: 1.2),
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      onPressed: () {
                                        OrdersTableWidget.showCourierReassignOrRemoveDialog(context, order);
                                      },
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  // 4. Itemized Order Content (Sipariş İçeriği - Apaçık Detaylar)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        t('order_content_title'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F0FB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE6DCF8)),
                        ),
                        child: Text(
                          t('order_items_variety', params: {'count': order.itemsList.length.toString()}),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 11.5,
                            color: Color(0xFF5D3EBC),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Genel Müşteri Sipariş Notu (Varsa en başta belirgin şekilde göster)
                  if (order.note != null && order.note!.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFCD34D), width: 1.3),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.sticky_note_2_rounded,
                              size: 18,
                              color: Color(0xFFD97706),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t('order_customer_note'),
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFB45309),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  order.note!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF78350F),
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: order.itemsList.length,
                      separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey.shade100),
                      itemBuilder: (ctx, i) {
                        final item = order.itemsList[i];
                        final hasImage = item.imageUrl != null && item.imageUrl!.trim().isNotEmpty;
                        final hasNote = item.note != null && item.note!.trim().isNotEmpty;
                        final hasDesc = item.description != null && item.description!.trim().isNotEmpty;
                        final hasOptions = item.options != null && item.options!.isNotEmpty;
                        final totalItemPrice = item.price * item.count;

                        return Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Ürün Görseli (Varsa göster)
                                  if (hasImage) ...[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.network(
                                        item.imageUrl!,
                                        width: 54,
                                        height: 54,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => Container(
                                          width: 54,
                                          height: 54,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF1EDFC),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: const Icon(
                                            Icons.fastfood_rounded,
                                            color: Color(0xFF2B0F6B),
                                            size: 24,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                  ],

                                  // Adet Rozeti (Görsel yoksa burada öne çıkar)
                                  if (!hasImage) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF1EDFC),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: const Color(0xFFD8CCF6)),
                                      ),
                                      child: Text(
                                        '${item.count}x',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13,
                                          color: Color(0xFF2B0F6B),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                  ],

                                  // İsim ve Fiyat Bilgileri
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            if (hasImage) ...[
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                                margin: const EdgeInsets.only(right: 6),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFF1EDFC),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  '${item.count}x',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 11.5,
                                                    color: Color(0xFF2B0F6B),
                                                  ),
                                                ),
                                              ),
                                            ],
                                            Expanded(
                                              child: Text(
                                                item.name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14.5,
                                                  color: Color(0xFF0F172A),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (item.price > 0) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            'Birim: ${item.price.toStringAsFixed(2)} TMT ${item.count > 1 ? "• Toplam ${item.count} Adet" : ""}',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                        if (hasDesc) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            item.description!,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade700,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),

                                  // Toplam Ürün Fiyatı
                                  if (totalItemPrice > 0) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      '${totalItemPrice.toStringAsFixed(2)} TMT',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14.5,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                  ],
                                ],
                              ),

                              // Seçenekler / Ekstra İstekler (Varsa)
                              if (hasOptions) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: item.options!.map((opt) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: Colors.grey.shade300),
                                      ),
                                      child: Text(
                                        opt.toString(),
                                        style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],

                              // Gelen Açıklama / Müşterinin Özel Notu (Açık Açık ve Dikkat Çekici)
                              if (hasNote) ...[
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.comment_rounded,
                                        size: 15,
                                        color: Color(0xFFD97706),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: RichText(
                                          text: TextSpan(
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: Color(0xFF92400E),
                                            ),
                                            children: [
                                              TextSpan(
                                                text: t('order_customer_note_prefix'),
                                                style: const TextStyle(fontWeight: FontWeight.w700),
                                              ),
                                              TextSpan(
                                                text: item.note!,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFF78350F),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 5. Total Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF8FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE6DCF8)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Genel Toplam',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF64748B)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              order.payment,
                              style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                        Text(
                          '${order.total} TMT',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                            color: Color(0xFF2B0F6B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Sticky Bottom Action Bar
          Container(
            padding: EdgeInsets.fromLTRB(20, 12, 20, isMobile ? 24 : 16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: _buildActionButtons(context),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final s = status.toLowerCase();
    String label = t('order_status_completed');
    Color bg = Colors.green.shade50;
    Color fg = Colors.green.shade700;

    if (s.contains('yeni') || s.contains('onay')) {
      label = s.contains('onay') ? 'Tassyklama garaşýar' : 'Täze';
      bg = Colors.deepPurple.shade50;
      fg = Colors.deepPurple.shade700;
    } else if (s.contains('hazır') || s.contains('preparing') || s.contains('hazırlanıyor')) {
      label = t('order_status_preparing');
      bg = Colors.blue.shade50;
      fg = Colors.blue.shade700;
    } else if (s.contains('yolda') || s.contains('way')) {
      label = 'Ýolda';
      bg = Colors.orange.shade50;
      fg = Colors.orange.shade800;
    } else if (s.contains('iptal') || s.contains('cancel') || s.contains('red')) {
      label = t('order_status_cancelled');
      bg = Colors.red.shade50;
      fg = Colors.red.shade700;
    } else if (s.contains('teslim') || s.contains('delivered') || s.contains('tamam')) {
      label = 'Gowşuryldy';
      bg = Colors.green.shade50;
      fg = Colors.green.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontWeight: FontWeight.bold, fontSize: 11),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    final order = widget.order;
    if (order.type == 'delivered') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.green.shade200),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.green, size: 18),
            const SizedBox(width: 8),
            Text(
              t('order_delivered_msg'),
              style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (order.type == 'cancelled') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cancel_rounded, color: Colors.red, size: 18),
            const SizedBox(width: 8),
            Text(
              t('order_cancelled_msg'),
              style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (order.isTaxiOrder) {
      if (order.type == 'new') {
        return Row(
          children: [
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_rounded, size: 18),
                label: const Text('Kabul et', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                onPressed: () {
                  Navigator.pop(context);
                  widget.onAction(order.firestoreId, 'accept');
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.close_rounded, size: 18, color: Colors.red),
                label: const Text('Ýatyr', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.red)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.red.shade300),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  widget.onReject(order);
                },
              ),
            ),
          ],
        );
      } else if (order.type == 'ready') {
        return Row(
          children: [
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.local_taxi_rounded, size: 18),
                label: const Text('Ýola çykdym', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5D3EBC),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                onPressed: () {
                  Navigator.pop(context);
                  widget.onAction(order.firestoreId, 'on_way');
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.close_rounded, size: 18, color: Colors.red),
                label: const Text('Ýatyr', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.red)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.red.shade300),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  widget.onReject(order);
                },
              ),
            ),
          ],
        );
      } else if (order.type == 'on-way') {
        final hasArrived = order.status.contains('Ýetip') || order.status.contains('arrived');
        return Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                icon: Icon(hasArrived ? Icons.flag_rounded : Icons.pin_drop_rounded, size: 18),
                label: Text(hasArrived ? 'Tamamlandy (Puly aldy)' : 'Bardym (Garaşýan)',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: hasArrived ? const Color(0xFF0D9488) : const Color(0xFFD97706),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                onPressed: () {
                  Navigator.pop(context);
                  if (hasArrived) {
                    widget.onAction(order.firestoreId, 'delivered');
                  } else {
                    widget.onAction(order.firestoreId, 'arrived');
                  }
                },
              ),
            ),
          ],
        );
      }
    }

    if (order.type == 'new') {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.check_circle_rounded, size: 18),
              label: Text(t('order_btn_approve'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2B0F6B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              onPressed: () {
                Navigator.pop(context);
                widget.onAction(order.firestoreId, 'accept');
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.close_rounded, size: 18, color: Colors.red),
              label: const Text('Ýatyr', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.red)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.red.shade300),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.pop(context);
                widget.onReject(order);
              },
            ),
          ),
        ],
      );
    }

    if (order.type == 'ready') {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.directions_bike_rounded, size: 18),
              label: Text(t('order_btn_send_courier'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              onPressed: () {
                Navigator.pop(context);
                widget.onSelectCourier(order);
              },
            ),
          ),
        ],
      );
    }

    if (order.type == 'on-way') {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: Text(t('order_btn_mark_delivered'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              onPressed: () {
                Navigator.pop(context);
                widget.onAction(order.firestoreId, 'delivered');
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 1,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.swap_horiz_rounded, size: 18, color: Color(0xFF5D3EBC)),
              label: const Text('Kurye Çalşyr', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF5D3EBC))),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF5D3EBC), width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                OrdersTableWidget.showCourierReassignOrRemoveDialog(context, order);
              },
            ),
          ),
        ],
      );
    }

    return ElevatedButton(
      onPressed: () => Navigator.pop(context),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF2B0F6B),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: const Text('Ýap', style: TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}

class _OrderCancelReasonDialog extends StatefulWidget {
  final OrderModel order;
  final Function(String reason) onConfirm;

  const _OrderCancelReasonDialog({
    required this.order,
    required this.onConfirm,
  });

  @override
  State<_OrderCancelReasonDialog> createState() => _OrderCancelReasonDialogState();
}

class _OrderCancelReasonDialogState extends State<_OrderCancelReasonDialog> {
  int _selectedIndex = 0;
  final TextEditingController _customReasonCtrl = TextEditingController();

  final List<Map<String, String>> _reasons = [
    {
      'tm': 'Önümler / goşundylar tükendi (Stokda ýok)',
      'ru': 'Товары / ингредиенты закончились (Нет на складе)',
      'tr': 'Ürünler veya malzemeler tükendi (Stokta yok)',
    },
    {
      'tm': 'Restoran häzir aşa meşgul (Sargyt kabul edip bilemzok)',
      'ru': 'Ресторан сейчас сильно загружен (Не можем принять)',
      'tr': 'Restoran şu an aşırı yoğun (Sipariş kabul edemiyoruz)',
    },
    {
      'tm': 'Dükanyň iş wagty gutardy (Ýapylýarys)',
      'ru': 'Рабочее время заведения закончилось (Закрываемся)',
      'tr': 'İşletmenin mesai saati bitti (Kapanıyoruz)',
    },
    {
      'tm': 'Müşderi bilen habarlaşyp bolmady (Jogap bermeýär)',
      'ru': 'Не удалось связаться с клиентом (Не отвечает)',
      'tr': 'Müşteriyle iletişim kurulamadı (Cevap vermiyor)',
    },
    {
      'tm': 'Müşderiniň salgysy eltip bermek zolagyndan daşarda',
      'ru': 'Адрес доставки клиента вне зоны обслуживания',
      'tr': 'Müşteri adresi teslimat bölgesi dışında',
    },
    {
      'tm': 'Beýleki sebäp (Öz sebäbiňizi ýazyň)',
      'ru': 'Другая причина (Укажите свою причину)',
      'tr': 'Diğer sebep (Kendi nedeninizi yazın)',
    },
  ];

  @override
  void dispose() {
    _customReasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final lang = appProvider.language;
    final isRu = lang == 'ru';
    final isTr = lang == 'tr';

    String getReasonText(int index) {
      final map = _reasons[index];
      if (isRu) return map['ru'] ?? map['tm']!;
      if (isTr) return map['tr'] ?? map['tm']!;
      return map['tm']!;
    }

    final isOtherSelected = _selectedIndex == _reasons.length - 1;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 8,
      child: Container(
        width: 480,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.cancel_outlined, color: Color(0xFFDC2626), size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isRu ? 'Отмена заказа' : (isTr ? 'Siparişi İptal Et' : 'Sargydy Ýatyrmak'),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Color(0xFF1E293B)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '#${widget.order.id.length >= 5 ? widget.order.id.substring(0, 5).toUpperCase() : widget.order.id.toUpperCase()} • ${widget.order.customer}',
                          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF94A3B8), size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Info note
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded, color: Color(0xFFDC2626), size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isRu
                            ? 'Выбранная причина будет показана клиенту на экране заказа в реальном времени.'
                            : (isTr
                                ? 'Seçilen iptal gerekçesi müşteriye sipariş takip ekranında anında gösterilecektir.'
                                : 'Saýlanan ýatyrmak sebäbi müşderä sargyt yzarlaýyş ekranynda derrew görkeziler.'),
                        style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Text(
                isRu
                    ? 'Выберите причину отмены:'
                    : (isTr ? 'İptal sebebini seçin:' : 'Ýatyrmagyň sebäbini saýlaň:'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)),
              ),
              const SizedBox(height: 10),

              // Options
              ...List.generate(_reasons.length, (idx) {
                final isSelected = _selectedIndex == idx;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: InkWell(
                    onTap: () => setState(() => _selectedIndex = idx),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFFEF2F2) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? const Color(0xFFDC2626) : const Color(0xFFE2E8F0),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                            color: isSelected ? const Color(0xFFDC2626) : const Color(0xFF94A3B8),
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              getReasonText(idx),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                color: isSelected ? const Color(0xFF991B1B) : const Color(0xFF334155),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),

              // Custom reason textfield if "other" is selected
              if (isOtherSelected) ...[
                const SizedBox(height: 4),
                TextField(
                  controller: _customReasonCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: isRu
                        ? 'Укажите подробную причину отмены...'
                        : (isTr ? 'Ayrıntılı iptal sebebini yazın...' : 'Ýatyrmagyň jikme-jik sebäbini ýazyň...'),
                    hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFDC2626)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),

              // Action buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      isRu ? 'Назад' : (isTr ? 'Vazgeç' : 'Bes et'),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.cancel, size: 16),
                    label: Text(
                      isRu ? 'Отменить заказ' : (isTr ? 'İptal Et ve Bildir' : 'Ýatyr we Müşderä Ugrat'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    onPressed: () {
                      String finalReason = getReasonText(_selectedIndex);
                      if (isOtherSelected) {
                        final customText = _customReasonCtrl.text.trim();
                        if (customText.isNotEmpty) {
                          finalReason = customText;
                        }
                      }
                      Navigator.pop(context);
                      widget.onConfirm(finalReason);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

