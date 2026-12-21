import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:socbay/application.dart';
import 'package:socbay/data/event_bus/event_bus_event.dart';
import 'package:socbay/data/model/ktv_collection_model.dart';
import 'package:socbay/data/repository/auth/api_repository.dart';

import 'ktv_collection_detail_event.dart';
import 'ktv_collection_detail_state.dart';

class KtvCollectionDetailBloc
    extends Bloc<KtvCollectionDetailEvent, KtvCollectionDetailState> {
  final ApiRepository apiRepository;
  final String billType;
  final int billId;

  KtvCollectionDetail? detail;
  bool isSubmitting = false;

  KtvCollectionDetailBloc({
    required this.apiRepository,
    required this.billType,
    required this.billId,
  }) : super(KtvCollectionDetailInitialState()) {
    on<KtvCollectionDetailStartedEvent>(_onStarted);
    on<KtvCollectionDetailRefreshEvent>(_onRefresh);
    on<KtvCollectionDetailConfirmEvent>(_onConfirm);
  }

  Future<void> _fetchDetail(
    Emitter<KtvCollectionDetailState> emit, {
    bool showLoading = true,
  }) async {
    if (showLoading) {
      emit(KtvCollectionDetailLoadingState());
    }
    final res = await apiRepository.getKtvCollectionDetail(
      billType: billType,
      id: billId,
    );
    if (res.status == HttpStatus.ok && res.data != null) {
      detail = res.data!;
      emit(KtvCollectionDetailLoadedState(detail!));
    } else {
      emit(
        KtvCollectionDetailFailureState(
          res.message ?? 'Không thể tải chi tiết phiếu thu.',
          statusCode: res.status,
        ),
      );
    }
  }

  FutureOr<void> _onStarted(
    KtvCollectionDetailStartedEvent event,
    Emitter<KtvCollectionDetailState> emit,
  ) async {
    await _fetchDetail(emit, showLoading: true);
  }

  FutureOr<void> _onRefresh(
    KtvCollectionDetailRefreshEvent event,
    Emitter<KtvCollectionDetailState> emit,
  ) async {
    await _fetchDetail(emit, showLoading: detail == null);
  }

  FutureOr<void> _onConfirm(
    KtvCollectionDetailConfirmEvent event,
    Emitter<KtvCollectionDetailState> emit,
  ) async {
    if (isSubmitting) return;
    isSubmitting = true;
    emit(KtvCollectionConfirmSubmittingState());

    try {
      final res = await apiRepository.confirmKtvCollection(
        billType: billType,
        id: billId,
        ktvCollectionMethod: event.ktvCollectionMethod,
        proofImages: event.proofImages,
        notes: event.notes,
      );

      if (res.status == HttpStatus.ok) {
        final result = res.data;
        emit(
          KtvCollectionConfirmSuccessState(
            message: res.message ?? 'Xác nhận thu tiền thành công.',
            result: result,
          ),
        );
        App.instance.eventBus.fire(EventBusReloadKtvCollectionsEvent());
        if (result?.appStatus == 'completed' ||
            result?.isWalletCredited == true) {
          App.instance.eventBus.fire(EventBusReloadKtvWalletEvent());
        }
        await _fetchDetail(emit, showLoading: false);
      } else {
        emit(
          KtvCollectionConfirmFailureState(
            message: res.message ?? 'Xác nhận thu tiền thất bại.',
            statusCode: res.status,
          ),
        );
        if (detail != null) {
          emit(KtvCollectionDetailLoadedState(detail!));
        }
      }
    } catch (e) {
      emit(
        KtvCollectionConfirmFailureState(
          message: 'Xác nhận thu tiền thất bại: $e',
        ),
      );
      if (detail != null) {
        emit(KtvCollectionDetailLoadedState(detail!));
      }
    } finally {
      isSubmitting = false;
    }
  }
}
