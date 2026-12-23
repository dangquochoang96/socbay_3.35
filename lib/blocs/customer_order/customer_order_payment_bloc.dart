import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:socbay/data/model/receipt_model.dart';
import 'package:socbay/data/repository/auth/api_repository.dart';
import 'package:socbay/data/repository/order_payment_receipt_repository.dart';
import 'package:socbay/utils/logger_util.dart';

import 'customer_order_payment_event.dart';
import 'customer_order_payment_state.dart';

class CustomerOrderPaymentBloc
    extends Bloc<CustomerOrderPaymentEvent, CustomerOrderPaymentState> {
  final ApiRepository apiRepository;
  final OrderPaymentReceiptRepository receiptRepository;

  int? customerId;
  ReceiptSummary summary = const ReceiptSummary();
  List<ReceiptItem> items = [];
  ReceiptPaginationMeta meta = const ReceiptPaginationMeta();
  String status = 'all';
  String billType = 'all';
  String search = '';
  String? startDate;
  String? endDate;
  bool isLoading = false;

  CustomerOrderPaymentBloc({
    required this.apiRepository,
    this.receiptRepository = const OrderPaymentReceiptRepository(),
    this.customerId,
  }) : super(CustomerOrderPaymentInitial()) {
    on<CustomerOrderPaymentStartEvent>(_onStart);
    on<CustomerOrderPaymentLoadMoreEvent>(_onLoadMore);
    on<CustomerOrderPaymentStatusChangedEvent>(_onStatusChanged);
    on<CustomerOrderPaymentBillTypeChangedEvent>(_onBillTypeChanged);
    on<CustomerOrderPaymentSearchChangedEvent>(_onSearchChanged);
    on<CustomerOrderPaymentDateRangeChangedEvent>(_onDateRangeChanged);
    on<CustomerOrderPaymentClearFiltersEvent>(_onClearFilters);
  }

  Future<void> _onStart(
    CustomerOrderPaymentStartEvent event,
    Emitter<CustomerOrderPaymentState> emit,
  ) async {
    if (event.customerId != null) {
      customerId = event.customerId;
    }
    await _reloadFirstPage(emit, showFullLoading: !event.isRefresh);
  }

  Future<void> _onStatusChanged(
    CustomerOrderPaymentStatusChangedEvent event,
    Emitter<CustomerOrderPaymentState> emit,
  ) async {
    if (status == event.status) return;
    status = event.status;
    await _reloadFirstPage(emit, showFullLoading: false);
  }

  Future<void> _onBillTypeChanged(
    CustomerOrderPaymentBillTypeChangedEvent event,
    Emitter<CustomerOrderPaymentState> emit,
  ) async {
    if (billType == event.billType) return;
    billType = event.billType;
    await _reloadFirstPage(emit, showFullLoading: false);
  }

  Future<void> _onSearchChanged(
    CustomerOrderPaymentSearchChangedEvent event,
    Emitter<CustomerOrderPaymentState> emit,
  ) async {
    final normalized = event.search.trim();
    if (search == normalized) return;
    search = normalized;
    await _reloadFirstPage(emit, showFullLoading: false);
  }

  Future<void> _onDateRangeChanged(
    CustomerOrderPaymentDateRangeChangedEvent event,
    Emitter<CustomerOrderPaymentState> emit,
  ) async {
    startDate = event.startDate;
    endDate = event.endDate;
    await _reloadFirstPage(emit, showFullLoading: false);
  }

  Future<void> _onClearFilters(
    CustomerOrderPaymentClearFiltersEvent event,
    Emitter<CustomerOrderPaymentState> emit,
  ) async {
    status = 'all';
    billType = 'all';
    search = '';
    startDate = null;
    endDate = null;
    await _reloadFirstPage(emit, showFullLoading: false);
  }

  bool get _isDepositFilter => billType == 'deposit';

  String get _apiBillType => _isDepositFilter ? 'all' : billType;

  String get _apiSearch =>
      _isDepositFilter && search.trim().isEmpty ? 'COC' : search;

  List<ReceiptItem> _applyLocalFilter(List<ReceiptItem> source) {
    if (!_isDepositFilter) return source;
    return source
        .where((item) => item.code.trim().toUpperCase().startsWith('COC'))
        .toList();
  }

  Future<void> _reloadFirstPage(
    Emitter<CustomerOrderPaymentState> emit, {
    required bool showFullLoading,
  }) async {
    if (showFullLoading || state is! CustomerOrderPaymentLoaded) {
      emit(CustomerOrderPaymentLoading());
    } else if (state is CustomerOrderPaymentLoaded) {
      emit((state as CustomerOrderPaymentLoaded).copyWith(isFiltering: true));
    }

    isLoading = true;
    try {
      final response = await receiptRepository.fetchReceipts(
        customerId: customerId,
        status: status,
        billType: _apiBillType,
        search: _apiSearch,
        startDate: startDate,
        endDate: endDate,
        page: 1,
      );
      summary = response.summary;
      items = _applyLocalFilter(response.items);
      meta = response.meta;

      emit(
        CustomerOrderPaymentLoaded(
          summary: summary,
          items: List<ReceiptItem>.from(items),
          meta: meta,
          status: status,
          billType: billType,
          search: search,
          startDate: startDate,
          endDate: endDate,
          isLoadingMore: false,
          isFiltering: false,
        ),
      );
    } catch (e) {
      LoggerUtil.error(e.toString());
      emit(
        CustomerOrderPaymentError(
          e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    } finally {
      isLoading = false;
    }
  }

  Future<void> _onLoadMore(
    CustomerOrderPaymentLoadMoreEvent event,
    Emitter<CustomerOrderPaymentState> emit,
  ) async {
    if (isLoading || !meta.hasMore) return;

    isLoading = true;
    if (state is CustomerOrderPaymentLoaded) {
      emit((state as CustomerOrderPaymentLoaded).copyWith(isLoadingMore: true));
    }

    try {
      final nextPage = meta.currentPage + 1;
      final response = await receiptRepository.fetchReceipts(
        customerId: customerId,
        status: status,
        billType: _apiBillType,
        search: _apiSearch,
        startDate: startDate,
        endDate: endDate,
        page: nextPage,
      );
      summary = response.summary;
      items.addAll(_applyLocalFilter(response.items));
      meta = response.meta;

      emit(
        CustomerOrderPaymentLoaded(
          summary: summary,
          items: List<ReceiptItem>.from(items),
          meta: meta,
          status: status,
          billType: billType,
          search: search,
          startDate: startDate,
          endDate: endDate,
          isLoadingMore: false,
          isFiltering: false,
        ),
      );
    } catch (e) {
      LoggerUtil.error(e.toString());
      if (state is CustomerOrderPaymentLoaded) {
        emit(
          (state as CustomerOrderPaymentLoaded).copyWith(isLoadingMore: false),
        );
      }
    } finally {
      isLoading = false;
    }
  }
}
