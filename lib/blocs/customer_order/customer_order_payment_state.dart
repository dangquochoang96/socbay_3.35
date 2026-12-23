import 'package:socbay/data/model/receipt_model.dart';

abstract class CustomerOrderPaymentState {}

class CustomerOrderPaymentInitial extends CustomerOrderPaymentState {}

class CustomerOrderPaymentLoading extends CustomerOrderPaymentState {}

class CustomerOrderPaymentLoaded extends CustomerOrderPaymentState {
  final ReceiptSummary summary;
  final List<ReceiptItem> items;
  final ReceiptPaginationMeta meta;
  final String status;
  final String billType;
  final String search;
  final String? startDate;
  final String? endDate;
  final bool isLoadingMore;
  final bool isFiltering;

  CustomerOrderPaymentLoaded({
    required this.summary,
    required this.items,
    required this.meta,
    required this.status,
    required this.billType,
    required this.search,
    this.startDate,
    this.endDate,
    this.isLoadingMore = false,
    this.isFiltering = false,
  });

  bool get hasMore => meta.hasMore;

  bool get hasActiveFilters =>
      status != 'all' ||
      billType != 'all' ||
      search.trim().isNotEmpty ||
      (startDate != null && startDate!.isNotEmpty) ||
      (endDate != null && endDate!.isNotEmpty);

  CustomerOrderPaymentLoaded copyWith({
    ReceiptSummary? summary,
    List<ReceiptItem>? items,
    ReceiptPaginationMeta? meta,
    String? status,
    String? billType,
    String? search,
    String? startDate,
    String? endDate,
    bool clearDateRange = false,
    bool? isLoadingMore,
    bool? isFiltering,
  }) {
    return CustomerOrderPaymentLoaded(
      summary: summary ?? this.summary,
      items: items ?? this.items,
      meta: meta ?? this.meta,
      status: status ?? this.status,
      billType: billType ?? this.billType,
      search: search ?? this.search,
      startDate: clearDateRange ? null : (startDate ?? this.startDate),
      endDate: clearDateRange ? null : (endDate ?? this.endDate),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isFiltering: isFiltering ?? this.isFiltering,
    );
  }
}

class CustomerOrderPaymentError extends CustomerOrderPaymentState {
  final String message;

  CustomerOrderPaymentError(this.message);
}
