import 'package:socbay/data/model/ktv_collection_model.dart';

abstract class KtvCollectionDetailState {}

class KtvCollectionDetailInitialState extends KtvCollectionDetailState {}

class KtvCollectionDetailLoadingState extends KtvCollectionDetailState {}

class KtvCollectionDetailLoadedState extends KtvCollectionDetailState {
  final KtvCollectionDetail detail;

  KtvCollectionDetailLoadedState(this.detail);
}

class KtvCollectionDetailFailureState extends KtvCollectionDetailState {
  final String message;
  final int? statusCode;

  KtvCollectionDetailFailureState(this.message, {this.statusCode});
}

class KtvCollectionConfirmSubmittingState extends KtvCollectionDetailState {}

class KtvCollectionConfirmSuccessState extends KtvCollectionDetailState {
  final String message;
  final KtvCollectionConfirmResult? result;

  KtvCollectionConfirmSuccessState({
    required this.message,
    this.result,
  });
}

class KtvCollectionConfirmFailureState extends KtvCollectionDetailState {
  final String message;
  final int? statusCode;

  KtvCollectionConfirmFailureState({
    required this.message,
    this.statusCode,
  });
}
