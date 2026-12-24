import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:socbay/application.dart';
import 'package:socbay/data/event_bus/event_bus_event.dart';
import 'package:socbay/data/model/debt_model.dart';
import 'package:socbay/services/debt_management_service.dart';
import 'package:socbay/utils/logger_util.dart';

abstract class DebtDetailEvent {
  const DebtDetailEvent();
}

class DebtDetailLoadEvent extends DebtDetailEvent {
  final String billType;
  final int id;
  final bool silent;

  const DebtDetailLoadEvent({
    required this.billType,
    required this.id,
    this.silent = false,
  });
}

class DebtDetailApproveEvent extends DebtDetailEvent {
  final String? notes;
  final List<File> proofImages;

  const DebtDetailApproveEvent({
    this.notes,
    this.proofImages = const [],
  });
}

class DebtDetailSupplementPaymentEvent extends DebtDetailEvent {
  final double? amount;
  final int method;
  final bool approveImmediately;
  final String? notes;
  final List<File> proofImages;

  const DebtDetailSupplementPaymentEvent({
    this.amount,
    required this.method,
    this.approveImmediately = true,
    this.notes,
    this.proofImages = const [],
  });
}

class DebtDetailAssignCollectorEvent extends DebtDetailEvent {
  final int? collectorKtvId;
  final String? notes;

  const DebtDetailAssignCollectorEvent({
    this.collectorKtvId,
    this.notes,
  });
}

abstract class DebtDetailState {}

class DebtDetailInitial extends DebtDetailState {}

class DebtDetailLoading extends DebtDetailState {}

class DebtDetailLoaded extends DebtDetailState {
  final DebtDetail detail;
  final bool isSubmitting;
  final String? successMessage;
  final String? errorMessage;

  DebtDetailLoaded({
    required this.detail,
    this.isSubmitting = false,
    this.successMessage,
    this.errorMessage,
  });

  DebtDetailLoaded copyWith({
    DebtDetail? detail,
    bool? isSubmitting,
    String? successMessage,
    String? errorMessage,
    bool clearMessages = false,
  }) {
    return DebtDetailLoaded(
      detail: detail ?? this.detail,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      successMessage: clearMessages
          ? null
          : (successMessage ?? this.successMessage),
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class DebtDetailError extends DebtDetailState {
  final String message;
  DebtDetailError(this.message);
}

class DebtDetailBloc extends Bloc<DebtDetailEvent, DebtDetailState> {
  final DebtManagementService service;
  String? _billType;
  int? _id;

  DebtDetailBloc({this.service = const DebtManagementService()})
    : super(DebtDetailInitial()) {
    on<DebtDetailLoadEvent>(_onLoad);
    on<DebtDetailApproveEvent>(_onApprove);
    on<DebtDetailSupplementPaymentEvent>(_onSupplementPayment);
    on<DebtDetailAssignCollectorEvent>(_onAssignCollector);
  }

  Future<void> _onLoad(
    DebtDetailLoadEvent event,
    Emitter<DebtDetailState> emit,
  ) async {
    _billType = event.billType;
    _id = event.id;

    if (!event.silent || state is! DebtDetailLoaded) {
      emit(DebtDetailLoading());
    }

    try {
      final detail = await service.fetchDebtDetail(
        billType: event.billType,
        id: event.id,
      );
      emit(DebtDetailLoaded(detail: detail));
    } catch (e) {
      LoggerUtil.error(e.toString());
      emit(DebtDetailError(e.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<void> _onApprove(
    DebtDetailApproveEvent event,
    Emitter<DebtDetailState> emit,
  ) async {
    final current = state;
    if (current is! DebtDetailLoaded || _billType == null || _id == null) {
      return;
    }

    emit(current.copyWith(isSubmitting: true, clearMessages: true));
    try {
      final message = await service.approveDebt(
        billType: _billType!,
        id: _id!,
        notes: event.notes,
        proofImages: event.proofImages,
      );

      App.instance.eventBus.fire(EventBusReloadDebtsEvent());

      DebtDetail updated = current.detail;
      try {
        updated = await service.fetchDebtDetail(
          billType: _billType!,
          id: _id!,
        );
      } catch (reloadErr) {
        LoggerUtil.error(reloadErr.toString());
      }

      emit(
        DebtDetailLoaded(
          detail: updated,
          isSubmitting: false,
          successMessage: message,
        ),
      );
    } catch (e) {
      LoggerUtil.error(e.toString());
      emit(
        current.copyWith(
          isSubmitting: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onSupplementPayment(
    DebtDetailSupplementPaymentEvent event,
    Emitter<DebtDetailState> emit,
  ) async {
    final current = state;
    if (current is! DebtDetailLoaded || _billType == null || _id == null) {
      return;
    }

    emit(current.copyWith(isSubmitting: true, clearMessages: true));
    try {
      final message = await service.supplementPayment(
        billType: _billType!,
        id: _id!,
        amount: event.amount,
        method: event.method,
        approveImmediately: event.approveImmediately,
        notes: event.notes,
        proofImages: event.proofImages,
      );

      App.instance.eventBus.fire(EventBusReloadDebtsEvent());

      DebtDetail updated = current.detail;
      try {
        updated = await service.fetchDebtDetail(
          billType: _billType!,
          id: _id!,
        );
      } catch (reloadErr) {
        LoggerUtil.error(reloadErr.toString());
      }

      emit(
        DebtDetailLoaded(
          detail: updated,
          isSubmitting: false,
          successMessage: message,
        ),
      );
    } catch (e) {
      LoggerUtil.error(e.toString());
      emit(
        current.copyWith(
          isSubmitting: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onAssignCollector(
    DebtDetailAssignCollectorEvent event,
    Emitter<DebtDetailState> emit,
  ) async {
    final current = state;
    if (current is! DebtDetailLoaded || _billType == null || _id == null) {
      return;
    }

    emit(current.copyWith(isSubmitting: true, clearMessages: true));
    try {
      final result = await service.assignCollector(
        billType: _billType!,
        id: _id!,
        collectorKtvId: event.collectorKtvId,
        notes: event.notes,
      );

      App.instance.eventBus.fire(EventBusReloadDebtsEvent());

      DebtDetail updated = current.detail;
      try {
        updated = await service.fetchDebtDetail(
          billType: _billType!,
          id: _id!,
        );
      } catch (reloadErr) {
        LoggerUtil.error(reloadErr.toString());
      }

      emit(
        DebtDetailLoaded(
          detail: updated,
          isSubmitting: false,
          successMessage: result.message,
        ),
      );
    } catch (e) {
      LoggerUtil.error(e.toString());
      emit(
        current.copyWith(
          isSubmitting: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }
}
