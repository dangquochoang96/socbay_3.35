import 'package:socbay/data/model/ktv_collection_model.dart';

abstract class KtvCollectionListState {}

class KtvCollectionListInitialState extends KtvCollectionListState {}

class KtvCollectionListLoadingState extends KtvCollectionListState {}

class KtvCollectionListLoadedState extends KtvCollectionListState {
  final KtvCollectionSummary summary;
  final List<KtvCollectionBillItem> items;
  final KtvCollectionMeta meta;
  final bool isLoadingMore;
  final double? walletBalance;
  final String? loadMoreError;

  KtvCollectionListLoadedState({
    required this.summary,
    required this.items,
    required this.meta,
    this.isLoadingMore = false,
    this.walletBalance,
    this.loadMoreError,
  });
}

class KtvCollectionListFailureState extends KtvCollectionListState {
  final String message;
  final int? statusCode;

  KtvCollectionListFailureState(this.message, {this.statusCode});
}
