import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:socbay/application.dart';
import 'package:socbay/blocs/history/history_screen_bloc.dart';
import 'package:socbay/blocs/history/history_screen_event.dart';
import 'package:socbay/blocs/history/history_screen_state.dart';
import 'package:socbay/config/app_config.dart';
import 'package:socbay/constants/constants.dart';
import 'package:socbay/data/model/order_model.dart';
import 'package:socbay/data/model/order_rent_model.dart';
import 'package:socbay/data/model/task_model.dart';
import 'package:socbay/routes.dart';
import 'package:socbay/utils/color_util.dart';
import 'package:socbay/utils/context_extension.dart';
import 'package:socbay/utils/image_util.dart';
import 'package:socbay/widgets/button_widget.dart';
import 'package:socbay/widgets/last_replace_date_filter_bar.dart';
import 'package:socbay/widgets/loading_indicator.dart';
import 'package:socbay/widgets/my_app_bar.dart';
import 'package:socbay/widgets/text_field_default.dart';
import 'package:url_launcher/url_launcher.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with TickerProviderStateMixin {
  late HistoryScreenBloc _bloc;
  late TabController _tabHistoryController;
  late TextEditingController _feedbackController;
  final TextEditingController _productSearchController =
      TextEditingController();
  Timer? _searchDebounce;
  String? _sortLastReplaceDate;
  @override
  void initState() {
    super.initState();
    _bloc = BlocProvider.of(context);
    _bloc.add(HistoryScreenTabPressEvent(1));
    _feedbackController = TextEditingController();
    _tabHistoryController = TabController(
      length: 2,
      initialIndex: _bloc.state.initialIndex,
      vsync: this,
    );
    _tabHistoryController.addListener(() {
      if (!mounted) return;
      setState(() {
        if (_tabHistoryController.index !=
            _tabHistoryController.previousIndex) {
          _bloc.add(HistoryScreenTabPressEvent(_tabHistoryController.index));
        }
      });
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _productSearchController.dispose();
    _feedbackController.dispose();
    _tabHistoryController.dispose();
    super.dispose();
  }

  void _onProductSearchChanged(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        _reloadProductsWithFilters();
      }
    });
  }

  void _reloadProductsWithFilters() {
    _bloc.add(
      HistoryScreenTabPressEvent(
        1,
        search: _productSearchController.text,
        sortLastReplaceDate: _sortLastReplaceDate ?? '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HistoryScreenBloc, HistoryScreenState>(
      builder: _builder,
      listener: _listener,
    );
  }

  void _listener(BuildContext context, HistoryScreenState state) {
    if (state is BookingDeleteSuccessState) {
      context.showSnackBar("Hủy thành công!");
    }
    if (state is BookingDeleteErrorState) {
      context.showSnackBar("Hủy thất bại!");
    }
    if (state is HistoryScreenInitialState) {
      setState(() {});
    }
  }

  Widget _builder(BuildContext context, HistoryScreenState state) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: "history_screen",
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
            arguments: {"listService": [], "index": ""},
          );
        },
        child: const Icon(Icons.add),
      ),
      appBar: MyAppBar(title: "Lịch sử", isBackNavigation: false),
      body: LoadingIndicator(
        isLoading: _bloc.isLoading,
        child: RefreshIndicator(
          onRefresh: () async {
            _bloc.add(HistoryScreenTabPressEvent(_tabHistoryController.index));
          },
          child: Column(
            children: [
              TabBar(
                controller: _tabHistoryController,
                indicatorColor: ColorUtil.bangladeshGreen,
                tabs: [
                  _buildTab('Lịch sử đặt lịch'),
                  _buildTab('Nhật ký thay lõi'),
                ],
              ),
              Expanded(
                child: IndexedStack(
                  index: _tabHistoryController.index,
                  children: [_buildServiceHistory(), _buildProductsHistory()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Tab _buildTab(text) {
    return Tab(
      height: 36,
      child: Text(
        text,
        style: const TextStyle(
          color: ColorUtil.bangladeshGreen,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildServiceHistory() {
    if (_bloc.lstBooking.isEmpty) {
      return const Text('Khách hàng chưa đặt lịch');
    }
    return ListView.separated(
      itemBuilder: _buildItemServiceHistory,
      separatorBuilder: separatorBuilder,
      itemCount: _bloc.lstBooking.length,
    );
  }

  Widget _buildProductsHistory() {
    final hasActiveFilter = _productSearchController.text.trim().isNotEmpty;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: TextField(
              controller: _productSearchController,
              onChanged: _onProductSearchChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) {
                _searchDebounce?.cancel();
                _reloadProductsWithFilters();
              },
              style: const TextStyle(
                fontSize: 13.5,
                color: ColorUtil.raisinBlack,
              ),
              decoration: InputDecoration(
                hintText: 'Tìm tên máy, vị trí lắp đặt, model, mã máy...',
                hintStyle: const TextStyle(
                  color: ColorUtil.spanishGray,
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: ColorUtil.spanishGray,
                  size: 20,
                ),
                suffixIcon: _productSearchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: ColorUtil.spanishGray,
                        ),
                        onPressed: () {
                          _searchDebounce?.cancel();
                          _productSearchController.clear();
                          setState(() {});
                          _reloadProductsWithFilters();
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
              ),
            ),
          ),
        ),
        LastReplaceDateFilterBar(
          sortOrder: _sortLastReplaceDate,
          onSortOrderChanged: (sort) {
            setState(() {
              _sortLastReplaceDate = sort;
            });
            _reloadProductsWithFilters();
          },
          onClearAll: () {
            setState(() {
              _sortLastReplaceDate = null;
            });
            _reloadProductsWithFilters();
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              const Icon(
                Icons.water_drop_outlined,
                size: 16,
                color: ColorUtil.bangladeshGreen,
              ),
              const SizedBox(width: 6),
              Text(
                'Tổng số máy: ${_bloc.lstMachine.length}',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: ColorUtil.bangladeshGreen,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _bloc.lstMachine.isEmpty
              ? Center(
                  child: Text(
                    hasActiveFilter
                        ? 'Không tìm thấy sản phẩm phù hợp'
                        : 'Khách hàng chưa thay lõi',
                    style: const TextStyle(
                      color: ColorUtil.spanishGray,
                      fontSize: 14,
                    ),
                  ),
                )
              : ListView.separated(
                  itemBuilder: _buildItemMachineInUse,
                  separatorBuilder: separatorBuilder,
                  itemCount: _bloc.lstMachine.length,
                ),
        ),
      ],
    );
  }

  Widget separatorBuilder(BuildContext context, int index) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(width: 1.0, color: Colors.black26)),
      ),
    );
  }

  Widget _buildItemServiceHistory(BuildContext context, int index) {
    TaskModel taskModel = _bloc.lstBooking[index];
    final dataFormat = _formatDatetime(taskModel.timeStart);
    return _buildServiceHistoryCard(taskModel, dataFormat);
  }

  Widget _buildServiceHistoryCard(TaskModel taskModel, String dataFormat) {
    final canCancel =
        taskModel.status == '1' ||
        taskModel.status == '2' ||
        taskModel.status == '5';
    final staffPhone = taskModel.staff?.phone ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: paddingHorizontal,
        vertical: 8,
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _detailTask(taskModel),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: ColorUtil.bangladeshGreen.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.event_note_outlined,
                              color: ColorUtil.bangladeshGreen,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mã Dịch Vụ: DV_${taskModel.id}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: ColorUtil.raisinBlack,
                                  ),
                                  maxLines: 2,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  taskModel.name ?? '',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[700],
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: _buildHistoryStatusBadge(
                                    taskModel.getStatus(),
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
                const Divider(height: 24, color: Color(0xFFEFEFEF)),
                _buildHistoryInfoRow(
                  Icons.access_time,
                  'Thời gian',
                  dataFormat,
                  valueColor: ColorUtil.red,
                  isBoldValue: true,
                ),
                const SizedBox(height: 10),
                _buildHistoryInfoRow(
                  Icons.person_outline,
                  'Kỹ thuật viên',
                  taskModel.staff?.username ?? 'Chưa giao',
                ),
                const SizedBox(height: 10),
                _buildHistoryInfoRow(
                  Icons.phone_outlined,
                  'SĐT KTV',
                  staffPhone.isEmpty ? 'Chưa có' : staffPhone,
                  valueColor: staffPhone.isEmpty
                      ? Colors.grey[600]
                      : ColorUtil.bangladeshGreen,
                  isBoldValue: staffPhone.isNotEmpty,
                  onTap: staffPhone.isEmpty
                      ? null
                      : () => launchUrl(Uri.parse('tel:$staffPhone')),
                ),
                if (canCancel) ...[
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: () => _cancelTask(taskModel),
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text('Hủy lịch'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ColorUtil.red,
                        side: const BorderSide(color: ColorUtil.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: ColorUtil.bangladeshGreen.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: ColorUtil.bangladeshGreen,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildHistoryInfoRow(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
    bool isBoldValue = false,
    double labelWidth = 96,
    VoidCallback? onTap,
  }) {
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.grey[600]),
        const SizedBox(width: 8),
        SizedBox(
          width: labelWidth,
          child: Text(
            label,
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: valueColor ?? ColorUtil.raisinBlack,
              fontWeight: isBoldValue ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );

    if (onTap == null) {
      return content;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: content,
      ),
    );
  }

  Widget _buildItemMachineInUse(BuildContext context, int index) {
    final int itemIndex = _bloc.sortLastReplaceDate.isNotEmpty
        ? index
        : _bloc.lstMachine.length - 1 - index;

    OrderModel machine = _bloc.lstMachine[itemIndex];
    var dataFormat = _formatDateOnly(machine.createdAt);

    return _buildMachineInUseCard(machine, dataFormat);
  }

  Widget _buildMachineInUseCard(OrderModel machine, String dataFormat) {
    final bool isRent = _isRentMachine(machine);
    final OrderRent? orderRent = _getOrderRentForMachine(machine);
    final int? maintainMonths = int.tryParse(
      orderRent?.maintenanceCycleMonths?.trim() ?? '',
    );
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
    final Color nextDateColor = nextDateText.isEmpty
        ? Colors.grey[600]!
        : isOverdue
        ? const Color(0xFFDC2626)
        : isDueSoon
        ? const Color(0xFFD97706)
        : ColorUtil.bangladeshGreen;

    String imageUrl =
        (machine.product?.images == null ||
            machine.product!.images!.isEmpty ||
            machine.product!.images![0].link == null)
        ? ""
        : "$protocol${AppConfig.instance.values.apiUrl}${machine.product!.images![0].link!}";

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: paddingHorizontal,
        vertical: 8,
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _detailMachine(machine),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.black12),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: imageUrl.isEmpty
                            ? Icon(
                                Icons.water_drop,
                                color: ColorUtil.bangladeshGreen.withValues(
                                  alpha: 0.5,
                                ),
                                size: 30,
                              )
                            : ImageUtil.loadNetWorkImage(
                                url: imageUrl,
                                height: 56,
                                width: 56,
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            machine.product?.name ?? 'Sản phẩm',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: ColorUtil.raisinBlack,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Model: ${machine.product?.name ?? ''}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[700],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (machine.orderTypeLabel != null &&
                              machine.orderTypeLabel!.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    machine.orderTypeLabel!
                                        .toLowerCase()
                                        .contains('thuê')
                                    ? const Color(0xFFEFF6FF)
                                    : const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Đơn ${machine.orderTypeLabel!.trim()}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color:
                                      machine.orderTypeLabel!
                                          .toLowerCase()
                                          .contains('thuê')
                                      ? const Color(0xFF1D4ED8)
                                      : ColorUtil.bangladeshGreen,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24, color: Color(0xFFEFEFEF)),
                if (machine.orderTypeLabel != null &&
                    machine.orderTypeLabel!.trim().isNotEmpty) ...[
                  _buildHistoryInfoRow(
                    Icons.sell_outlined,
                    'Loại đơn',
                    machine.orderTypeLabel!.trim(),
                    labelWidth: 132,
                    valueColor:
                        machine.orderTypeLabel!.toLowerCase().contains('thuê')
                        ? const Color(0xFF1D4ED8)
                        : ColorUtil.bangladeshGreen,
                    isBoldValue: true,
                  ),
                  const SizedBox(height: 8),
                ],
                _buildHistoryInfoRow(
                  Icons.calendar_today_outlined,
                  'Ngày mua',
                  dataFormat,
                  labelWidth: 132,
                  valueColor: ColorUtil.bangladeshGreen,
                  isBoldValue: true,
                ),
                const SizedBox(height: 8),
                _buildHistoryInfoRow(
                  isOverdue
                      ? Icons.warning_amber_rounded
                      : Icons.event_available_outlined,
                  'Ngày hẹn thay lõi',
                  nextDateText.isNotEmpty ? nextDateText : 'Chưa cập nhật',
                  labelWidth: 132,
                  valueColor: nextDateColor,
                  isBoldValue: nextDateText.isNotEmpty,
                ),
                if (isRent && maintainMonths != null && maintainMonths > 0) ...[
                  const SizedBox(height: 8),
                  _buildHistoryInfoRow(
                    Icons.autorenew_outlined,
                    'Chu kỳ thay',
                    '$maintainMonths tháng',
                    labelWidth: 132,
                    valueColor: const Color(0xFF1D4ED8),
                    isBoldValue: true,
                  ),
                ],
                if (machine.address != null &&
                    machine.address!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _buildHistoryInfoRow(
                    Icons.location_on_outlined,
                    'Vị trí lắp đặt',
                    machine.address!,
                    labelWidth: 132,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _cancelTask(TaskModel taskModel) async {
    return showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Vui lòng cho biết lý do bạn hủy dịch vụ',
            textAlign: TextAlign.center,
          ),
          content: TextFieldDefault(
            controller: _feedbackController,
            maxLines: 5,
          ),
          actions: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildButtonDialog(
                  isPositive: false,
                  text: 'Hủy',
                  action: () {
                    Navigator.pop(context);
                    _feedbackController.clear();
                  },
                ),
                const SizedBox(width: 16),
                _buildButtonDialog(
                  isPositive: true,
                  text: 'Gửi',
                  action: () {
                    _bloc.add(
                      BookingDeleteTaskEvent(
                        taskModel.id ?? 0,
                        taskModel.name!,
                        _feedbackController.text,
                      ),
                    );
                    Navigator.pop(context);
                    _feedbackController.clear();
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildButtonDialog({isPositive, action, text}) {
    return Expanded(child: _button(isPositive, action, text));
  }

  StatelessWidget _button(isPositive, action, text) {
    return ButtonWidget(
      color: isPositive ? ColorUtil.bangladeshGreen : Colors.grey,
      borderRadius: BorderRadius.circular(30),
      padding: const EdgeInsets.symmetric(vertical: 10),
      onTap: () {
        if (action == null) {
          Navigator.pop(context);
        } else {
          action();
        }
      },
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, color: Colors.white),
      ),
    );
  }

  void _detailTask(TaskModel taskModel) {
    Navigator.pushNamed(
      context,
      Routes.detailBookingScreen,
      arguments: {'id': taskModel.id},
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

  String _formatDateOnly(String? raw) {
    final parsed = _parseDateOnly(raw);
    if (parsed != null) {
      return DateFormat('dd/MM/yyyy').format(parsed);
    }
    return 'Chưa cập nhật';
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

  DateTime? _pickRepresentativeScheduleDate(List<DateTime> dates) {
    if (dates.isEmpty) return null;
    dates.sort();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (final date in dates) {
      if (!date.isBefore(today)) {
        return date;
      }
    }
    return dates.last;
  }

  DateTime? _getMachineNextReplacementDateTime(OrderModel machine) {
    // Ưu tiên ngày hẹn lịch đã tính đồng bộ từ backend (next_replace_date)
    final apiNextDate = _parseDateOnly(machine.nextReplaceDate);
    if (apiNextDate != null) {
      return apiNextDate;
    }

    if (_isRentMachine(machine)) {
      final orderRent = _getOrderRentForMachine(machine);
      final rawCycle = orderRent?.maintenanceCycleMonths?.trim();
      final int? parsedCycle = (rawCycle == null || rawCycle.isEmpty)
          ? 3
          : int.tryParse(rawCycle);
      if (parsedCycle == null || parsedCycle <= 0) {
        return null;
      }
      final startRaw = (orderRent?.rentalDate?.trim().isNotEmpty ?? false)
          ? orderRent!.rentalDate
          : (machine.ngaymua ?? machine.createdAt);
      return _calculateNextMaintenanceDate(startRaw, parsedCycle);
    }

    // Đơn dịch vụ: ưu tiên OrderFilterCores (replace_date_promise), fallback OrderDetails (product_filter_cores.end_time)
    final orderCoreDates = <DateTime>[];
    for (final core in machine.orderFilterCoresModel ?? []) {
      final dateOnly = _parseDateOnly(core.replaceDatePromise);
      if (dateOnly != null) {
        orderCoreDates.add(dateOnly);
      }
    }
    if (orderCoreDates.isNotEmpty) {
      return _pickRepresentativeScheduleDate(orderCoreDates);
    }

    final detailCoreDates = <DateTime>[];
    for (final core in machine.productFilterCoresModel ?? []) {
      final dateOnly = _parseDateOnly(core.endTime);
      if (dateOnly != null) {
        detailCoreDates.add(dateOnly);
      }
    }
    if (detailCoreDates.isNotEmpty) {
      return _pickRepresentativeScheduleDate(detailCoreDates);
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

  String _formatDatetime(String? dateTimeString) {
    try {
      var dateTime = dateTimeString ?? DateTime.now().toString();
      DateTime getDateTime = DateTime.parse(dateTime);
      var output = DateFormat('dd/MM/yyyy HH:mm:ss').format(getDateTime);
      return output.toString();
    } catch (ex) {
      rethrow;
    }
  }
}
