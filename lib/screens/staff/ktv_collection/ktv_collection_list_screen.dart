import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:socbay/application.dart';
import 'package:socbay/blocs/staff/ktv_collection/ktv_collection_list_bloc.dart';
import 'package:socbay/blocs/staff/ktv_collection/ktv_collection_list_event.dart';
import 'package:socbay/blocs/staff/ktv_collection/ktv_collection_list_state.dart';
import 'package:socbay/data/event_bus/event_bus_event.dart';
import 'package:socbay/data/model/ktv_collection_model.dart';
import 'package:socbay/routes.dart';
import 'package:socbay/utils/color_util.dart';
import 'package:socbay/utils/number_format_utils.dart';
import 'package:socbay/widgets/my_app_bar.dart';

class KtvCollectionListScreen extends StatefulWidget {
  const KtvCollectionListScreen({super.key});

  @override
  State<KtvCollectionListScreen> createState() =>
      _KtvCollectionListScreenState();
}

class _KtvCollectionListScreenState extends State<KtvCollectionListScreen>
    with SingleTickerProviderStateMixin {
  static const List<String> _tabKeys = [
    'pending_collect',
    'waiting_approve',
    'completed',
  ];

  late KtvCollectionListBloc _bloc;
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;
  StreamSubscription? _reloadSub;

  @override
  void initState() {
    super.initState();
    _bloc = BlocProvider.of<KtvCollectionListBloc>(context);
    _tabController = TabController(length: _tabKeys.length, vsync: this);
    _tabController.addListener(_onTabChanged);
    _scrollController.addListener(_onScroll);
    _reloadSub = App.instance.eventBus
        .on<EventBusReloadKtvCollectionsEvent>()
        .listen((_) {
          if (mounted) {
            _bloc.add(KtvCollectionListRefreshEvent());
          }
        });
    _bloc.add(KtvCollectionListStartedEvent());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _reloadSub?.cancel();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    final selectedTab = _tabKeys[_tabController.index];
    if (_bloc.currentTab != selectedTab) {
      _bloc.add(KtvCollectionListTabChangedEvent(selectedTab));
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) {
        _bloc.add(KtvCollectionListSearchChangedEvent(value));
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      _bloc.add(KtvCollectionListLoadMoreEvent());
    }
  }

  void _openDetail(KtvCollectionBillItem item) async {
    final result = await Navigator.pushNamed(
      context,
      Routes.ktvCollectionDetailScreen,
      arguments: {'billType': item.billType, 'id': item.id, 'code': item.code},
    );
    if (!mounted) return;
    if (result is Map && result['confirmed'] == true) {
      final newStatus = result['app_status']?.toString();
      if (newStatus == 'completed') {
        _tabController.animateTo(2);
        _bloc.add(KtvCollectionListTabChangedEvent('completed'));
      } else if (newStatus == 'waiting_approve') {
        _tabController.animateTo(1);
        _bloc.add(KtvCollectionListTabChangedEvent('waiting_approve'));
      } else {
        _bloc.add(KtvCollectionListRefreshEvent());
      }
    }
  }

  void _openWallet() {
    Navigator.pushNamed(context, Routes.ktvWalletScreen).then((_) {
      if (mounted) {
        _bloc.add(KtvCollectionListRefreshEvent());
      }
    });
  }

  String _formatDateTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    try {
      final dt = DateTime.parse(raw).toLocal();
      return DateFormat('dd/MM/yyyy HH:mm').format(dt);
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<KtvCollectionListBloc, KtvCollectionListState>(
      listener: (context, state) {
        if (state is KtvCollectionListLoadedState &&
            state.loadMoreError != null &&
            state.loadMoreError!.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.loadMoreError!),
              backgroundColor: ColorUtil.red,
            ),
          );
        }
      },
      builder: (context, state) {
        final summary = _bloc.summary;
        final walletBalance = _bloc.walletBalance;

        return Scaffold(
          backgroundColor: const Color(0xFFF6F8FB),
          appBar: MyAppBar(
            title: 'Thu tiền hộ',
            centerTitle: true,
            isBackNavigation: true,
            actionWidgets: [
              IconButton(
                tooltip: 'Ví KTV',
                onPressed: _openWallet,
                icon: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              _buildSummaryHeader(summary, walletBalance),
              _buildSearchBar(),
              _buildTabBar(summary),
              Expanded(child: _buildBody(state)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryHeader(
    KtvCollectionSummary summary,
    double? walletBalance,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ColorUtil.bangladeshGreen,
            ColorUtil.bangladeshGreen.withValues(alpha: 0.88),
            const Color(0xFF8A4E03),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: ColorUtil.bangladeshGreen.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TỔNG TIỀN CẦN THU',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      NumberFormatUtil.parseToVND(summary.pendingAmount),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      '${summary.pendingCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Text(
                      'Bill cần thu',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 10),
          InkWell(
            onTap: _openWallet,
            borderRadius: BorderRadius.circular(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      walletBalance != null
                          ? 'Ví KTV: ${NumberFormatUtil.parseToVND(walletBalance)}'
                          : 'Kiểm tra số dư Ví KTV',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const Row(
                  children: [
                    Text(
                      'Xem ví',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right, color: Colors.white, size: 18),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Tìm mã phiếu, tên KH, SĐT, mã đơn...',
          hintStyle: const TextStyle(
            fontSize: 13,
            color: ColorUtil.spanishGray,
          ),
          prefixIcon: const Icon(
            Icons.search,
            color: ColorUtil.graniteGray,
            size: 20,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.close,
                    size: 18,
                    color: ColorUtil.graniteGray,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged('');
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: ColorUtil.bangladeshGreen,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar(KtvCollectionSummary summary) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: TabBar(
        controller: _tabController,
        labelColor: ColorUtil.bangladeshGreen,
        unselectedLabelColor: ColorUtil.graniteGray,
        indicatorColor: ColorUtil.bangladeshGreen,
        indicatorWeight: 2.5,
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        unselectedLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        tabs: [
          _buildTabItem('Cần thu', summary.pendingCount, ColorUtil.red),
          _buildTabItem(
            'Chờ duyệt',
            summary.waitingApproveCount,
            Colors.orange.shade700,
          ),
          _buildTabItem('Hoàn tất', summary.completedCount, ColorUtil.bangladeshGreen),
        ],
      ),
    );
  }

  Widget _buildTabItem(String label, int count, Color badgeColor) {
    return Tab(
      height: 44,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          if (count > 0) ...[
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: badgeColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBody(KtvCollectionListState state) {
    if (state is KtvCollectionListLoadingState && _bloc.items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(ColorUtil.bangladeshGreen),
        ),
      );
    }

    if (state is KtvCollectionListFailureState && _bloc.items.isEmpty) {
      return _buildErrorState(state.message, state.statusCode);
    }

    final items = _bloc.items;
    final isLoadingMore =
        state is KtvCollectionListLoadedState && state.isLoadingMore;

    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async {
          _bloc.add(KtvCollectionListRefreshEvent());
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [_buildEmptyState()],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        _bloc.add(KtvCollectionListRefreshEvent());
      },
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: items.length + (isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      ColorUtil.bangladeshGreen,
                    ),
                  ),
                ),
              ),
            );
          }
          return _buildBillCard(items[index]);
        },
      ),
    );
  }

  Widget _buildBillCard(KtvCollectionBillItem item) {
    final customer = item.customer;
    final statusStyle = _resolveStatusStyle(item.appStatus);
    final createdText = _formatDateTime(item.createdAt);

    return GestureDetector(
      onTap: () => _openDetail(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top badges row: Bill type + Deposit + App Status
            Row(
              children: [
                _buildTypeBadge(item),
                if (!item.isBatch && item.isDeposit) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Đặt cọc',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.purple.shade700,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusStyle.bgColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    item.appStatusLabel.isNotEmpty
                        ? item.appStatusLabel
                        : statusStyle.fallbackLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusStyle.textColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Code & Title
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (item.code.isNotEmpty)
                        Text(
                          item.code,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: ColorUtil.primary,
                          ),
                        ),
                      if (item.title.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: ColorUtil.graniteGray,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Cần thu',
                      style: TextStyle(
                        fontSize: 11,
                        color: ColorUtil.spanishGray,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      NumberFormatUtil.parseToVND(item.collectAmount),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: ColorUtil.bangladeshGreen,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Divider(color: Colors.grey.shade100, height: 1),
            const SizedBox(height: 10),

            // Customer info
            if (customer != null &&
                (customer.name.isNotEmpty || customer.phone.isNotEmpty)) ...[
              Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 16,
                    color: ColorUtil.graniteGray,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      [
                        if (customer.name.isNotEmpty) customer.name,
                        if (customer.phone.isNotEmpty) customer.phone,
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ColorUtil.raisinBlack,
                      ),
                    ),
                  ),
                ],
              ),
              if (customer.address.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: ColorUtil.spanishGray,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        customer.address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: ColorUtil.graniteGray,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],

            // Footer: Created date + collection method / wallet credited
            const SizedBox(height: 8),
            Row(
              children: [
                if (createdText.isNotEmpty) ...[
                  const Icon(
                    Icons.access_time,
                    size: 13,
                    color: ColorUtil.spanishGray,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    createdText,
                    style: const TextStyle(
                      fontSize: 11,
                      color: ColorUtil.spanishGray,
                    ),
                  ),
                ],
                const Spacer(),
                if (item.isWalletCredited)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.account_balance_wallet,
                          size: 11,
                          color: ColorUtil.bangladeshGreen,
                        ),
                        SizedBox(width: 3),
                        Text(
                          'Đã cộng ví',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: ColorUtil.bangladeshGreen,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (item.ktvCollectionMethod != null)
                  Text(
                    item.ktvCollectionMethod == 0 ? 'Tiền mặt' : 'Chuyển khoản',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: ColorUtil.graniteGray,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeBadge(KtvCollectionBillItem item) {
    if (item.isBatch) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.indigo.shade50,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.indigo.shade100),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.layers_outlined,
              size: 12,
              color: Colors.indigo.shade700,
            ),
            const SizedBox(width: 4),
            Text(
              'Bill tổng (${item.paymentCount} phiếu)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.indigo.shade700,
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.teal.shade50,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.teal.shade100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 12,
            color: Colors.teal.shade700,
          ),
          const SizedBox(width: 4),
          Text(
            'Bill lẻ',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.teal.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    String message = 'Không có phiếu thu nào.';
    if (_bloc.currentSearch.isNotEmpty) {
      message = 'Không tìm thấy phiếu thu khớp với "${_bloc.currentSearch}".';
    } else if (_bloc.currentTab == 'pending_collect') {
      message = 'Bạn không có bill nào cần thu tiền hộ.';
    } else if (_bloc.currentTab == 'waiting_approve') {
      message = 'Không có phiếu thu nào đang chờ kế toán duyệt.';
    } else if (_bloc.currentTab == 'completed') {
      message = 'Chưa có phiếu thu nào hoàn tất.';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 72),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: ColorUtil.graniteGray,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message, int? statusCode) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              statusCode == 403 ? Icons.lock_outline : Icons.error_outline,
              size: 56,
              color: ColorUtil.red,
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: ColorUtil.raisinBlack,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                _bloc.add(KtvCollectionListRefreshEvent());
              },
              icon: const Icon(Icons.refresh, color: Colors.white, size: 18),
              label: const Text(
                'Thử lại',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorUtil.bangladeshGreen,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  _StatusBadgeStyle _resolveStatusStyle(String appStatus) {
    switch (appStatus) {
      case 'pending_collect':
        return _StatusBadgeStyle(
          bgColor: Colors.orange.shade50,
          textColor: Colors.orange.shade800,
          fallbackLabel: 'Cần thu',
        );
      case 'waiting_approve':
        return _StatusBadgeStyle(
          bgColor: Colors.blue.shade50,
          textColor: Colors.blue.shade800,
          fallbackLabel: 'Chờ duyệt',
        );
      case 'completed':
        return _StatusBadgeStyle(
          bgColor: Colors.green.shade50,
          textColor: ColorUtil.bangladeshGreen,
          fallbackLabel: 'Hoàn tất',
        );
      default:
        return _StatusBadgeStyle(
          bgColor: Colors.grey.shade100,
          textColor: ColorUtil.graniteGray,
          fallbackLabel: appStatus,
        );
    }
  }
}

class _StatusBadgeStyle {
  final Color bgColor;
  final Color textColor;
  final String fallbackLabel;

  const _StatusBadgeStyle({
    required this.bgColor,
    required this.textColor,
    required this.fallbackLabel,
  });
}
