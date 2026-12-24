import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:socbay/data/model/debt_model.dart';
import 'package:socbay/services/debt_management_service.dart';
import 'package:socbay/utils/logger_util.dart';

abstract class DebtListEvent {
  const DebtListEvent();
}

class DebtListLoadEvent extends DebtListEvent {
  final bool isRefresh;
  const DebtListLoadEvent({this.isRefresh = false});
}

class DebtListLoadMoreEvent extends DebtListEvent {
  const DebtListLoadMoreEvent();
}

class DebtListStatusChangedEvent extends DebtListEvent {
  final String status;
  const DebtListStatusChangedEvent(this.status);
}

class DebtListBillTypeChangedEvent extends DebtListEvent {
  final String billType;
  const DebtListBillTypeChangedEvent(this.billType);
}

class DebtListOrderCategoryChangedEvent extends DebtListEvent {
  final String orderCategory;
  const DebtListOrderCategoryChangedEvent(this.orderCategory);
}

class DebtListSearchChangedEvent extends DebtListEvent {
  final String search;
  const DebtListSearchChangedEvent(this.search);
}

class DebtListDateRangeChangedEvent extends DebtListEvent {
  final String? startDate;
  final String? endDate;
  const DebtListDateRangeChangedEvent({this.startDate, this.endDate});
}

class DebtListClearFiltersEvent extends DebtListEvent {
  const DebtListClearFiltersEvent();
}

class DebtListQuickApproveEvent extends DebtListEvent {
  final String billType;
  final int id;
  final String? notes;
  final List<File> proofImages;

  const DebtListQuickApproveEvent({
    required this.billType,
    required this.id,
    this.notes,
    this.proofImages = const [],
  });
}

class DebtListQuickSupplementEvent extends DebtListEvent {
  final String billType;
  final int id;
  final double? amount;
  final int method;
  final bool approveImmediately;
  final String? notes;
  final List<File> proofImages;

  const DebtListQuickSupplementEvent({
    required this.billType,
    required this.id,
    this.amount,
    required this.method,
    this.approveImmediately = true,
    this.notes,
    this.proofImages = const [],
  });
}

class DebtListAssignCollectorEvent extends DebtListEvent {
  final String billType;
  final int id;
  final int? collectorKtvId;
  final String? notes;

  const DebtListAssignCollectorEvent({
    required this.billType,
    required this.id,
    this.collectorKtvId,
    this.notes,
  });
}

abstract class DebtListState {}

class DebtListInitial extends DebtListState {}

class DebtListLoading extends DebtListState {}

class DebtListLoaded extends DebtListState {
  final DebtPermissions permissions;
  final DebtSummary summary;
  final List<DebtItem> items;
  final DebtPaginationMeta meta;
  final String status;
  final String billType;
  final String orderCategory;
  final String search;
  final String? startDate;
  final String? endDate;
  final bool isFiltering;
  final bool isLoadingMore;
  final bool isSubmittingAction;
  final String? actionSuccessMessage;
  final String? actionErrorMessage;

  DebtListLoaded({
    required this.permissions,
    required this.summary,
    required this.items,
    required this.meta,
    required this.status,
    required this.billType,
    this.orderCategory = 'all',
    required this.search,
    this.startDate,
    this.endDate,
    this.isFiltering = false,
    this.isLoadingMore = false,
    this.isSubmittingAction = false,
    this.actionSuccessMessage,
    this.actionErrorMessage,
  });

  bool get hasMore => meta.hasMore;

  bool get hasActiveFilters =>
      status != 'all' ||
      billType != 'all' ||
      orderCategory != 'all' ||
      search.trim().isNotEmpty ||
      (startDate != null && startDate!.isNotEmpty) ||
      (endDate != null && endDate!.isNotEmpty);

  DebtListLoaded copyWith({
    DebtPermissions? permissions,
    DebtSummary? summary,
    List<DebtItem>? items,
    DebtPaginationMeta? meta,
    String? status,
    String? billType,
    String? orderCategory,
    String? search,
    String? startDate,
    String? endDate,
    bool clearDateRange = false,
    bool? isFiltering,
    bool? isLoadingMore,
    bool? isSubmittingAction,
    String? actionSuccessMessage,
    String? actionErrorMessage,
    bool clearActionMessages = false,
  }) {
    return DebtListLoaded(
      permissions: permissions ?? this.permissions,
      summary: summary ?? this.summary,
      items: items ?? this.items,
      meta: meta ?? this.meta,
      status: status ?? this.status,
      billType: billType ?? this.billType,
      orderCategory: orderCategory ?? this.orderCategory,
      search: search ?? this.search,
      startDate: clearDateRange ? null : (startDate ?? this.startDate),
      endDate: clearDateRange ? null : (endDate ?? this.endDate),
      isFiltering: isFiltering ?? this.isFiltering,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isSubmittingAction: isSubmittingAction ?? this.isSubmittingAction,
      actionSuccessMessage: clearActionMessages
          ? null
          : (actionSuccessMessage ?? this.actionSuccessMessage),
      actionErrorMessage: clearActionMessages
          ? null
          : (actionErrorMessage ?? this.actionErrorMessage),
    );
  }
}

