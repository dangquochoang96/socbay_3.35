import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_format_money_vietnam/flutter_format_money_vietnam.dart';
import 'package:intl/intl.dart';
import 'package:socbay/blocs/machine/machine_detail/machine_detail_bloc.dart';
import 'package:socbay/blocs/machine/machine_detail/machine_detail_event.dart';
import 'package:socbay/blocs/machine/machine_detail/machine_detail_state.dart';
import 'package:socbay/config/app_config.dart';
import 'package:socbay/data/model/order_model.dart';
import 'package:socbay/data/model/order_rent_model.dart';
import 'package:socbay/routes.dart';
import 'package:socbay/utils/color_util.dart';
import 'package:socbay/utils/image_util.dart';
import 'package:socbay/widgets/loading_indicator.dart';
import 'package:socbay/widgets/my_app_bar.dart';

class MachineDetailScreen extends StatefulWidget {
  const MachineDetailScreen({super.key});

  @override
  State<MachineDetailScreen> createState() => _MachineDetailScreenState();
}

class _MachineDetailScreenState extends State<MachineDetailScreen> {
  late MachineDetailScreenBloc _bloc;

  bool isLike = false;
  bool _isFilterCoresExpanded = false;

  @override
  void initState() {
    super.initState();
    _bloc = BlocProvider.of(context);
    _bloc.add(MachineDetailScreenStartedEvent());
    setState(() {
      //isLike = _bloc.product.isLike == 1;
    });
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MachineDetailScreenBloc, MachineDetailScreenState>(
      builder: _builder,
      listener: _listener,
    );
  }

  void _listener(BuildContext context, MachineDetailScreenState state) {}

  bool get _isRentMachine {
    if (_bloc.orderRentModel.isNotEmpty || _bloc.order.orderRent != null) {
      return true;
    }
    final label = _bloc.order.orderTypeLabel?.trim().toLowerCase() ?? '';
    return label.contains('thuê');
  }

