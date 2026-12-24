import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_format_money_vietnam/flutter_format_money_vietnam.dart';
import 'package:intl/intl.dart';
import 'package:socbay/application.dart';
import 'package:socbay/blocs/staff/debt/debt_list_bloc.dart';
import 'package:socbay/data/event_bus/event_bus_event.dart';
import 'package:socbay/data/model/debt_model.dart';
import 'package:socbay/routes.dart';
import 'package:socbay/screens/staff/debt/debt_action_sheets.dart';
import 'package:socbay/utils/color_util.dart';
import 'package:socbay/widgets/my_app_bar.dart';
import 'package:url_launcher/url_launcher.dart';

class DebtListScreen extends StatefulWidget {
  const DebtListScreen({super.key});

  @override
  State<DebtListScreen> createState() => _DebtListScreenState();
}

class _DebtListScreenState extends State<DebtListScreen> {
  late DebtListBloc _bloc;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  StreamSubscription? _reloadSub;

  @override
  void initState() {
    super.initState();
    _bloc = BlocProvider.of<DebtListBloc>(context);
    _bloc.add(const DebtListLoadEvent());
    _scrollController.addListener(_onScroll);
    _reloadSub = App.instance.eventBus.on<EventBusReloadDebtsEvent>().listen((
      _,
    ) {
      if (mounted) {
        _bloc.add(const DebtListLoadEvent(isRefresh: true));
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _reloadSub?.cancel();
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _bloc.add(const DebtListLoadMoreEvent());
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        _bloc.add(DebtListSearchChangedEvent(value));
      }
    });
  }

