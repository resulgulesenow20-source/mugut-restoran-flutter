import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/data_provider.dart';
import '../providers/app_provider.dart';
import '../translations/translations.dart';
import '../widgets/orders_table.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  DateTime? _selectedDate = DateTime.now();

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    return '$day.$month.$year';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _getDateLabel(DateTime date, String lang) {
    final now = DateTime.now();
    if (_isSameDay(date, now)) {
      return lang == 'ru' ? 'Сегодня (${_formatDate(date)})' : 'Şu gün (${_formatDate(date)})';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (_isSameDay(date, yesterday)) {
      return lang == 'ru' ? 'Вчера (${_formatDate(date)})' : 'Düýn (${_formatDate(date)})';
    }
    return _formatDate(date);
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(2023, 1, 1),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Senenamadan sene saýlaň',
      cancelText: 'Bes et',
      confirmText: 'Saýla',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF531ABF),
              onPrimary: Colors.white,
              onSurface: Color(0xFF1E293B),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dataProvider = Provider.of<DataProvider>(context);
    final appProvider = Provider.of<AppProvider>(context);
    final isRu = appProvider.language == 'ru';
    String t(String k) => AppTranslations.translate(k, appProvider.language);
    final orders = dataProvider.orders;

    // Filter to show only finished (delivered or cancelled) orders
    final allFinishedOrders = orders
        .where((o) => o.type == 'delivered' || o.type == 'cancelled')
        .toList();

    // Filter by selected date (00:00:00 to 23:59:59)
    List<OrderModel> filteredOrders;
    if (_selectedDate == null) {
      filteredOrders = allFinishedOrders;
    } else {
      final startOfDay = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day, 0, 0, 0);
      final endOfDay = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day, 23, 59, 59, 999);
      filteredOrders = allFinishedOrders.where((o) {
        final dt = o.timestamp?.toDate();
        if (dt == null) return false;
        return dt.isAfter(startOfDay) && dt.isBefore(endOfDay);
      }).toList();
    }

    // Calculate revenue for filtered orders
    double filteredRevenue = 0.0;
    for (var o in filteredOrders) {
      if (o.type == 'delivered' ||
          o.status.toLowerCase().contains('teslim') ||
          o.status.toLowerCase().contains('tamam')) {
        filteredRevenue += double.tryParse(o.total) ?? 0.0;
      }
    }

    final now = DateTime.now();
    final isToday = _selectedDate != null && _isSameDay(_selectedDate!, now);
    final isYesterday = _selectedDate != null && _isSameDay(_selectedDate!, now.subtract(const Duration(days: 1)));
    final isAll = _selectedDate == null;

    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isDesktop = screenWidth > 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isDesktop ? 32.0 : 16.0,
          vertical: 20.0,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header: Purple Square Icon + Sargyt Taryhy
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3E8FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.access_time_rounded,
                          color: Color(0xFF531ABF),
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('history_title'),
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                              color: const Color(0xFF0F172A),
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            t('history_desc'),
                            style: GoogleFonts.nunito(
                              color: const Color(0xFF64748B),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Card 1: Filters & Statistics Card
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Row 1: Quick Filter Chips
                      Row(
                        children: [
                          _buildFilterChip(
                            label: isRu ? 'Все' : 'Ählisi',
                            isSelected: isAll,
                            onTap: () => setState(() => _selectedDate = null),
                          ),
                          const SizedBox(width: 8),
                          _buildFilterChip(
                            label: isRu ? 'Сегодня' : 'Şu gün',
                            isSelected: isToday,
                            onTap: () => setState(() => _selectedDate = DateTime.now()),
                          ),
                          const SizedBox(width: 8),
                          _buildFilterChip(
                            label: isRu ? 'Вчера' : 'Düýn',
                            isSelected: isYesterday,
                            onTap: () => setState(() => _selectedDate = DateTime.now().subtract(const Duration(days: 1))),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Row 2: Date Selector Button
                      InkWell(
                        onTap: () => _pickDate(context),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBF9FE),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFDDD6FE), width: 1.2),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_month_rounded,
                                size: 18,
                                color: Color(0xFF531ABF),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _selectedDate == null
                                      ? (isRu ? 'Выбрать дату' : 'Sene saýlaň')
                                      : _getDateLabel(_selectedDate!, appProvider.language),
                                  style: GoogleFonts.nunito(
                                    color: const Color(0xFF531ABF),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.arrow_drop_down_rounded,
                                size: 22,
                                color: Color(0xFF531ABF),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Row 3: Stats Summary Boxes
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.receipt_long_rounded,
                                    color: Color(0xFF531ABF),
                                    size: 24,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          isRu ? 'Количество' : 'Sargyt sany',
                                          style: GoogleFonts.nunito(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF64748B),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${filteredOrders.length}',
                                          style: GoogleFonts.nunito(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                            color: const Color(0xFF0F172A),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFBBF7D0)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.monetization_on_rounded,
                                    color: Color(0xFF16A34A),
                                    size: 24,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          isRu ? 'Общий доход' : 'Jemi gazanç',
                                          style: GoogleFonts.nunito(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF15803D),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${filteredRevenue.toStringAsFixed(2)} TMT',
                                          style: GoogleFonts.nunito(
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w900,
                                            color: const Color(0xFF16A34A),
                                          ),
                                          overflow: TextOverflow.ellipsis,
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
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Card 2: Orders List Card
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _selectedDate == null
                                ? (isRu ? 'Список прошлых заказов' : 'Öňki Sargytlaryň Sanawy')
                                : (isRu ? 'Список заказов' : 'Öňki Sargytlaryň Sanawy'),
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w900,
                              fontSize: 15.5,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              t('history_orders_count').replaceAll('{count}', filteredOrders.length.toString()),
                              style: GoogleFonts.nunito(
                                color: const Color(0xFF64748B),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      if (filteredOrders.isEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40.0),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF1F5F9),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.event_busy_rounded,
                                  size: 40,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _selectedDate == null
                                    ? (isRu ? 'В истории пока нет заказов' : 'Taryhda hiç hili sargyt ýok')
                                    : (isRu
                                        ? 'На выбранную дату (${_formatDate(_selectedDate!)}) заказов не найдено'
                                        : 'Saýlanan senede (${_formatDate(_selectedDate!)}) hiç hili sargyt tapylmady'),
                                style: GoogleFonts.nunito(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF475569),
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isRu
                                    ? 'Попробуйте выбрать другую дату или посмотреть все заказы'
                                    : 'Başga bir sene saýlap görüň ýa-da ähli sargytlara serediň',
                                style: GoogleFonts.nunito(
                                  fontSize: 13,
                                  color: const Color(0xFF94A3B8),
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: () => setState(() => _selectedDate = null),
                                icon: const Icon(Icons.all_inclusive_rounded, size: 18),
                                label: Text(isRu ? 'Показать все заказы' : 'Ähli sargytlary görkez'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF531ABF),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredOrders.length,
                          itemBuilder: (context, index) {
                            final order = filteredOrders[index];
                            return _buildOrderCard(context, order, index, isRu);
                          },
                        ),
                      ],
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

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF531ABF) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: GoogleFonts.nunito(
            color: isSelected ? Colors.white : const Color(0xFF475569),
            fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, OrderModel order, int index, bool isRu) {
    final bool isCancelled = order.type == 'cancelled' ||
        order.status.toLowerCase().contains('iptal') ||
        order.status.toLowerCase().contains('ýatyr');

    final dt = order.timestamp?.toDate();
    final timeStr = dt != null ? _formatTime(dt) : (order.time.isNotEmpty ? order.time : '--:--');

    final customerAndSummary = order.customer.isNotEmpty
        ? (order.summary.isNotEmpty ? '${order.customer} • ${order.summary}' : order.customer)
        : (order.summary.isNotEmpty ? order.summary : (isRu ? 'Заказ' : 'Sargyt'));

    final isCardPayment = order.payment.toLowerCase().contains('kart') ||
        order.payment.toLowerCase().contains('online') ||
        order.payment.toLowerCase().contains('card');

    final orderNumber = order.dailyOrderNumber > 0 ? order.dailyOrderNumber : (index + 1);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          final dataProvider = Provider.of<DataProvider>(context, listen: false);
          OrdersTableWidget.showOrderDetails(
            context,
            order,
            onAction: (orderId, action, {courierName, reason}) async {
              try {
                await dataProvider.handleOrderAction(orderId, action, courierName: courierName, reason: reason);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(isRu ? 'Ошибка: $e' : 'Ýalňyşlyk: $e')),
                  );
                }
              }
            },
          );
        },
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Accent Color Stripe (Green for delivered, Red for cancelled)
              Container(
                width: 4.5,
                color: isCancelled ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
              ),

              // Card Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row 1: #orderNumber badge, #id, status badge, price
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF531ABF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '#$orderNumber',
                              style: GoogleFonts.nunito(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            '#${order.id}',
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isCancelled ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isCancelled ? Icons.close_rounded : Icons.check_rounded,
                                  size: 13,
                                  color: isCancelled ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  isCancelled
                                      ? (isRu ? 'Отменен' : 'Ýatyryldy')
                                      : (isRu ? 'Выполнен' : 'Tamamlandy'),
                                  style: GoogleFonts.nunito(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: isCancelled ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${order.total} TMT',
                            style: GoogleFonts.nunito(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Row 2: Customer Name • Summary
                      Text(
                        customerAndSummary,
                        style: GoogleFonts.nunito(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1E293B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),

                      // Row 3: Detail Chips (Time, Payment, Address, Courier)
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          // Time Chip
                          _buildMiniChip(
                            icon: Icons.access_time_rounded,
                            text: timeStr,
                            bgColor: const Color(0xFFF1F5F9),
                            textColor: const Color(0xFF475569),
                            iconColor: const Color(0xFF64748B),
                          ),

                          // Payment Chip
                          _buildMiniChip(
                            icon: isCardPayment ? Icons.credit_card_rounded : Icons.payments_rounded,
                            text: isCardPayment ? (isRu ? 'Карта' : 'Kart') : (isRu ? 'Наличные' : 'Nagt'),
                            bgColor: isCardPayment ? const Color(0xFFEFF6FF) : const Color(0xFFECFDF5),
                            textColor: isCardPayment ? const Color(0xFF1E40AF) : const Color(0xFF065F46),
                            iconColor: isCardPayment ? const Color(0xFF2563EB) : const Color(0xFF059669),
                          ),

                          // Address Chip
                          if (order.address.isNotEmpty)
                            _buildMiniChip(
                              icon: Icons.location_on_outlined,
                              text: order.address,
                              bgColor: const Color(0xFFF3E8FF),
                              textColor: const Color(0xFF6B21A8),
                              iconColor: const Color(0xFF7E22CE),
                            ),

                          // Courier Chip
                          if (order.courierName != null && order.courierName!.isNotEmpty)
                            _buildMiniChip(
                              icon: Icons.delivery_dining_rounded,
                              text: order.courierName!,
                              bgColor: const Color(0xFFFDF2F8),
                              textColor: const Color(0xFF9D174D),
                              iconColor: const Color(0xFFBE185D),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniChip({
    required IconData icon,
    required String text,
    required Color bgColor,
    required Color textColor,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: iconColor),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180),
            child: Text(
              text,
              style: GoogleFonts.nunito(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
