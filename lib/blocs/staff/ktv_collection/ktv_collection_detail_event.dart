import 'dart:io';

abstract class KtvCollectionDetailEvent {}

class KtvCollectionDetailStartedEvent extends KtvCollectionDetailEvent {}

class KtvCollectionDetailRefreshEvent extends KtvCollectionDetailEvent {}

class KtvCollectionDetailConfirmEvent extends KtvCollectionDetailEvent {
  final int ktvCollectionMethod; // 0 = Tiền mặt, 1 = Chuyển khoản
  final List<File> proofImages;
  final String? notes;

  KtvCollectionDetailConfirmEvent({
    required this.ktvCollectionMethod,
    required this.proofImages,
    this.notes,
  });
}