  Future<void> _pickDateRange(DebtListLoaded state) async {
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
      final fmt = DateFormat('yyyy-MM-dd');
      _bloc.add(
        DebtListDateRangeChangedEvent(
          startDate: fmt.format(picked.start),
          endDate: fmt.format(picked.end),
        ),
      );
    }
  }

  void _clearAllFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {});
    _bloc.add(const DebtListClearFiltersEvent());
  }

  void _openDetail(DebtItem item) {
    Navigator.pushNamed(
      context,
      Routes.debtManagementDetailScreen,
      arguments: {'billType': item.billType, 'id': item.id, 'code': item.code},
    );
  }

  Future<void> _callPhone(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'\s+'), '');
    if (cleaned.isEmpty) return;
    final uri = Uri.parse('tel:$cleaned');
    try {
      await launchUrl(uri);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: MyAppBar(title: 'Quản lý công nợ'),
      body: BlocConsumer<DebtListBloc, DebtListState>(
        listener: (context, state) {
          if (state is DebtListLoaded) {
            if (state.actionSuccessMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.actionSuccessMessage!),
                  backgroundColor: ColorUtil.bangladeshGreen,
                ),
              );
            } else if (state.actionErrorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.actionErrorMessage!),
                  backgroundColor: ColorUtil.red,
                ),
              );
            }
          }
        },
        builder: (context, state) {
          if (state is DebtListLoading || state is DebtListInitial) {
            return const Center(
              child: CircularProgressIndicator(
                color: ColorUtil.bangladeshGreen,
              ),
            );
          }

          if (state is DebtListError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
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
                      onPressed: () => _bloc.add(const DebtListLoadEvent()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorUtil.bangladeshGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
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

          if (state is DebtListLoaded) {
            return Stack(
              children: [
                RefreshIndicator(
                  color: ColorUtil.bangladeshGreen,
                  onRefresh: () async {
                    _bloc.add(const DebtListLoadEvent(isRefresh: true));
                  },
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                          child: _buildSummaryHeader(state.summary),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildSearchAndDateBar(state),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 12)),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildBillTypeFilter(state),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 8)),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildOrderCategoryFilter(state),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 10)),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildStatusFilterChips(state),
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
                                        ? 'Không tìm thấy phiếu công nợ phù hợp'
                                        : 'Hiện không có công nợ nào',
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
                                        foregroundColor: const Color(
                                          0xFF2563EB,
                                        ),
                                        side: const BorderSide(
                                          color: Color(0xFF2563EB),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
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
                                return _buildDebtCard(state.items[index]);
                              }
                              return const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: ColorUtil.bangladeshGreen,
                                  ),
                                ),
                              );
                            },
                            childCount:
                                state.items.length +
                                ((state.hasMore || state.isLoadingMore)
                                    ? 1
                                    : 0),
                          ),
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 32)),
                    ],
                  ),
                ),
                if (state.isSubmittingAction)
                  Container(
                    color: Colors.black.withValues(alpha: 0.3),
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
              ],
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildSummaryHeader(DebtSummary summary) {
    return Column(
      children: [
        // Hero card: Tổng công nợ chưa thanh toán
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2563EB).withValues(alpha: 0.22),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Tổng công nợ chưa thanh toán',
                    style: TextStyle(
                      color: Color(0xFFDBEAFE),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${summary.totalCount} phiếu',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _formatMoney(summary.totalOutstandingAmount),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildSubStatCard(
                title: 'Chưa thanh toán',
                amount: _formatMoney(summary.totalUnpaidAmount),
                subtitle: '${summary.unpaidAndPartialCount} phiếu',
                icon: Icons.error_outline_rounded,
                accentColor: const Color(0xFFDC2626),
                bgColor: const Color(0xFFFEF2F2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildSubStatCard(
                title: 'Chờ xác nhận',
                amount: _formatMoney(summary.totalPendingAmount),
                subtitle: '${summary.pendingCount} phiếu',
                icon: Icons.hourglass_top_rounded,
                accentColor: const Color(0xFFD97706),
                bgColor: const Color(0xFFFFFBEB),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSubStatCard({
    required String title,
    required String amount,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: accentColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: ColorUtil.spanishGray,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.bold,
                color: accentColor,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11.5,
              color: ColorUtil.graniteGray,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndDateBar(DebtListLoaded state) {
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
                    _bloc.add(DebtListSearchChangedEvent(val));
                  },
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: ColorUtil.raisinBlack,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Tìm mã phiếu, mã đơn, tên/SĐT KH...',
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
                              _bloc.add(const DebtListSearchChangedEvent(''));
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
                  onTap: () => _bloc.add(const DebtListDateRangeChangedEvent()),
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

  Widget _buildBillTypeFilter(DebtListLoaded state) {
    final s = state.summary;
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
                _buildSmallChip(
                  label: 'Tất cả',
                  active: state.billType == 'all',
                  onTap: () =>
                      _bloc.add(const DebtListBillTypeChangedEvent('all')),
                ),
                const SizedBox(width: 6),
                _buildSmallChip(
                  label: 'Phiếu lẻ (${s.paymentCount})',
                  active: state.billType == 'payment',
                  onTap: () =>
                      _bloc.add(const DebtListBillTypeChangedEvent('payment')),
                ),
                const SizedBox(width: 6),
                _buildSmallChip(
                  label: 'Phiếu tổng (${s.batchCount})',
                  active: state.billType == 'batch',
                  onTap: () =>
                      _bloc.add(const DebtListBillTypeChangedEvent('batch')),
                ),
                const SizedBox(width: 6),
                _buildSmallChip(
                  label: 'Phiếu cọc',
                  active: state.billType == 'deposit',
                  onTap: () =>
                      _bloc.add(const DebtListBillTypeChangedEvent('deposit')),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderCategoryFilter(DebtListLoaded state) {
    return Row(
      children: [
        const Text(
          'Loại đơn:',
          style: TextStyle(
            fontSize: 12,
            color: ColorUtil.spanishGray,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildSmallChip(
                  label: 'Tất cả',
                  active: state.orderCategory == 'all',
                  onTap: () =>
                      _bloc.add(const DebtListOrderCategoryChangedEvent('all')),
                ),
                const SizedBox(width: 6),
                _buildSmallChip(
                  label: 'Đơn thuê',
                  active: state.orderCategory == 'rent',
                  onTap: () => _bloc.add(
                    const DebtListOrderCategoryChangedEvent('rent'),
                  ),
                ),
                const SizedBox(width: 6),
                _buildSmallChip(
                  label: 'Đơn dịch vụ',
                  active: state.orderCategory == 'service',
                  onTap: () => _bloc.add(
                    const DebtListOrderCategoryChangedEvent('service'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSmallChip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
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

  Widget _buildStatusFilterChips(DebtListLoaded state) {
    final s = state.summary;
    final tabs = [
      ('Tất cả', 'all', s.totalCount),
      ('Chờ xác nhận', 'pending', s.pendingCount),
      ('Chưa thanh toán', 'unpaid', s.unpaidCount),
      ('Một phần', 'partial', s.partialCount),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          for (int i = 0; i < tabs.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _bloc.add(DebtListStatusChangedEvent(tabs[i].$2)),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: state.status == tabs[i].$2
                      ? const Color(0xFF2563EB)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: state.status == tabs[i].$2
                        ? const Color(0xFF2563EB)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tabs[i].$1,
                      style: TextStyle(
                        color: state.status == tabs[i].$2
                            ? Colors.white
                            : ColorUtil.graniteGray,
                        fontWeight: state.status == tabs[i].$2
                            ? FontWeight.bold
                            : FontWeight.w500,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: state.status == tabs[i].$2
                            ? Colors.white.withValues(alpha: 0.22)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${tabs[i].$3}',
                        style: TextStyle(
                          color: state.status == tabs[i].$2
                              ? Colors.white
                              : ColorUtil.raisinBlack,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDebtCard(DebtItem item) {
    final createdAtText = _formatDateTime(item.createdAt);
    final showQuickApprove = item.canApprove;
    final showQuickSupplement =
        item.canSupplementPayment && item.statusKey != 'pending';
    final showQuickAssign = item.canShowAssignCollector;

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
        onTap: () => _openDetail(item),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Code + status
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
              const SizedBox(height: 6),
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
                  if ((item.orderCategoryLabel ?? '').isNotEmpty)
                    _buildMetaBadge(
                      label: item.orderCategoryLabel!,
                      textColor: item.isRentOrder
                          ? const Color(0xFF0F766E)
                          : const Color(0xFF1D4ED8),
                      bgColor: item.isRentOrder
                          ? const Color(0xFFF0FDFA)
                          : const Color(0xFFEFF6FF),
                    ),
                  if (item.isDepositReceipt)
                    _buildMetaBadge(
                      label: 'Đặt cọc',
                      textColor: const Color(0xFFB45309),
                      bgColor: const Color(0xFFFEF3C7),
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
              if (item.customer != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      size: 15,
                      color: ColorUtil.spanishGray,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        [
                          if ((item.customer!.name ?? '').isNotEmpty)
                            item.customer!.name!,
                          if ((item.customer!.phone ?? '').isNotEmpty)
                            item.customer!.phone!,
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: ColorUtil.raisinBlack,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if ((item.customer!.phone ?? '').isNotEmpty)
                      InkWell(
                        onTap: () => _callPhone(item.customer!.phone!),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.call_rounded,
                            size: 15,
                            color: Color(0xFF16A34A),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 4),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  if ((item.sale?.name ?? '').isNotEmpty)
                    Text(
                      'Sale: ${item.sale!.name}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: ColorUtil.spanishGray,
                      ),
                    ),
                  if (item.hasCollectorKtv)
                    Text(
                      'KTV thu hộ: ${item.collectorKtv!.name ?? ''}${(item.collectorKtv!.phone ?? '').isNotEmpty ? ' (${item.collectorKtv!.phone})' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF0369A1),
                        fontWeight: FontWeight.w500,
                      ),
                    )
                  else
                    const Text(
                      'Chưa gán KTV thu hộ',
                      style: TextStyle(
                        fontSize: 12,
                        color: ColorUtil.spanishGray,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                ],
              ),
              if (createdAtText.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Tạo lúc: $createdAtText',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: ColorUtil.spanishGray,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              const Divider(color: Color(0xFFF1F5F9), height: 1),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildAmountCol('Tổng tiền', _formatMoney(item.amount)),
                  _buildAmountCol(
                    'Đã trả',
                    _formatMoney(item.paidAmount),
                    color: const Color(0xFF16A34A),
                  ),
                  _buildAmountCol(
                    'Còn lại',
                    _formatMoney(item.remainingAmount),
                    color: item.remainingAmount > 0
                        ? const Color(0xFFDC2626)
                        : Colors.grey,
                  ),
                ],
              ),
              if (showQuickApprove ||
                  showQuickSupplement ||
                  showQuickAssign) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (showQuickAssign)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            showAssignCollectorSheet(
                              context,
                              code: item.code,
                              currentCollector: item.collectorKtv,
                              onConfirm: (ktvId, notes) {
                                _bloc.add(
                                  DebtListAssignCollectorEvent(
                                    billType: item.billType,
                                    id: item.id,
                                    collectorKtvId: ktvId,
                                    notes: notes,
                                  ),
                                );
                              },
                            );
                          },
                          icon: const Icon(
                            Icons.person_add_alt_1_outlined,
                            size: 15,
                          ),
                          label: Text(
                            item.hasCollectorKtv ? 'Đổi KTV' : 'Gán KTV',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF0369A1),
                            side: const BorderSide(color: Color(0xFF0369A1)),
                            padding: const EdgeInsets.symmetric(
                              vertical: 9,
                              horizontal: 6,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    if (showQuickAssign &&
                        (showQuickApprove || showQuickSupplement))
                      const SizedBox(width: 8),
                    if (showQuickApprove)
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            showApproveDebtSheet(
                              context,
                              code: item.code,
                              remainingAmount: item.remainingAmount > 0
                                  ? item.remainingAmount
                                  : item.amount,
                              existingProofImages: item.proofImages,
                              onConfirm: (notes) {
                                _bloc.add(
                                  DebtListQuickApproveEvent(
                                    billType: item.billType,
                                    id: item.id,
                                    notes: notes,
                                  ),
                                );
                              },
                            );
                          },
                          icon: const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'Duyệt',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ColorUtil.bangladeshGreen,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    if (showQuickApprove && showQuickSupplement)
                      const SizedBox(width: 8),
                    if (showQuickSupplement)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            showSupplementPaymentSheet(
                              context,
                              code: item.code,
                              remainingAmount: item.remainingAmount > 0
                                  ? item.remainingAmount
                                  : item.amount,
                              onConfirm:
                                  (amount, method, approveNow, notes, files) {
                                    _bloc.add(
                                      DebtListQuickSupplementEvent(
                                        billType: item.billType,
                                        id: item.id,
                                        amount: amount,
                                        method: method,
                                        approveImmediately: approveNow,
                                        notes: notes,
                                        proofImages: files,
                                      ),
                                    );
                                  },
                            );
                          },
                          icon: const Icon(Icons.add_card_rounded, size: 16),
                          label: const Text(
                            'Bổ sung TT',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF2563EB),
                            side: const BorderSide(color: Color(0xFF2563EB)),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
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

  String _formatMoney(double value) => value.round().toVND();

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
}
