import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_format_money_vietnam/flutter_format_money_vietnam.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:intl/intl.dart';
import 'package:socbay/application.dart';
import 'package:socbay/blocs/home/home_bloc.dart';
import 'package:socbay/blocs/home/home_event.dart';
import 'package:socbay/blocs/home/home_state.dart';
import 'package:socbay/config/app_config.dart';
import 'package:socbay/constants/constants.dart';
import 'package:socbay/data/event_bus/event_bus_event.dart';
import 'package:socbay/data/model/home_service_model.dart';
import 'package:socbay/data/model/order_detail_model.dart';
import 'package:socbay/routes.dart';
import 'package:socbay/services/location_tracking_service.dart';
import 'package:socbay/utils/context_extension.dart';
import 'package:socbay/widgets/button_widget.dart';
import 'package:socbay/widgets/dialog/location_disclosure_dialog.dart';
import 'package:socbay/widgets/loading_indicator.dart';
import 'package:socbay/widgets/my_app_bar.dart';
import 'package:socbay/widgets/my_rich_text.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/model/order_model.dart';
import '../../data/model/order_rent_model.dart';
import '../../paths/images.dart';
import '../../utils/color_util.dart';
import '../../utils/image_util.dart';
import '../../widgets/banner_widget.dart';
import '../../widgets/box_shadow_widget.dart';
import '../../widgets/header_card_widget.dart';
import '../../widgets/ktv_slider_widget.dart';
import '../../widgets/status_bar_color_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late HomeBloc _bloc;
  bool _isTrackingShift = false;
  double _shiftTotalDistanceKm = 0.0;
  StreamSubscription? _ktvCollectionsReloadSub;

  @override
  void initState() {
    if (kDebugMode) {
      print("INIT HOME");
    }
    super.initState();
    _bloc = BlocProvider.of(context);
    _bloc.add(HomeStartedEvent());
    if (App.instance.userApp?.isUserRole() == true) {
      _checkTrackingStatus();
      LocationTrackingService.instance.addTaskDataCallback(
        _onLocationDataReceived,
      );
      _ktvCollectionsReloadSub = App.instance.eventBus
          .on<EventBusReloadKtvCollectionsEvent>()
          .listen((_) {
            if (mounted) {
              _bloc.add(HomeRefreshPendingCollectionEvent());
            }
          });
    }
  }

  @override
  void dispose() {
    _ktvCollectionsReloadSub?.cancel();
    if (App.instance.userApp?.isUserRole() == true) {
      LocationTrackingService.instance.removeTaskDataCallback(
        _onLocationDataReceived,
      );
    }
    super.dispose();
  }

  void _onLocationDataReceived(dynamic data) {
    if (!mounted) return;
    if (data is Map<String, dynamic> && data.containsKey('total_distance')) {
      final totalMeters = (data['total_distance'] as num?)?.toDouble() ?? 0.0;
      setState(() {
        _shiftTotalDistanceKm = totalMeters / 1000.0;
      });
    }
  }

  Future<void> _checkTrackingStatus() async {
    bool isTracking = await LocationTrackingService.instance.isTracking();
    double distanceKm = await LocationTrackingService.instance
        .getCurrentShiftDistanceKm();
    if (mounted) {
      setState(() {
        _isTrackingShift = isTracking;
        _shiftTotalDistanceKm = distanceKm;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HomeBloc, HomeState>(
      builder: _builder,
      listener: _listener,
    );
  }

  void _listener(BuildContext context, state) {}

  Widget _builder(BuildContext context, state) {
    return LoadingIndicator(
      isLoading: _bloc.isLoading,
      child: Scaffold(
        floatingActionButton: FloatingActionButton(
          heroTag: "home",
          backgroundColor: ColorUtil.brightYellow,
          shape: const CircleBorder(
            side: BorderSide(color: Colors.white, width: 3.0),
          ),
          tooltip: "Thêm công việc",
          onPressed: () {
            Navigator.pushNamed(
              context,
              App.instance.userApp?.isUserCustomer() == true
                  ? Routes.serviceScreen
                  : App.instance.userApp?.isUserRole() == true
                  ? Routes.staffServiceScreen
                  : Routes.staffServiceScreenSale,
              arguments: {"listService": _bloc.services, "index": ""},
            );
          },
          child: const Icon(Icons.add),
        ),
        appBar: _buildAppBar(),
        body: RefreshIndicator(
          onRefresh: _onRefresh,
          child: ListView(
            shrinkWrap: true,
            children: [
              const StatusBarColorWidget(),

              /// summary
              _buildSummary(),

              /// banner
              const SizedBox(height: paddingVertical),
              if (_bloc.banners.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: paddingHorizontal,
                  ),
                  child: BannerSliderWidget(banners: _bloc.banners),
                ),

              /// Công tắc Ca làm việc / Theo dõi vị trí ngầm (Chỉ hiển thị cho tài khoản Kỹ thuật viên)
              if (App.instance.userApp?.isUserRole() == true ||
                  App.instance.userApp?.hasAnyPermission([
                        'technician-locations.update',
                        'technician-locations.start-trip',
                        'technician-locations.stop-trip',
                      ]) ==
                      true) ...[
                const SizedBox(height: 15),
                _buildTechnicianShiftCard(),
              ],

              //product info
              if (App.instance.userApp?.isUserCustomer() == true)
                _buildProductInfo(),

              /// KTV slider (only for customer accounts)
              if (App.instance.userApp?.isUserRole() == false) ...[
                const SizedBox(height: 15),
                KtvSliderWidget(ktvList: _bloc.ktvList),
              ],

              /// service
              const SizedBox(height: 15),
              _buildService(),

              /// news
              const SizedBox(height: 20),
              buildBlogs(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  MyAppBar _buildAppBar() {
    return MyAppBar(
      leadWidget: IconButton(
        onPressed: _onPressMenu,
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.menu, color: Colors.white),
      ),
      actionWidgets: [
        IconButton(
          onPressed: _onPressNotification,
          icon: ImageUtil.loadAssetsImage(
            fileName: _bloc.hasUnreadNotification
                ? Images.iconNotiUnread
                : Images.iconNoti,
            width: 30,
            height: 30,
          ),
        ),
      ],
      titleWidget: MyRichText(
        firstText: "Xin Chào, ",
        mainAxisAlignment: MainAxisAlignment.start,
        secondText: '${App.instance.userApp?.username}',
        firstTextStyle: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.bold,
        ),
        secondTextStyle: const TextStyle(
          overflow: TextOverflow.ellipsis,
          fontSize: 19,
          color: ColorUtil.raisinBlack,
          fontWeight: FontWeight.bold,
        ),
        onTapSecond: () {},
      ),
    );
  }

  Widget _buildProductInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            paddingHorizontal,
            16,
            paddingHorizontal,
            10,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: ColorUtil.bangladeshGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.water_drop_outlined,
                  color: ColorUtil.bangladeshGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Nhật ký thay lõi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: ColorUtil.raisinBlack,
                  ),
                ),
              ),
              if (_bloc.lstMachine.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: ColorUtil.bangladeshGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_bloc.lstMachine.length} máy',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: ColorUtil.bangladeshGreen,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_bloc.lstMachine.isEmpty)
          _buildEmptyMachineWidget(context)
        else
          SizedBox(
            height: 264,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: paddingHorizontal),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _bloc.lstMachine.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: _buildMachineItem,
            ),
          ),
      ],
    );
  }

  void _detailMachine(OrderModel orderModel) {
    Navigator.pushNamed(
      context,
      Routes.machineDetail,
      arguments: {
        'id_oder': orderModel,
        'id_user': App.instance.userApp?.phone.toString(),
      },
    );
  }

  DateTime? _parseDateOnly(String? raw) {
    if (raw == null || raw.trim().isEmpty || raw.contains('-0001')) {
      return null;
    }
    final text = raw.trim();
    try {
      final parsed =
          DateTime.tryParse(text) ?? DateFormat('dd/MM/yyyy').tryParse(text);
      if (parsed != null) {
        return DateTime(parsed.year, parsed.month, parsed.day);
      }
    } catch (_) {}
    return null;
  }

  String _formatDateOnly(String? raw) {
    final parsed = _parseDateOnly(raw);
    if (parsed != null) {
      return DateFormat('dd/MM/yyyy').format(parsed);
    }
    return 'Chưa cập nhật';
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
    final startDate = _parseDateOnly(rentalStartDateRaw);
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

  OrderRent? _getOrderRentForMachine(OrderModel machine) {
    if (machine.id != null && _bloc.machineOrderRents[machine.id!] != null) {
      return _bloc.machineOrderRents[machine.id!];
    }
    return machine.orderRent;
  }

  bool _isRentMachine(OrderModel machine) {
    if (_getOrderRentForMachine(machine) != null) return true;
    final label = machine.orderTypeLabel?.trim().toLowerCase() ?? '';
    return label.contains('thuê');
  }

  Widget _buildEmptyMachineWidget(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: paddingHorizontal),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            Navigator.pushNamed(context, Routes.userNewOrderScreen);
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: ColorUtil.bangladeshGreen.withValues(alpha: 0.3),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: ColorUtil.bangladeshGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.add_circle_outline_rounded,
                    color: ColorUtil.bangladeshGreen,
                    size: 34,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chưa có nhật ký thay lõi',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16.5,
                          color: ColorUtil.raisinBlack,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Bấm để thêm thiết bị và theo dõi lịch thay lõi, bảo dưỡng định kỳ.',
                        style: TextStyle(
                          fontSize: 14,
                          color: ColorUtil.spanishGray,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: ColorUtil.bangladeshGreen,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMachineItem(BuildContext context, int index) {
    final int reversedIndex = _bloc.lstMachine.length - 1 - index;
    final OrderModel machine = _bloc.lstMachine[reversedIndex];
    final bool isRent = _isRentMachine(machine);
    final OrderRent? orderRent = _getOrderRentForMachine(machine);
    final int? maintainMonths = int.tryParse(
      orderRent?.maintenanceCycleMonths?.trim() ?? '',
    );

    final String imageUrl =
        (machine.product?.images == null ||
            machine.product!.images!.isEmpty ||
            machine.product!.images![0].link == null)
        ? ''
        : '$protocol${AppConfig.instance.values.apiUrl}${machine.product!.images![0].link!}';

    final String typeLabel = (machine.orderTypeLabel ?? '').trim().isNotEmpty
        ? 'Đơn ${machine.orderTypeLabel!.trim()}'
        : (isRent ? 'Đơn thuê' : 'Đơn dịch vụ');

    final String startDateText = isRent
        ? _formatDateOnly(orderRent?.rentalDate ?? machine.createdAt)
        : _formatDateOnly(machine.createdAt);

    final String addressText = (machine.address ?? '').trim();
    final DateTime? nextDate = _getMachineNextReplacementDateTime(machine);
    final String nextDateText = nextDate != null
        ? DateFormat('dd/MM/yyyy').format(nextDate)
        : _getMachineNextReplacementDate(machine);

    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final bool isOverdue = nextDate != null && nextDate.isBefore(today);
    final bool isDueSoon =
        nextDate != null &&
        !isOverdue &&
        nextDate.difference(today).inDays <= 14;

    final Color statusBgColor = nextDateText.isEmpty
        ? const Color(0xFFF8FAFC)
        : isOverdue
        ? const Color(0xFFFEF2F2)
        : isDueSoon
        ? const Color(0xFFFFFBEB)
        : const Color(0xFFF0FDFA);
    final Color statusBorderColor = nextDateText.isEmpty
        ? const Color(0xFFE2E8F0)
        : isOverdue
        ? const Color(0xFFFECACA)
        : isDueSoon
        ? const Color(0xFFFDE68A)
        : const Color(0xFF99F6E4);
    final Color statusAccentColor = nextDateText.isEmpty
        ? const Color(0xFF64748B)
        : isOverdue
        ? const Color(0xFFDC2626)
        : isDueSoon
        ? const Color(0xFFD97706)
        : const Color(0xFF0F766E);

    final double screenWidth = MediaQuery.of(context).size.width;
    final double cardWidth = _bloc.lstMachine.length == 1
        ? screenWidth - (paddingHorizontal * 2)
        : screenWidth * 0.88;

    return SizedBox(
      width: cardWidth,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _detailMachine(machine),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top: Ảnh sản phẩm + Loại đơn + Tên máy + Ngày lắp/thuê
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 92,
                      height: 92,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: imageUrl.isNotEmpty
                          ? ImageUtil.loadNetWorkImage(
                              url: imageUrl,
                              height: 84,
                              width: 84,
                              fit: BoxFit.contain,
                            )
                          : const Icon(
                              Icons.water_drop_outlined,
                              color: ColorUtil.bangladeshGreen,
                              size: 38,
                            ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isRent
                                      ? const Color(0xFFEFF6FF)
                                      : const Color(0xFFECFDF5),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  typeLabel,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: isRent
                                        ? const Color(0xFF1D4ED8)
                                        : ColorUtil.bangladeshGreen,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 22,
                                color: Colors.grey.shade400,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            machine.product?.name ?? 'Thiết bị lọc nước',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: ColorUtil.raisinBlack,
                              fontSize: 16.5,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Metadata gọn: Ngày mua/thuê & Vị trí lắp đặt
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: Colors.grey.shade500,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        isRent
                            ? 'Bắt đầu thuê: $startDateText${maintainMonths != null && maintainMonths > 0 ? ' • Chu kỳ $maintainMonths tháng' : ''}'
                            : 'Ngày lắp: $startDateText',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
                if (addressText.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          addressText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const Spacer(),

                // Highlight footer: Ngày thay tiếp theo / Ngày bảo dưỡng tiếp theo
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusBorderColor),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isOverdue
                            ? Icons.warning_amber_rounded
                            : Icons.event_available_rounded,
                        size: 19,
                        color: statusAccentColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isRent
                              ? 'Bảo dưỡng tiếp theo'
                              : 'Ngày thay tiếp theo',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: statusAccentColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        nextDateText.isNotEmpty
                            ? nextDateText
                            : 'Chưa cập nhật',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: statusAccentColor,
                        ),
                      ),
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

  DateTime? _getMachineNextReplacementDateTime(OrderModel machine) {
    if (_isRentMachine(machine)) {
      final orderRent = _getOrderRentForMachine(machine);
      final int? maintainMonths = int.tryParse(
        orderRent?.maintenanceCycleMonths?.trim() ?? '',
      );
      return _calculateNextMaintenanceDate(
        orderRent?.rentalDate,
        maintainMonths,
      );
    }

    final cores = machine.productFilterCoresModel ?? [];
    DateTime? earliestDate;
    for (final core in cores) {
      final dateOnly = _parseDateOnly(core.endTime);
      if (dateOnly == null) continue;
      if (earliestDate == null || dateOnly.isBefore(earliestDate)) {
        earliestDate = dateOnly;
      }
    }
    if (earliestDate != null) {
      return earliestDate;
    }

    for (final element in _bloc.orderFilterCore) {
      if (element.orderId == machine.id?.toString()) {
        final parsed = _parseDateOnly(element.replaceDatePromise);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  String _getMachineNextReplacementDate(OrderModel machine) {
    final parsed = _getMachineNextReplacementDateTime(machine);
    if (parsed != null) {
      return DateFormat('dd/MM/yyyy').format(parsed);
    }
    if (_isRentMachine(machine)) {
      return '';
    }

    for (final element in _bloc.orderFilterCore) {
      if (element.orderId == machine.id?.toString()) {
        return (element.replaceDatePromise ?? '').trim();
      }
    }
    return '';
  }

  Widget _buildSummary() {
    return SizedBox(
      height: 160,
      child: Stack(
        children: [
          Container(
            height: 100,
            width: double.infinity,
            color: ColorUtil.bangladeshGreen,
            child: Column(children: const [SizedBox(height: 8)]),
          ),
          Positioned(
            bottom: 0,
            left: paddingHorizontal,
            right: paddingHorizontal,
            child: Container(
              height: 130,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.all(Radius.circular(10.0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withValues(alpha: 0.4),
                    spreadRadius: 5,
                    blurRadius: 7,
                    offset: const Offset(0, 2), // changes position of shadow
                  ),
                ],
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: paddingHorizontal,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text(
                          "Thay lõi lọc nước SocBay",
                          style: TextStyle(
                            color: ColorUtil.bangladeshGreen,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: Colors.grey.withValues(alpha: 0.7)),
                  Expanded(
                    child: Row(
                      children: [
                        if (App.instance.userApp?.isUserCustomer() ??
                            false) ...[
                          _buildBoxSummary(
                            context,
                            "Tích điểm",
                            "${_bloc.user?.point ?? 0}",
                            Images.iconPoint,
                          ),
                          Container(
                            width: 1,
                            color: Colors.grey.withValues(alpha: 0.7),
                          ),
                        ] else if (App.instance.userApp?.isUserSale() ??
                            false) ...[
                          _buildBoxSummary(
                            context,
                            "Tổng đơn",
                            "${_bloc.totalOrderAll}",
                            Images.iconFeedback,
                          ),
                          _buildBoxSummary(
                            context,
                            "Doanh số",
                            _bloc.totalPriceAll.toInt().toVND(),
                            Images.iconStats,
                          ),
                        ] else if (App.instance.userApp?.isUserRole() ??
                            false) ...[
                          _buildBoxSummary(
                            context,
                            "Tổng đơn",
                            "${_bloc.totalOrderAll}",
                            Images.iconFeedback,
                          ),
                          _buildBoxSummary(
                            context,
                            "Doanh số",
                            _bloc.totalPriceAll.toInt().toVND(),
                            Images.iconPoint,
                          ),
                          _buildBoxSummary(
                            context,
                            "Thưởng nóng",
                            _formatMonthlyBonus(
                              _bloc.user?.userProfile?.monthlyBonus ??
                                  App
                                      .instance
                                      .userApp
                                      ?.userProfile
                                      ?.monthlyBonus,
                            ),
                            Images.iconStats,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildContainer(
    BuildContext context,
    String title,
    String value,
    String image,
  ) {
    return Expanded(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 15),
                  child: ImageUtil.loadAssetsImage(
                    fileName: image,
                    width: 20,
                    height: 20,
                  ),
                ),
                Container(
                  alignment: Alignment.center,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: ColorUtil.bangladeshGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              alignment: Alignment.center,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 17,
                  color: ColorUtil.bangladeshGreen,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatMonthlyBonus(String? bonus) {
    if (bonus == null || bonus.trim().isEmpty) return 0.toVND();
    final clean = bonus.replaceAll(',', '').replaceAll('.', '').trim();
    final parsed = int.tryParse(clean) ?? (double.tryParse(bonus) ?? 0).toInt();
    return parsed.toVND();
  }

  Widget _buildBoxSummary(
    BuildContext context,
    String title,
    String value,
    String image, {
    void Function()? onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 10, left: 4, right: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ImageUtil.loadAssetsImage(
                    fileName: image,
                    width: 18,
                    height: 18,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        title,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: ColorUtil.bangladeshGreen,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 16,
                      color: ColorUtil.bangladeshGreen,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildService() {
    return BoxShadowWidget(
      child: Column(
        children: [
          const HeaderCardWidget(text: 'Dịch vụ tại nhà', isViewMore: false),
          AlignedGridView.count(
            padding: const EdgeInsets.symmetric(
              horizontal: paddingHorizontal,
              vertical: paddingVertical,
            ),
            addRepaintBoundaries: false,
            shrinkWrap: true,
            itemCount: _bloc.allServices.length,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            crossAxisCount: 3,
            itemBuilder: _itemService,
          ),
        ],
      ),
    );
  }

  Widget _itemService(BuildContext context, int index) {
    final HomeServiceModel itemHomeService = _bloc.allServices[index];
    final widthImage = (context.width - 80) / 3 - 60;
    final heightImage = (context.width - 60) / 3 - 60;
    final user = App.instance.userApp;
    final isAdminOrSuperAdmin = user?.isAdminOrSuperAdmin == true;

    return ButtonWidget(
      onTap: () {
        if (!isAdminOrSuperAdmin && user?.isUserCustomer() == true) {
          if (index == 0) {
            Navigator.pushNamed(context, Routes.customerOrderListScreen);
          } else if (index == 1) {
            const url = "tel:0963456911";
            launchUrl(Uri.parse(url));
          } else if (index == 2) {
            Navigator.pushNamed(
              context,
              Routes.feedbackScreen,
              arguments: {"fbId": "0", "orderId": "0"},
            );
          } else if (index == 3) {
            Navigator.pushNamed(
              context,
              Routes.coreReplacementServiceScreen,
              arguments: {
                "orderDetail": OrderDetailModel(
                  id: int.parse(
                    (_bloc.orderFilterCore.isNotEmpty
                            ? _bloc.orderFilterCore[0].orderId
                            : null) ??
                        "0",
                  ),
                ),
              },
            );
          }
        } else if (!isAdminOrSuperAdmin && user?.isUserRole() == true) {
          if (index == 0) {
            Navigator.pushNamed(
              context,
              Routes.staffFeedbackScreen,
              arguments: {"fbId": "0", "orderId": "0"},
            );
          } else if (index == 1) {
            Navigator.pushNamed(context, Routes.orderManagerScreen);
          } else if (index == 2) {
            Navigator.pushNamed(context, Routes.retailOrderScreen);
          } else if (index == 3) {
            Navigator.pushNamed(context, Routes.warehouseScreen);
          } else if (index == 4) {
            Navigator.pushNamed(context, Routes.ktvWalletScreen);
          } else if (index == 5) {
            Navigator.pushNamed(context, Routes.ktvCollectionListScreen).then((
              _,
            ) {
              if (mounted) {
                _bloc.add(HomeRefreshPendingCollectionEvent());
              }
            });
          }
        } else {
          if (index == 0) {
            Navigator.pushNamed(context, Routes.evaluateScreen);
          } else if (index == 1) {
            Navigator.pushNamed(context, Routes.orderManagerScreenBySale);
          } else if (index == 2) {
            Navigator.pushNamed(context, Routes.feedbackkScreen);
          } else if (index == 3) {
            Navigator.pushNamed(context, Routes.staffCustomerInformationList);
          } else if (index == 4) {
            Navigator.pushNamed(context, Routes.taskTimelineScreen);
          } else if (index == 5) {
            Navigator.pushNamed(context, Routes.debtManagementListScreen);
          }
        }
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(
                color: ColorUtil.bangladeshGreen.withValues(alpha: 0.4),
              ),
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Column(
              children: [
                ImageUtil.loadAssetsImage(
                  fileName: itemHomeService.image ?? "",
                  width: widthImage,
                  height: heightImage,
                ),
                const SizedBox(height: 7),
                if (!isAdminOrSuperAdmin &&
                    user?.isUserCustomer() == true &&
                    index == 4) ...[
                  SizedBox(
                    height: 30,
                    child: Text(
                      itemHomeService.name ?? "",
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: const TextStyle(
                        fontSize: 13,
                        color: ColorUtil.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ] else ...[
                  SizedBox(
                    height: 30,
                    child: Text(
                      itemHomeService.name ?? "",
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: const TextStyle(
                        fontSize: 13,
                        color: ColorUtil.bangladeshGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
                Html(
                  data: itemHomeService.des ?? "",
                  style: {
                    '#': Style(
                      fontSize: FontSize(11),
                      maxLines: 3,
                      textOverflow: TextOverflow.ellipsis,
                      color: Colors.black,
                      textAlign: TextAlign.center,
                    ),
                  },
                ),
              ],
            ),
          ),
          if (!isAdminOrSuperAdmin &&
              user?.isUserRole() == true &&
              index == 5 &&
              _bloc.pendingCollectionCount > 0)
            Positioned(
              top: -6,
              right: -6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                decoration: BoxDecoration(
                  color: ColorUtil.red,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  _bloc.pendingCollectionCount > 99
                      ? '99+'
                      : '${_bloc.pendingCollectionCount}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget buildBlogs() {
    return BoxShadowWidget(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HeaderCardWidget(text: "Tin tức", onViewMore: _goToListNews),
          ListView.separated(
            padding: const EdgeInsets.symmetric(
              horizontal: paddingHorizontal,
              vertical: paddingVertical,
            ),
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemCount: _bloc.blogs.length >= 5 ? 5 : _bloc.blogs.length,
            itemBuilder: _buildItemBlog,
            separatorBuilder: _separateView,
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _separateView(BuildContext context, int index) {
    return const SizedBox(height: 8);
  }

  Widget _buildItemBlog(BuildContext context, int index) {
    final itemBlog = _bloc.blogs[index];
    return ButtonWidget(
      onTap: () {
        Navigator.pushNamed(context, Routes.newDetail, arguments: itemBlog);
      },
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10.0),
            child: ImageUtil.loadNetWorkImage(
              url: itemBlog.imageUrl,
              fit: BoxFit.cover,
              height: 100,
              width: 100,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${itemBlog.name}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: ColorUtil.bangladeshGreen,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _onPressNotification() {
    if (_bloc.hasUnreadNotification) {
      setState(() {
        _bloc.hasUnreadNotification = false;
      });
      _bloc.markNotificationAsRead();
    }
    Navigator.pushNamed(context, Routes.notificationScreen).then((_) {
      _bloc.add(HomeStartedEvent());
    });
  }

  void _onPressMenu() {
    Navigator.pushNamed(context, Routes.userProfileScreen);
  }

  void _goToListNews() {
    Navigator.pushNamed(context, Routes.newsScreen);
  }

  Future<void> _onRefresh() async {
    _bloc.add(HomeStartedEvent());
  }

  Widget _buildTechnicianShiftCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: paddingHorizontal),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
        ],
        border: Border.all(
          color: _isTrackingShift
              ? ColorUtil.bangladeshGreen
              : Colors.grey.shade300,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _isTrackingShift
                  ? ColorUtil.bangladeshGreen.withValues(alpha: 0.1)
                  : Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isTrackingShift ? Icons.my_location : Icons.location_off,
              color: _isTrackingShift ? ColorUtil.bangladeshGreen : Colors.grey,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isTrackingShift
                      ? "Đang trong ca làm việc"
                      : "Bắt đầu ca làm việc",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isTrackingShift
                      ? "🚗 Đã đi: ${_shiftTotalDistanceKm.toStringAsFixed(2)} km (Đang theo dõi ca)"
                      : "Gạt để bắt đầu tính quãng đường di chuyển",
                  style: TextStyle(
                    fontSize: 12,
                    color: _isTrackingShift
                        ? ColorUtil.bangladeshGreen
                        : Colors.grey.shade600,
                    fontWeight: _isTrackingShift
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _isTrackingShift,
            activeThumbColor: ColorUtil.bangladeshGreen,
            onChanged: (value) async {
              if (value) {
                final agreed = await LocationDisclosureDialog.showForPurpose(
                  context,
                  purpose: LocationDisclosurePurpose.technicianShift,
                );
                if (!agreed) {
                  return;
                }
                bool started = await LocationTrackingService.instance
                    .startTracking();
                if (mounted) {
                  setState(() {
                    _isTrackingShift = started;
                    if (started) {
                      _shiftTotalDistanceKm = 0.0;
                    }
                  });
                }
              } else {
                await LocationTrackingService.instance.stopTracking();
                if (mounted) {
                  setState(() {
                    _isTrackingShift = false;
                    _shiftTotalDistanceKm = 0.0;
                  });
                }
              }
            },
          ),
        ],
      ),
    );
  }
}