class DebtListError extends DebtListState {
  final String message;
  DebtListError(this.message);
}

class DebtListBloc extends Bloc<DebtListEvent, DebtListState> {
  final DebtManagementService service;
  final int? saleId;
  final int? customerId;
  final int? orderId;
  final int? collectorKtvId;

  DebtPermissions permissions = const DebtPermissions();
  DebtSummary summary = const DebtSummary();
  List<DebtItem> items = [];
  DebtPaginationMeta meta = const DebtPaginationMeta();
  String status = 'all';
  String billType = 'all';
  String orderCategory = 'all';
  String search = '';
  String? startDate;
  String? endDate;
  bool isLoading = false;

  DebtListBloc({
    this.service = const DebtManagementService(),
    this.saleId,
    this.customerId,
    this.orderId,
    this.collectorKtvId,
  }) : super(DebtListInitial()) {
    on<DebtListLoadEvent>(_onLoad);
    on<DebtListLoadMoreEvent>(_onLoadMore);
    on<DebtListStatusChangedEvent>(_onStatusChanged);
    on<DebtListBillTypeChangedEvent>(_onBillTypeChanged);
    on<DebtListOrderCategoryChangedEvent>(_onOrderCategoryChanged);
    on<DebtListSearchChangedEvent>(_onSearchChanged);
    on<DebtListDateRangeChangedEvent>(_onDateRangeChanged);
    on<DebtListClearFiltersEvent>(_onClearFilters);
    on<DebtListQuickApproveEvent>(_onQuickApprove);
    on<DebtListQuickSupplementEvent>(_onQuickSupplement);
    on<DebtListAssignCollectorEvent>(_onAssignCollector);
  }

  Future<void> _onLoad(
    DebtListLoadEvent event,
    Emitter<DebtListState> emit,
  ) async {
    await _reloadFirstPage(emit, showFullLoading: !event.isRefresh);
  }

  Future<void> _onStatusChanged(
    DebtListStatusChangedEvent event,
    Emitter<DebtListState> emit,
  ) async {
    if (status == event.status) return;
    status = event.status;
    await _reloadFirstPage(emit, showFullLoading: false);
  }

  Future<void> _onBillTypeChanged(
    DebtListBillTypeChangedEvent event,
    Emitter<DebtListState> emit,
  ) async {
    if (billType == event.billType) return;
    billType = event.billType;
    await _reloadFirstPage(emit, showFullLoading: false);
  }

  Future<void> _onOrderCategoryChanged(
    DebtListOrderCategoryChangedEvent event,
    Emitter<DebtListState> emit,
  ) async {
    if (orderCategory == event.orderCategory) return;
    orderCategory = event.orderCategory;
    await _reloadFirstPage(emit, showFullLoading: false);
  }

  Future<void> _onSearchChanged(
    DebtListSearchChangedEvent event,
    Emitter<DebtListState> emit,
  ) async {
    final normalized = event.search.trim();
    if (search == normalized) return;
    search = normalized;
    await _reloadFirstPage(emit, showFullLoading: false);
  }

  Future<void> _onDateRangeChanged(
    DebtListDateRangeChangedEvent event,
    Emitter<DebtListState> emit,
  ) async {
    startDate = event.startDate;
    endDate = event.endDate;
    await _reloadFirstPage(emit, showFullLoading: false);
  }

  Future<void> _onClearFilters(
    DebtListClearFiltersEvent event,
    Emitter<DebtListState> emit,
  ) async {
    status = 'all';
    billType = 'all';
    orderCategory = 'all';
    search = '';
    startDate = null;
    endDate = null;
    await _reloadFirstPage(emit, showFullLoading: false);
  }

  bool get _isDepositFilter => billType == 'deposit';

  String get _apiBillType => _isDepositFilter ? 'payment' : billType;

  String get _apiSearch =>
      _isDepositFilter && search.trim().isEmpty ? 'COC' : search;

  List<DebtItem> _applyLocalFilter(List<DebtItem> source) {
    if (!_isDepositFilter) return source;
    return source
        .where(
          (item) =>
              item.isPayment &&
              item.code.trim().toUpperCase().startsWith('COC'),
        )
        .toList();
  }

