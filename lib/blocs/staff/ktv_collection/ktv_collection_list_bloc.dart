import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:socbay/data/model/ktv_collection_model.dart';
import 'package:socbay/data/repository/auth/api_repository.dart';

import 'ktv_collection_list_event.dart';
import 'ktv_collection_list_state.dart';

class KtvCollectionListBloc
    extends Bloc<KtvCollectionListEvent, KtvCollectionListState> {
  final ApiRepository apiRepository;

  String currentTab = 'pending_collect';
  String currentSearch = '';
  KtvCollectionSummary summary = const KtvCollectionSummary();
  List<KtvCollectionBillItem> items = [];
  KtvCollectionMeta meta = const KtvCollectionMeta();
  double? walletBalance;
  bool isLoadingMore = false;

  KtvCollectionListBloc({required this.apiRepository})
      : super(KtvCollectionListInitialState()) {
    on<KtvCollectionListStartedEvent>(_onStarted);
    on<KtvCollectionListRefreshEvent>(_onRefresh);
    on<KtvCollectionListTabChangedEvent>(_onTabChanged);
    on<KtvCollectionListSearchChangedEvent>(_onSearchChanged);
    on<KtvCollectionListLoadMoreEvent>(_onLoadMore);
  }

  Future<void> _fetchWalletBalanceSilently() async {
    try {
      final walletRes = await apiRepository.getKtvWalletOverview(
        page: 1,
        perPage: 1,
      );
      if (walletRes.status == HttpStatus.ok && walletRes.data != null) {
        walletBalance = walletRes.data!.balance;
      }
    } catch (_) {}
  }

  Future<void> _fetchFirstPage(
    Emitter<KtvCollectionListState> emit, {
    bool showLoading = true,
    bool refreshWallet = false,
  }) async {
    if (showLoading) {
      emit(KtvCollectionListLoadingState());
    }

    if (refreshWallet) {
      await Future.wait([
        _fetchWalletBalanceSilently(),
        _loadPage(emit, page: 1, append: false),
      ]);
      // Re-emit with latest wallet balance if loaded
      if (state is KtvCollectionListLoadedState) {
        emit(
          KtvCollectionListLoadedState(
            summary: summary,
            items: List.unmodifiable(items),
            meta: meta,
            isLoadingMore: false,
            walletBalance: walletBalance,
          ),
        );
      }
    } else {
      await _loadPage(emit, page: 1, append: false);
    }
  }

  Future<void> _loadPage(
    Emitter<KtvCollectionListState> emit, {
    required int page,
    required bool append,
  }) async {
    final res = await apiRepository.getKtvCollections(
      tab: currentTab,
      search: currentSearch,
      page: page,
      perPage: 20,
    );

    if (res.status == HttpStatus.ok && res.data != null) {
      final data = res.data!;
      summary = data.summary;
      meta = data.meta;
      if (append) {
        items = [...items, ...data.items];
      } else {
        items = List<KtvCollectionBillItem>.from(data.items);
      }
      isLoadingMore = false;
      emit(
        KtvCollectionListLoadedState(
          summary: summary,
          items: List.unmodifiable(items),
          meta: meta,
          isLoadingMore: false,
          walletBalance: walletBalance,
        ),
      );
    } else {
      isLoadingMore = false;
      final errorMsg =
          res.message ?? 'Không thể tải danh sách thu tiền hộ.';
      if (append) {
        emit(
          KtvCollectionListLoadedState(
            summary: summary,
            items: List.unmodifiable(items),
            meta: meta,
            isLoadingMore: false,
            walletBalance: walletBalance,
            loadMoreError: errorMsg,
          ),
        );
      } else {
        emit(
          KtvCollectionListFailureState(
            errorMsg,
            statusCode: res.status,
          ),
        );
      }
    }
  }

  FutureOr<void> _onStarted(
    KtvCollectionListStartedEvent event,
    Emitter<KtvCollectionListState> emit,
  ) async {
    await _fetchFirstPage(emit, showLoading: true, refreshWallet: true);
  }

  FutureOr<void> _onRefresh(
    KtvCollectionListRefreshEvent event,
    Emitter<KtvCollectionListState> emit,
  ) async {
    await _fetchFirstPage(emit, showLoading: items.isEmpty, refreshWallet: true);
  }

  FutureOr<void> _onTabChanged(
    KtvCollectionListTabChangedEvent event,
    Emitter<KtvCollectionListState> emit,
  ) async {
    if (currentTab == event.tab && state is KtvCollectionListLoadedState) {
      return;
    }
    currentTab = event.tab;
    items = [];
    meta = const KtvCollectionMeta();
    await _fetchFirstPage(emit, showLoading: true);
  }

  FutureOr<void> _onSearchChanged(
    KtvCollectionListSearchChangedEvent event,
    Emitter<KtvCollectionListState> emit,
  ) async {
    final normalized = event.search.trim();
    if (currentSearch == normalized && state is KtvCollectionListLoadedState) {
      return;
    }
    currentSearch = normalized;
    items = [];
    meta = const KtvCollectionMeta();
    await _fetchFirstPage(emit, showLoading: true);
  }

  FutureOr<void> _onLoadMore(
    KtvCollectionListLoadMoreEvent event,
    Emitter<KtvCollectionListState> emit,
  ) async {
    if (isLoadingMore || !meta.hasMore) return;
    isLoadingMore = true;
    emit(
      KtvCollectionListLoadedState(
        summary: summary,
        items: List.unmodifiable(items),
        meta: meta,
        isLoadingMore: true,
        walletBalance: walletBalance,
      ),
    );
    await _loadPage(emit, page: meta.currentPage + 1, append: true);
  }
}