  Widget _builder(BuildContext context, MachineDetailScreenState state) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: MyAppBar(
        title: "Chi tiết sản phẩm",
        isBackNavigation: true,
        centerTitle: true,
      ),
      body: LoadingIndicator(
        isLoading: _bloc.isLoading,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildProductHeader(),
            const SizedBox(height: 20),
            _buildFilterCoresCard(),
            if (!_isRentMachine) _buildMachineInfoCard(),
            if (state is MachineDetailScreenLoadedState &&
                state.orderRentModel.isNotEmpty)
              _buildOrderRentListCard(state.orderRentModel),
            if (state is MachineDetailScreenLoadedState &&
                _bloc.ordersModel.isNotEmpty)
              _buildHistoryFilterCoreCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildProductHeader() {
    String imageUrl =
        (_bloc.order.product!.images == null ||
            _bloc.order.product!.images!.isEmpty ||
            _bloc.order.product!.images![0].link == null)
        ? ""
        : "$protocol${AppConfig.instance.values.apiUrl}${_bloc.order.product!.images![0].link!}";

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          if (imageUrl.isNotEmpty)
            GestureDetector(
              onTap: () => _showFullImageDialog(
                imageUrl,
                _bloc.order.product?.name ?? '',
              ),
              child: Stack(
                children: [
                  Container(
                    width: 140,
                    height: 140,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: ImageUtil.loadNetWorkImage(
                        url: imageUrl,
                        width: 128,
                        height: 128,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.zoom_in_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.image_not_supported,
                size: 50,
                color: Colors.grey,
              ),
            ),
          const SizedBox(height: 16),
          Text(
            "${_bloc.order.product!.name}",
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: ColorUtil.bangladeshGreen,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (_bloc.order.orderTypeLabel != null &&
              _bloc.order.orderTypeLabel!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color:
                    _bloc.order.orderTypeLabel!.toLowerCase().contains('thuê')
                    ? const Color(0xFFEFF6FF)
                    : const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Đơn ${_bloc.order.orderTypeLabel!.trim()}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color:
                      _bloc.order.orderTypeLabel!.toLowerCase().contains('thuê')
                      ? const Color(0xFF1D4ED8)
                      : ColorUtil.bangladeshGreen,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterCoresCard() {
    final filterCores = _bloc.order.productFilterCoresModel;
    if (filterCores == null || filterCores.isEmpty) {
      return const SizedBox.shrink();
    }

    final DateTime today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    DateTime? earliestUpcomingDate;
    for (final core in filterCores) {
      final parsedEnd = _parseCoreDate(core.endTime);
      if (parsedEnd != null &&
          !parsedEnd.isBefore(today) &&
          (earliestUpcomingDate == null ||
              parsedEnd.isBefore(earliestUpcomingDate))) {
        earliestUpcomingDate = parsedEnd;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _isFilterCoresExpanded = !_isFilterCoresExpanded;
              });
            },
            borderRadius: _isFilterCoresExpanded
                ? const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  )
                : BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: ColorUtil.bangladeshGreen,
                borderRadius: _isFilterCoresExpanded
                    ? const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      )
                    : BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Danh sách lõi lọc sản phẩm",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          "${filterCores.length} lõi",
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        _isFilterCoresExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 22,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_isFilterCoresExpanded)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: filterCores.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                indent: 14,
                endIndent: 14,
                color: Colors.grey.shade200,
              ),
              itemBuilder: (context, index) {
                return _buildProductFilterCoreItem(
                  filterCores[index],
                  index + 1,
                  today: today,
                  earliestUpcomingDate: earliestUpcomingDate,
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildProductFilterCoreItem(
    ProductFilterCoresModel core,
    int coreNumber, {
    required DateTime today,
    DateTime? earliestUpcomingDate,
  }) {
    final String coreImgUrl = (core.image == null || core.image!.isEmpty)
        ? ""
        : core.image!.startsWith("http")
        ? core.image!
        : "$protocol${AppConfig.instance.values.apiUrl}${core.image!}";
    final String coreName = (core.name ?? '').trim().isNotEmpty
        ? core.name!.trim()
        : "Lõi lọc $coreNumber";
    final String rawReplacementTime = (core.replacementTime ?? '').trim();
    final String cycleText = rawReplacementTime.isNotEmpty
        ? (int.tryParse(rawReplacementTime) != null
              ? "$rawReplacementTime tháng"
              : rawReplacementTime)
        : "Chưa cài đặt";
    final String startDateFormatted = _formatDate(core.startTime);
    final String lastDateText = startDateFormatted.isNotEmpty
        ? startDateFormatted
        : "Chưa có";
    final String endDateFormatted = _formatDate(core.endTime);
    final String nextDateText = endDateFormatted.isNotEmpty
        ? endDateFormatted
        : "Chưa có";
    final DateTime? parsedEndDate = _parseCoreDate(core.endTime);
    final bool isOverdue =
        parsedEndDate != null && parsedEndDate.isBefore(today);
    final bool isNearestNextDate =
        !isOverdue &&
        earliestUpcomingDate != null &&
        parsedEndDate != null &&
        parsedEndDate.year == earliestUpcomingDate.year &&
        parsedEndDate.month == earliestUpcomingDate.month &&
        parsedEndDate.day == earliestUpcomingDate.day;

    final Color nextBgColor = isOverdue
        ? const Color(0xFFFEF2F2)
        : isNearestNextDate
        ? const Color(0xFFFFF7ED)
        : ColorUtil.bangladeshGreen.withValues(alpha: 0.08);
    final Color nextBorderColor = isOverdue
        ? const Color(0xFFFECACA)
        : isNearestNextDate
        ? const Color(0xFFFB923C)
        : ColorUtil.bangladeshGreen.withValues(alpha: 0.2);
    final Color nextTextColor = isOverdue
        ? const Color(0xFFDC2626)
        : isNearestNextDate
        ? const Color(0xFFEA580C)
        : ColorUtil.raisinBlack;
    final Color nextIconColor = isOverdue
        ? const Color(0xFFDC2626)
        : isNearestNextDate
        ? const Color(0xFFEA580C)
        : ColorUtil.bangladeshGreen;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 48),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: ColorUtil.bangladeshGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "Lõi $coreNumber",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: ColorUtil.bangladeshGreen,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  coreName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: ColorUtil.raisinBlack,
                  ),
                ),
              ),
              if (coreImgUrl.isNotEmpty) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _showFullImageDialog(coreImgUrl, coreName),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: ImageUtil.loadNetWorkImage(
                      url: coreImgUrl,
                      width: 34,
                      height: 34,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                Icons.history_rounded,
                size: 13,
                color: Colors.grey.shade600,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  "Thay gần nhất: $lastDateText",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.autorenew_rounded,
                        size: 13,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "Chu kỳ: $cycleText",
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: nextBgColor,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: nextBorderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.event_available_outlined,
                        size: 13,
                        color: nextIconColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "Thay tiếp: $nextDateText",
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: (isOverdue || isNearestNextDate)
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: nextTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showFullImageDialog(String imageUrl, String title) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: Stack(
            alignment: Alignment.center,
            children: [
              InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white,
                      size: 48,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: InkWell(
                  onTap: () => Navigator.pop(dialogContext),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  DateTime? _parseCoreDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty || dateStr.contains("-0001")) {
      return null;
    }
    try {
      final parsed =
          DateTime.tryParse(dateStr) ??
          DateFormat("dd/MM/yyyy").tryParse(dateStr.trim());
      if (parsed != null) {
        return DateTime(parsed.year, parsed.month, parsed.day);
      }
    } catch (_) {}
    return null;
  }

  String _formatDate(String? dateStr) {
    final parsed = _parseCoreDate(dateStr);
    if (parsed != null) {
      return DateFormat("dd/MM/yyyy").format(parsed);
    }
    if (dateStr == null || dateStr.isEmpty || dateStr.contains("-0001")) {
      return "";
    }
    return dateStr;
  }

  Widget _buildInfoRow(
    String label,
    String value, {
    Color? valueColor,
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
                color: valueColor ?? ColorUtil.raisinBlack,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required Widget child,
    IconData? icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: ColorUtil.bangladeshGreen.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, color: ColorUtil.bangladeshGreen, size: 20),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: ColorUtil.bangladeshGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }

  Widget _buildMachineInfoCard() {
    final orderTypeLabel = _bloc.order.orderTypeLabel?.trim() ?? '';
    return _buildCard(
      title: "Thông tin chung",
      icon: Icons.info_outline,
      child: Column(
        children: [
          if (orderTypeLabel.isNotEmpty)
            _buildInfoRow(
              "Loại đơn",
              orderTypeLabel,
              valueColor: orderTypeLabel.toLowerCase().contains('thuê')
                  ? const Color(0xFF1D4ED8)
                  : ColorUtil.bangladeshGreen,
              isBold: true,
            ),
          _buildInfoRow(
            "Ngày lắp máy",
            _bloc.order.createdAt != null
                ? () {
                    try {
                      final dt = DateTime.parse(
                        _bloc.order.createdAt!,
                      ).toLocal();
                      return DateFormat('dd/MM/yyyy HH:mm:ss').format(dt);
                    } catch (_) {
                      return _bloc.order.createdAt!;
                    }
                  }()
                : "",
          ),
          _buildInfoRow("Vị trí lắp đặt", _bloc.order.address ?? ""),
        ],
      ),
    );
  }

  Widget _buildOrderRentListCard(List<OrderRent> orderRentList) {
    return _buildCard(
      title: "Thông tin máy thuê",
      icon: Icons.handshake_outlined,
      child: ListView.separated(
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: orderRentList.length,
        itemBuilder: (context, index) {
          return _buildOrderRentItem(orderRentList[index]);
        },
        separatorBuilder: (_, _) => const Padding(
          padding: EdgeInsets.symmetric(vertical: 8.0),
          child: Divider(color: Color(0xFFEEEEEE)),
        ),
      ),
    );
  }

  DateTime _addMonths(DateTime date, int monthsToAdd) {
    final totalMonths = (date.year * 12 + (date.month - 1)) + monthsToAdd;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final lastDayOfTargetMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final targetDay = date.day > lastDayOfTargetMonth
        ? lastDayOfTargetMonth
        : date.day;
    return DateTime(targetYear, targetMonth, targetDay);
  }

  DateTime? _calculateNextMaintenanceDate(
    String? rentalStartDateRaw,
    int? cycleMonths,
  ) {
    final startDate = _parseCoreDate(rentalStartDateRaw);
    if (startDate == null || cycleMonths == null || cycleMonths <= 0) {
      return null;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    int cycleCount = 1;
    DateTime nextDate = _addMonths(startDate, cycleMonths * cycleCount);
    while (nextDate.isBefore(today)) {
      cycleCount++;
      nextDate = _addMonths(startDate, cycleMonths * cycleCount);
    }
    return nextDate;
  }

  String _formatRentDate(String? raw) {
    if (raw == null || raw.trim().isEmpty || raw.contains('-0001')) {
      return 'Chưa cập nhật';
    }
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw.trim();
    return DateFormat('dd/MM/yyyy').format(parsed);
  }

  String _formatRentMoney(String? raw) {
    final val = double.tryParse(raw?.trim() ?? '') ?? 0;
    return val.round().toVND();
  }

  (String, Color, Color) _rentStatusStyle(String? status) {
    switch (status?.trim()) {
      case '1':
        return ('Đang thuê', const Color(0xFF15803D), const Color(0xFFDCFCE7));
      case '0':
        return (
          'Đã kết thúc',
          const Color(0xFF475569),
          const Color(0xFFE2E8F0),
        );
      default:
        return (
          'Hợp đồng thuê',
          const Color(0xFF1D4ED8),
          const Color(0xFFDBEAFE),
        );
    }
  }

  Widget _buildOrderRentItem(OrderRent orderRent) {
    final statusStyle = _rentStatusStyle(orderRent.rentStatus);
    final double debtVal = double.tryParse(orderRent.dept?.trim() ?? '') ?? 0;
    final int? maintainMonths = int.tryParse(
      orderRent.maintenanceCycleMonths?.trim() ?? '',
    );
    final int? billingMonths = int.tryParse(
      orderRent.billingCycleMonths?.trim() ?? '',
    );
    final String rentalPeriodText =
        (orderRent.rentalPeriod ?? '').trim().isNotEmpty
        ? '${orderRent.rentalPeriod!.trim()} tháng'
        : 'Chưa cập nhật';
    final String nextBillingText = _formatRentDate(orderRent.nextBillingDate);
    final String paymentDateText = _formatRentDate(orderRent.paymentDate);
    final DateTime? nextMaintenanceDate = _calculateNextMaintenanceDate(
      orderRent.rentalDate,
      maintainMonths,
    );
    final String nextMaintenanceText = nextMaintenanceDate != null
        ? DateFormat('dd/MM/yyyy').format(nextMaintenanceDate)
        : 'Chưa cập nhật';
    final String installAddress = (_bloc.order.address ?? '').trim();
    final bool hasPaymentDate =
        (orderRent.paymentDate ?? '').trim().isNotEmpty &&
        paymentDateText != 'Chưa cập nhật';
    final bool hasNextBillingDate =
        (orderRent.nextBillingDate ?? '').trim().isNotEmpty &&
        nextBillingText != 'Chưa cập nhật';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header: Mã đơn & Trạng thái
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: ColorUtil.bangladeshGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                "Đơn thuê #${orderRent.orderId ?? orderRent.id ?? ''}",
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: ColorUtil.bangladeshGreen,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusStyle.$3,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                statusStyle.$1,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: statusStyle.$2,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Thời hạn thuê (Bắt đầu -> Kết thúc)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Ngày bắt đầu",
                      style: TextStyle(
                        fontSize: 11.5,
                        color: ColorUtil.spanishGray,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatRentDate(orderRent.rentalDate),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: ColorUtil.raisinBlack,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Text(
                  rentalPeriodText,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      "Ngày kết thúc",
                      style: TextStyle(
                        fontSize: 11.5,
                        color: ColorUtil.spanishGray,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatRentDate(orderRent.rentalEndDate),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: ColorUtil.raisinBlack,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Chu kỳ bảo dưỡng & Chu kỳ thanh toán
        Row(
          children: [
            Expanded(
              child: _buildRentCycleBox(
                icon: Icons.build_circle_outlined,
                iconColor: const Color(0xFF0F766E),
                bgColor: const Color(0xFFF0FDFA),
                borderColor: const Color(0xFF99F6E4),
                label: "Chu kỳ bảo dưỡng",
                value: maintainMonths != null && maintainMonths > 0
                    ? "$maintainMonths tháng / lần"
                    : "Chưa cập nhật",
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildRentCycleBox(
                icon: Icons.event_repeat_rounded,
                iconColor: const Color(0xFF2563EB),
                bgColor: const Color(0xFFEFF6FF),
                borderColor: const Color(0xFFBFDBFE),
                label: "Chu kỳ thanh toán",
                value: billingMonths != null && billingMonths > 0
                    ? "$billingMonths tháng / lần"
                    : "Chưa cập nhật",
              ),
            ),
          ],
        ),

        // Ngày bảo dưỡng tiếp theo (tính theo chu kỳ từ ngày bắt đầu thuê)
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDFA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF99F6E4)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.event_available_rounded,
                size: 16,
                color: Color(0xFF0F766E),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  "Ngày bảo dưỡng tiếp theo",
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF115E59),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                nextMaintenanceText,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F766E),
                ),
              ),
            ],
          ),
        ),

        // Lịch thanh toán kỳ hiện tại & tiếp theo
        if (hasNextBillingDate || hasPaymentDate) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Column(
              children: [
                if (hasNextBillingDate)
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_month_rounded,
                        size: 16,
                        color: Color(0xFFD97706),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          "Ngày thanh toán tiếp theo",
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF92400E),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        nextBillingText,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                if (hasNextBillingDate &&
                    hasPaymentDate &&
                    paymentDateText != nextBillingText) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Divider(color: Color(0xFFFDE68A), height: 1),
                  ),
                ],
                if (hasPaymentDate && paymentDateText != nextBillingText)
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: Color(0xFF92400E),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          "Ngày đến hạn kỳ hiện tại",
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                      Text(
                        paymentDateText,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF78350F),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),