  Future<void> _reloadFirstPage(
    Emitter<DebtListState> emit, {
    required bool showFullLoading,
    String? actionSuccessMessage,
  }) async {
    if (showFullLoading || state is! DebtListLoaded) {
      emit(DebtListLoading());
    } else if (state is DebtListLoaded) {
      emit(
        (state as DebtListLoaded).copyWith(
          isFiltering: true,
          clearActionMessages: true,
        ),
      );
    }

    isLoading = true;
    try {
      final response = await service.fetchDebts(
        status: status,
        billType: _apiBillType,
        orderCategory: orderCategory,
        search: _apiSearch,
        startDate: startDate,
        endDate: endDate,
        saleId: saleId,
        customerId: customerId,
        orderId: orderId,
        collectorKtvId: collectorKtvId,
        page: 1,
      );
      permissions = response.permissions;
      summary = response.summary;
      items = _applyLocalFilter(response.items);
      meta = response.meta;

      emit(
        DebtListLoaded(
          permissions: permissions,
          summary: summary,
          items: List<DebtItem>.from(items),
          meta: meta,
          status: status,
          billType: billType,
          orderCategory: orderCategory,
          search: search,
          startDate: startDate,
          endDate: endDate,
          isFiltering: false,
          isLoadingMore: false,
          isSubmittingAction: false,
          actionSuccessMessage: actionSuccessMessage,
        ),
      );
    } catch (e) {
      LoggerUtil.error(e.toString());
      emit(DebtListError(e.toString().replaceFirst('Exception: ', '')));
    } finally {
      isLoading = false;
    }
  }

  Future<void> _onLoadMore(
    DebtListLoadMoreEvent event,
    Emitter<DebtListState> emit,
  ) async {
    if (isLoading || !meta.hasMore) return;

    isLoading = true;
    if (state is DebtListLoaded) {
      emit(
        (state as DebtListLoaded).copyWith(
          isLoadingMore: true,
          clearActionMessages: true,
        ),
      );
    }

    try {
      final response = await service.fetchDebts(
        status: status,
        billType: _apiBillType,
        orderCategory: orderCategory,
        search: _apiSearch,
        startDate: startDate,
        endDate: endDate,
        saleId: saleId,
        customerId: customerId,
        orderId: orderId,
        collectorKtvId: collectorKtvId,
        page: meta.currentPage + 1,
      );
      permissions = response.permissions;
      summary = response.summary;
      items.addAll(_applyLocalFilter(response.items));
      meta = response.meta;

      emit(
        DebtListLoaded(
          permissions: permissions,
          summary: summary,
          items: List<DebtItem>.from(items),
          meta: meta,
          status: status,
          billType: billType,
          orderCategory: orderCategory,
          search: search,
          startDate: startDate,
          endDate: endDate,
          isFiltering: false,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      LoggerUtil.error(e.toString());
      if (state is DebtListLoaded) {
        emit((state as DebtListLoaded).copyWith(isLoadingMore: false));
      }
    } finally {
      isLoading = false;
    }
  }

  Future<void> _onQuickApprove(
    DebtListQuickApproveEvent event,
    Emitter<DebtListState> emit,
  ) async {
    final current = state;
    if (current is! DebtListLoaded) return;

    emit(
      current.copyWith(isSubmittingAction: true, clearActionMessages: true),
    );
    try {
      final msg = await service.approveDebt(
        billType: event.billType,
        id: event.id,
        notes: event.notes,
        proofImages: event.proofImages,
      );
      await _reloadFirstPage(
        emit,
        showFullLoading: false,
        actionSuccessMessage: msg,
      );
    } catch (e) {
      LoggerUtil.error(e.toString());
      emit(
        current.copyWith(
          isSubmittingAction: false,
          actionErrorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onQuickSupplement(
    DebtListQuickSupplementEvent event,
    Emitter<DebtListState> emit,
  ) async {
    final current = state;
    if (current is! DebtListLoaded) return;

    emit(
      current.copyWith(isSubmittingAction: true, clearActionMessages: true),
    );
    try {
      final msg = await service.supplementPayment(
        billType: event.billType,
        id: event.id,
        amount: event.amount,
        method: event.method,
        approveImmediately: event.approveImmediately,
        notes: event.notes,
        proofImages: event.proofImages,
      );
      await _reloadFirstPage(
        emit,
        showFullLoading: false,
        actionSuccessMessage: msg,
      );
    } catch (e) {
      LoggerUtil.error(e.toString());
      emit(
        current.copyWith(
          isSubmittingAction: false,
          actionErrorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onAssignCollector(
    DebtListAssignCollectorEvent event,
    Emitter<DebtListState> emit,
  ) async {
    final current = state;
    if (current is! DebtListLoaded) return;

    emit(
      current.copyWith(isSubmittingAction: true, clearActionMessages: true),
    );
    try {
      final result = await service.assignCollector(
        billType: event.billType,
        id: event.id,
        collectorKtvId: event.collectorKtvId,
        notes: event.notes,
      );
      await _reloadFirstPage(
        emit,
        showFullLoading: false,
        actionSuccessMessage: result.message,
      );
    } catch (e) {
      LoggerUtil.error(e.toString());
      emit(
        current.copyWith(
          isSubmittingAction: false,
          actionErrorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }
}
