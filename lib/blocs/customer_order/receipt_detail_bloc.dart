import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:socbay/application.dart';
import 'package:socbay/data/event_bus/event_bus_event.dart';
import 'package:socbay/data/model/receipt_model.dart';
import 'package:socbay/data/repository/order_payment_receipt_repository.dart';
import 'package:socbay/utils/logger_util.dart';

abstract class ReceiptDetailEvent {
  const ReceiptDetailEvent();
}

class ReceiptDetailLoadEvent extends ReceiptDetailEvent {
  final String billType;
  final int id;
  final bool silent;

  const ReceiptDetailLoadEvent({
    required this.billType,
    required this.id,
    this.silent = false,
  });
}

class ReceiptDetailUploadProofEvent extends ReceiptDetailEvent {
  final int orderPaymentId;
  final List<File> files;
  final String notes;
  final int? paymentStatus;

  const ReceiptDetailUploadProofEvent({
    required this.orderPaymentId,
    required this.files,
    this.notes = '',
    this.paymentStatus,
  });
}

abstract class ReceiptDetailState {}

class ReceiptDetailInitial extends ReceiptDetailState {}

class ReceiptDetailLoading extends ReceiptDetailState {}

class ReceiptDetailLoaded extends ReceiptDetailState {
  final ReceiptDetail detail;
  final bool isUploading;
  final String? uploadSuccessMessage;
  final String? uploadErrorMessage;

  ReceiptDetailLoaded({
    required this.detail,
    this.isUploading = false,
    this.uploadSuccessMessage,
    this.uploadErrorMessage,
  });

  ReceiptDetailLoaded copyWith({
    ReceiptDetail? detail,
    bool? isUploading,
    String? uploadSuccessMessage,
    String? uploadErrorMessage,
    bool clearMessages = false,
  }) {
    return ReceiptDetailLoaded(
      detail: detail ?? this.detail,
      isUploading: isUploading ?? this.isUploading,
      uploadSuccessMessage: clearMessages
          ? null
          : (uploadSuccessMessage ?? this.uploadSuccessMessage),
      uploadErrorMessage: clearMessages
          ? null
          : (uploadErrorMessage ?? this.uploadErrorMessage),
    );
  }
}

class ReceiptDetailError extends ReceiptDetailState {
  final String message;

  ReceiptDetailError(this.message);
}

class ReceiptDetailBloc extends Bloc<ReceiptDetailEvent, ReceiptDetailState> {
  final OrderPaymentReceiptRepository receiptRepository;
  String? _billType;
  int? _id;

  ReceiptDetailBloc({
    this.receiptRepository = const OrderPaymentReceiptRepository(),
  }) : super(ReceiptDetailInitial()) {
    on<ReceiptDetailLoadEvent>(_onLoad);
    on<ReceiptDetailUploadProofEvent>(_onUploadProof);
  }

  Future<void> _onLoad(
    ReceiptDetailLoadEvent event,
    Emitter<ReceiptDetailState> emit,
  ) async {
    _billType = event.billType;
    _id = event.id;

    if (!event.silent || state is! ReceiptDetailLoaded) {
      emit(ReceiptDetailLoading());
    }

    try {
      final detail = await receiptRepository.fetchReceiptDetail(
        billType: event.billType,
        id: event.id,
      );
      emit(ReceiptDetailLoaded(detail: detail));
    } catch (e) {
      LoggerUtil.error(e.toString());
      emit(ReceiptDetailError(e.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<void> _onUploadProof(
    ReceiptDetailUploadProofEvent event,
    Emitter<ReceiptDetailState> emit,
  ) async {
    final current = state;
    if (current is! ReceiptDetailLoaded) return;

    emit(current.copyWith(isUploading: true, clearMessages: true));

    try {
      final message = await receiptRepository.uploadPaymentProof(
        orderPaymentId: event.orderPaymentId,
        files: event.files,
        notes: event.notes,
        paymentStatus: event.paymentStatus,
      );

      App.instance.eventBus.fire(EventBusReloadOrderPaymentsEvent());

      ReceiptDetail updatedDetail = current.detail;
      if (_billType != null && _id != null) {
        try {
          updatedDetail = await receiptRepository.fetchReceiptDetail(
            billType: _billType!,
            id: _id!,
          );
        } catch (reloadErr) {
          LoggerUtil.error(reloadErr.toString());
        }
      }

      emit(
        ReceiptDetailLoaded(
          detail: updatedDetail,
          isUploading: false,
          uploadSuccessMessage: message,
        ),
      );
    } catch (e) {
      LoggerUtil.error(e.toString());
      emit(
        current.copyWith(
          isUploading: false,
          uploadErrorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }
}