        // Thông tin chi phí thuê
        _buildInfoRow(
          "Vị trí lắp đặt",
          installAddress.isNotEmpty ? installAddress : "Chưa cập nhật",
        ),
        _buildInfoRow(
          "Tiền thuê / tháng",
          _formatRentMoney(orderRent.monthlyRent),
          isBold: true,
        ),
        _buildInfoRow("Tiền cọc", _formatRentMoney(orderRent.deposits)),
        if (orderRent.hasVat == '1' && (orderRent.vat ?? '').isNotEmpty)
          _buildInfoRow("Thuế VAT", "${orderRent.vat}%"),
        const SizedBox(height: 8),

        // Tổng kết Đã thanh toán & Công nợ
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Đã thanh toán",
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF15803D),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatRentMoney(orderRent.amountPaid),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF166534),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: debtVal > 0
                      ? const Color(0xFFFEF2F2)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: debtVal > 0
                        ? const Color(0xFFFECACA)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Công nợ",
                      style: TextStyle(
                        fontSize: 11.5,
                        color: debtVal > 0
                            ? const Color(0xFFB91C1C)
                            : ColorUtil.spanishGray,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatRentMoney(orderRent.dept),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: debtVal > 0
                            ? ColorUtil.red
                            : ColorUtil.raisinBlack,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRentCycleBox({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required Color borderColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: iconColor),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: iconColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: ColorUtil.raisinBlack,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryFilterCoreCard() {
    return _buildCard(
      title: "Lịch sử thay lõi",
      icon: Icons.history,
      child: ListView.separated(
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: _bloc.ordersModel.length,
        itemBuilder: _itemBuilder,
        separatorBuilder: (_, _) => const Padding(
          padding: EdgeInsets.symmetric(vertical: 12.0),
          child: Divider(color: Color(0xFFEEEEEE)),
        ),
      ),
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    // Decimal heso = Decimal.parse("1000");
    final order = _bloc.ordersModel[index];
    final title =
        "Lần ${_bloc.ordersModel.length - index} - Mã đơn ${order.id}";

    Decimal price = Decimal.parse(order.price ?? "0");
    // Decimal truTichDiem = Decimal.parse(order.truTichDiem ?? "0") * heso;
    // Decimal chietKhau = Decimal.parse(order.chietKhau ?? "0");
    Decimal total = price;
    if (total < Decimal.parse("0")) {
      total = Decimal.parse("0");
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: ColorUtil.raisinBlack,
                ),
              ),
            ),
            OutlinedButton(
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  Routes.coreReplacementServiceScreen,
                  arguments: {"orderDetail": order},
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: ColorUtil.brightYellow,
                side: const BorderSide(color: ColorUtil.brightYellow),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                minimumSize: Size.zero,
              ),
              child: const Text(
                "Chi tiết",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildInfoRow("Ngày thay", order.tvInsteadDate ?? ""),
        _buildInfoRow(
          "Thay tiếp theo",
          order.tvNextInsteadDate ?? "",
          valueColor: ColorUtil.red,
          isBold: true,
        ),
        _buildInfoRow("Tổng tiền", total.toString().toVND(), isBold: true),
      ],
    );
  }
}
