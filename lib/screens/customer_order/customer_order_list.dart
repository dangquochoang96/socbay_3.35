import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_format_money_vietnam/flutter_format_money_vietnam.dart';
import 'package:intl/intl.dart';
import 'package:socbay/application.dart';
import 'package:socbay/blocs/customer_order/customer_order_payment_bloc.dart';
import 'package:socbay/blocs/customer_order/customer_order_payment_event.dart';
import 'package:socbay/blocs/customer_order/customer_order_payment_state.dart';
import 'package:socbay/data/event_bus/event_bus_event.dart';
import 'package:socbay/data/model/receipt_model.dart';
import 'package:socbay/routes.dart';
import 'package:socbay/utils/color_util.dart';
import 'package:socbay/widgets/my_app_bar.dart';

class CustomerOrderListScreen extends StatefulWidget {
  final int? customerId;

  const CustomerOrderListScreen({super.key, this.customerId});

  @override
  State<CustomerOrderListScreen> createState() =>
      _CustomerOrderListScreenState();
}

class _CustomerOrderListScreenState extends State<CustomerOrderListScreen> {
  late CustomerOrderPaymentBloc _bloc;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  StreamSubscription? _eventBusSubscription;

  @override
  void initState() {
    super.initState();
    _bloc = BlocProvider.of<CustomerOrderPaymentBloc>(context);
    _bloc.add(CustomerOrderPaymentStartEvent(customerId: widget.customerId));

    _scrollController.addListener(_onScroll);

    _eventBusSubscription = App.instance.eventBus
        .on<EventBusReloadOrderPaymentsEvent>()
        .listen((_) {
          if (mounted) {
            _bloc.add(const CustomerOrderPaymentStartEvent(isRefresh: true));
          }
        });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _eventBusSubscription?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _bloc.add(const CustomerOrderPaymentLoadMoreEvent());
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) {
        _bloc.add(CustomerOrderPaymentSearchChangedEvent(value));
      }
    });
  }

  Future<void> _pickDateRange(CustomerOrderPaymentLoaded state) async {
    final now = DateTime.now();
    DateTimeRange? initialRange;
    if (state.startDate != null && state.endDate != null) {
      final start = DateTime.tryParse(state.startDate!);
      final end = DateTime.tryParse(state.endDate!);
      if (start != null && end != null && !end.isBefore(start)) {
        initialRange = DateTimeRange(start: start, end: end);
      }
    }

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2, 12, 31),
      initialDateRange: initialRange,
      helpText: 'Chọn khoảng thời gian',
      cancelText: 'Hủy',
      confirmText: 'Áp dụng',
      saveText: 'Áp dụng',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2563EB),
              onPrimary: Colors.white,
              onSurface: ColorUtil.raisinBlack,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked != null && mounted) {
      final formatter = DateFormat('yyyy-MM-dd');
      _bloc.add(
        CustomerOrderPaymentDateRangeChangedEvent(
          startDate: formatter.format(picked.start),
          endDate: formatter.format(picked.end),
        ),
      );
    }
  }

  void _clearDateRange() {
    _bloc.add(const CustomerOrderPaymentDateRangeChangedEvent());
  }

  void _clearAllFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {});
    _bloc.add(const CustomerOrderPaymentClearFiltersEvent());
  }

  void _openReceiptDetail(ReceiptItem item) {
    Navigator.pushNamed(
      context,
      Routes.receiptDetailScreen,
      arguments: {'billType': item.billType, 'id': item.id, 'code': item.code},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: MyAppBar(title: 'Quản lý công nợ & Thanh toán'),
      body: BlocBuilder<CustomerOrderPaymentBloc, CustomerOrderPaymentState>(
        builder: (context, state) {
          if (state is CustomerOrderPaymentLoading ||
              state is CustomerOrderPaymentInitial) {
            return const Center(
              child: CircularProgressIndicator(color: ColorUtil.bangladeshGreen),
            );
          }

          if (state is CustomerOrderPaymentError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: ColorUtil.red,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: ColorUtil.raisinBlack,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        _bloc.add(const CustomerOrderPaymentStartEvent());
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorUtil.bangladeshGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Thử lại',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is CustomerOrderPaymentLoaded) {
            return RefreshIndicator(
              color: ColorUtil.bangladeshGreen,
              onRefresh: () async {
                _bloc.add(
                  const CustomerOrderPaymentStartEvent(isRefresh: true),
                );
              },
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // Summary statistics
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      child: _buildStatisticsGrid(state.summary),
                    ),
                  ),

                  // Search & date range filter
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _buildSearchAndDateBar(state),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 12)),

                  // Bill type filter
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _buildBillTypeFilter(state.billType),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 10)),

                  // Status tabs/chips with counts
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _buildStatusFilterTabs(state),
                    ),
                  ),

                  if (state.isFiltering)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: LinearProgressIndicator(
                          minHeight: 2.5,
                          color: Color(0xFF2563EB),
                          backgroundColor: Color(0xFFE2E8F0),
                        ),
                      ),
                    ),

                  const SliverToBoxAdapter(child: SizedBox(height: 12)),

                  // Receipts list
                  if (state.items.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                state.hasActiveFilters
                                    ? 'Không tìm thấy phiếu thu phù hợp'
                                    : 'Chưa có phiếu thu nào',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (state.hasActiveFilters) ...[
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: _clearAllFilters,
                                  icon: const Icon(
                                    Icons.filter_alt_off_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Xóa bộ lọc'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF2563EB),
                                    side: const BorderSide(
                                      color: Color(0xFF2563EB),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          if (index < state.items.length) {
                            return _buildReceiptCard(state.items[index]);
                          }
                          return const Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: ColorUtil.bangladeshGreen,
                              ),
                            ),
                          );
                        },
                        childCount:
                            state.items.length +
                            ((state.hasMore || state.isLoadingMore) ? 1 : 0),
                      ),
                    ),

                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildStatisticsGrid(ReceiptSummary summary) {
    final legacyNote = summary.legacyCompletedOrdersCount > 0
        ? 'Gồm ${summary.legacyCompletedOrdersCount} đơn cũ'
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Tổng quan công nợ',
              style: TextStyle(
                color: ColorUtil.raisinBlack,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${summary.totalReceipts} phiếu thu',
                style: const TextStyle(
                  color: Color(0xFF2563EB),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.48,
          children: [
            _buildStatCard(
              title: 'Tổng tiền',
              value: _formatMoney(summary.totalAmount),
              icon: Icons.account_balance_wallet_outlined,
              color: const Color(0xFF7C3AED),
              bgColor: const Color(0xFFF5F3FF),
            ),
            _buildStatCard(
              title: 'Đã thanh toán',
              value: _formatMoney(summary.totalPaidAmount),
              subtitle: legacyNote,
              icon: Icons.check_circle_outline_rounded,
              color: const Color(0xFF16A34A),
              bgColor: const Color(0xFFF0FDF4),
              textColor: const Color(0xFF15803D),
            ),
            _buildStatCard(
              title: 'Còn nợ',
              value: _formatMoney(summary.totalUnpaidAmount),
              icon: Icons.error_outline_rounded,
              color: summary.totalUnpaidAmount > 0
                  ? ColorUtil.red
                  : const Color(0xFF64748B),
              bgColor: summary.totalUnpaidAmount > 0
                  ? const Color(0xFFFEF2F2)
                  : const Color(0xFFF8FAFC),
              textColor: summary.totalUnpaidAmount > 0 ? ColorUtil.red : null,
            ),
            _buildStatCard(
              title: 'Chờ xác nhận',
              value: _formatMoney(summary.totalPendingAmount),
              icon: Icons.hourglass_top_rounded,
              color: summary.totalPendingAmount > 0
                  ? const Color(0xFFD97706)
                  : const Color(0xFF64748B),
              bgColor: summary.totalPendingAmount > 0
                  ? const Color(0xFFFFFBEB)
                  : const Color(0xFFF8FAFC),
              textColor: summary.totalPendingAmount > 0
                  ? const Color(0xFFB45309)
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildMaintenanceCountCard(summary.totalReplacementMaintenanceCount),
      ],
    );
  }

  Widget _buildMaintenanceCountCard(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDFA),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.build_circle_outlined,
              color: Color(0xFF0F766E),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tổng số lần bảo dưỡng',
                  style: TextStyle(
                    color: ColorUtil.raisinBlack,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Số lần thay lõi & bảo dưỡng đã thực hiện',
                  style: TextStyle(
                    color: ColorUtil.spanishGray,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDFA),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF99F6E4)),
            ),
            child: Text(
              '$count lần',
              style: const TextStyle(
                color: Color(0xFF0F766E),
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    String? subtitle,
    required IconData icon,
    required Color color,
    required Color bgColor,
    Color? textColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ColorUtil.spanishGray,
                    fontSize: 12,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    color: textColor ?? ColorUtil.raisinBlack,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ColorUtil.spanishGray,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndDateBar(CustomerOrderPaymentLoaded state) {
    final hasDateRange =
        (state.startDate ?? '').isNotEmpty && (state.endDate ?? '').isNotEmpty;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (val) {
                    _searchDebounce?.cancel();
                    _bloc.add(CustomerOrderPaymentSearchChangedEvent(val));
                  },
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: ColorUtil.raisinBlack,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Tìm mã phiếu, mã đơn, nội dung CK...',
                    hintStyle: const TextStyle(
                      color: ColorUtil.spanishGray,
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: ColorUtil.spanishGray,
                      size: 20,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: ColorUtil.spanishGray,
                            ),
                            onPressed: () {
                              _searchDebounce?.cancel();
                              _searchController.clear();
                              setState(() {});
                              _bloc.add(
                                const CustomerOrderPaymentSearchChangedEvent(
                                  '',
                                ),
                              );
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => _pickDateRange(state),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: hasDateRange ? const Color(0xFFEFF6FF) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: hasDateRange
                        ? const Color(0xFF2563EB)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.date_range_rounded,
                      size: 18,
                      color: hasDateRange
                          ? const Color(0xFF2563EB)
                          : ColorUtil.graniteGray,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Ngày',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: hasDateRange
                            ? const Color(0xFF2563EB)
                            : ColorUtil.graniteGray,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (hasDateRange) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  size: 14,
                  color: Color(0xFF2563EB),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Khoảng ngày: ${_formatDateOnly(state.startDate)} → ${_formatDateOnly(state.endDate)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF1D4ED8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _clearDateRange,
                  child: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBillTypeFilter(String currentBillType) {
    return Row(
      children: [
        const Text(
          'Loại phiếu:',
          style: TextStyle(
            fontSize: 12,
            color: ColorUtil.spanishGray,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildBillTypeChip(
                  label: 'Tất cả',
                  value: 'all',
                  active: currentBillType == 'all',
                ),
                const SizedBox(width: 6),
                _buildBillTypeChip(
                  label: 'Phiếu lẻ',
                  value: 'payment',
                  active: currentBillType == 'payment',
                ),
                const SizedBox(width: 6),
                _buildBillTypeChip(
                  label: 'Phiếu tổng',
                  value: 'batch',
                  active: currentBillType == 'batch',
                ),
                const SizedBox(width: 6),
                _buildBillTypeChip(
                  label: 'Phiếu cọc',
                  value: 'deposit',
                  active: currentBillType == 'deposit',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBillTypeChip({
    required String label,
    required String value,
    required bool active,
  }) {
    return GestureDetector(
      onTap: () => _bloc.add(CustomerOrderPaymentBillTypeChangedEvent(value)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF0F172A) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : ColorUtil.graniteGray,
            fontSize: 12,
            fontWeight: active ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusFilterTabs(CustomerOrderPaymentLoaded state) {
    final summary = state.summary;
    final tabs = [
      ('Tất cả', 'all', summary.totalReceipts),
      ('Chưa thanh toán', 'unpaid', summary.unpaidCount),
      ('Thanh toán một phần', 'partial', summary.partialCount),
      ('Chờ xác nhận', 'pending', summary.pendingCount),
      ('Đã thanh toán', 'paid', summary.paidCount),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          for (int i = 0; i < tabs.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _buildStatusChip(
              label: tabs[i].$1,
              value: tabs[i].$2,
              count: tabs[i].$3,
              active: state.status == tabs[i].$2,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusChip({
    required String label,
    required String value,
    required int count,
    required bool active,
  }) {
    return GestureDetector(
      onTap: () => _bloc.add(CustomerOrderPaymentStatusChangedEvent(value)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF2563EB) : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: active ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : ColorUtil.graniteGray,
                fontWeight: active ? FontWeight.bold : FontWeight.w500,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: active
                    ? Colors.white.withValues(alpha: 0.22)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: active ? Colors.white : ColorUtil.raisinBlack,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptCard(ReceiptItem item) {
    final periodText = _formatPeriod(item.periodStart, item.periodEnd);
    final createdAtText = _formatDateTime(item.createdAt);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openReceiptDetail(item),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Code & Status badge
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      item.code,
                      style: const TextStyle(
                        color: ColorUtil.raisinBlack,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildStatusBadge(item.statusKey, item.statusLabel),
                ],
              ),
              const SizedBox(height: 8),

              // Type badges (Phiếu tổng / Phiếu lẻ / Đặt cọc)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (item.isBatch)
                    _buildMetaBadge(
                      label: 'Phiếu tổng (${item.paymentCount} phiếu)',
                      textColor: const Color(0xFF6D28D9),
                      bgColor: const Color(0xFFF5F3FF),
                      icon: Icons.layers_outlined,
                    )
                  else
                    _buildMetaBadge(
                      label: 'Phiếu lẻ',
                      textColor: const Color(0xFF0369A1),
                      bgColor: const Color(0xFFF0F9FF),
                      icon: Icons.receipt_outlined,
                    ),
                  if (item.isDeposit ||
                      item.code.trim().toUpperCase().startsWith('COC'))
                    _buildMetaBadge(
                      label: 'Đặt cọc',
                      textColor: const Color(0xFFB45309),
                      bgColor: const Color(0xFFFEF3C7),
                      icon: Icons.savings_outlined,
                    ),
                  if (item.orderId != null)
                    _buildMetaBadge(
                      label: 'Đơn #${item.orderId}',
                      textColor: const Color(0xFF475569),
                      bgColor: const Color(0xFFF1F5F9),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // Title
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF334155),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),

              // Period & method & created_at
              if (periodText.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_outlined,
                      size: 14,
                      color: ColorUtil.spanishGray,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'Kỳ thuê: $periodText',
                        style: const TextStyle(
                          color: ColorUtil.graniteGray,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  if ((item.methodLabel ?? '').isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.payments_outlined,
                          size: 14,
                          color: ColorUtil.spanishGray,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item.methodLabel!,
                          style: const TextStyle(
                            color: ColorUtil.spanishGray,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  if (createdAtText.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: ColorUtil.spanishGray,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          createdAtText,
                          style: const TextStyle(
                            color: ColorUtil.spanishGray,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                ],
              ),

              const SizedBox(height: 12),
              const Divider(color: Color(0xFFF1F5F9), height: 1),
              const SizedBox(height: 12),

              // Amounts row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildAmountCol('Số tiền', _formatMoney(item.amount)),
                  _buildAmountCol(
                    'Đã trả',
                    _formatMoney(item.paidAmount),
                    color: const Color(0xFF16A34A),
                  ),
                  if (item.remainingAmount > 0)
                    _buildAmountCol(
                      'Còn lại',
                      _formatMoney(item.remainingAmount),
                      color: ColorUtil.red,
                    )
                  else
                    _buildAmountCol(
                      'Còn lại',
                      _formatMoney(0),
                      color: Colors.grey,
                    ),
                ],
              ),

              const SizedBox(height: 10),
              const Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Xem chi tiết',
                    style: TextStyle(
                      color: Color(0xFF2563EB),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: Color(0xFF2563EB),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetaBadge({
    required String label,
    required Color textColor,
    required Color bgColor,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String statusKey, String statusLabel) {
    final colors = _statusColors(statusKey);
    final label = statusLabel.isNotEmpty
        ? statusLabel
        : _fallbackStatusLabel(statusKey);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.$2,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colors.$1,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  (Color, Color) _statusColors(String statusKey) {
    switch (statusKey) {
      case 'paid':
        return (const Color(0xFF15803D), const Color(0xFFDCFCE7));
      case 'pending':
        return (const Color(0xFFB45309), const Color(0xFFFEF3C7));
      case 'partial':
        return (const Color(0xFF1D4ED8), const Color(0xFFDBEAFE));
      case 'cancelled':
        return (const Color(0xFF475569), const Color(0xFFE2E8F0));
      case 'unpaid':
      default:
        return (const Color(0xFFB91C1C), const Color(0xFFFEE2E2));
    }
  }

  String _fallbackStatusLabel(String statusKey) {
    switch (statusKey) {
      case 'paid':
        return 'Đã thanh toán';
      case 'pending':
        return 'Chờ xác nhận';
      case 'partial':
        return 'Thanh toán một phần';
      case 'cancelled':
        return 'Đã hủy';
      case 'unpaid':
      default:
        return 'Chưa thanh toán';
    }
  }

  Widget _buildAmountCol(String title, String amount, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(color: ColorUtil.spanishGray, fontSize: 11),
        ),
        const SizedBox(height: 3),
        Text(
          amount,
          style: TextStyle(
            color: color ?? ColorUtil.raisinBlack,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  String _formatMoney(double value) {
    return value.round().toVND();
  }

  String _formatDateOnly(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return DateFormat('dd/MM/yyyy').format(parsed);
  }

  String _formatDateTime(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return DateFormat('dd/MM/yyyy HH:mm').format(parsed);
  }

  String _formatPeriod(String? start, String? end) {
    final s = _formatDateOnly(start);
    final e = _formatDateOnly(end);
    if (s.isNotEmpty && e.isNotEmpty) return '$s → $e';
    if (s.isNotEmpty) return s;
    if (e.isNotEmpty) return e;
    return '';
  }
}
