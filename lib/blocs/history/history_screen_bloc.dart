import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:socbay/application.dart';
import 'package:socbay/blocs/history/history_screen_event.dart';
import 'package:socbay/blocs/history/history_screen_state.dart';
import 'package:socbay/config/app_config.dart';
import 'package:socbay/data/data_provider/api_endpoints.dart';
import 'package:socbay/data/model/order_filter_core_model.dart';
import 'package:socbay/data/model/order_model.dart';
import 'package:socbay/data/model/order_rent_model.dart';
import 'package:socbay/data/model/task_model.dart';
import 'package:socbay/data/repository/auth/api_repository.dart';
import 'package:socbay/utils/logger_util.dart';
import 'package:socbay/utils/auth_http.dart' as http;

class HistoryScreenBloc extends Bloc<HistoryScreenEvent, HistoryScreenState> {
  final ApiRepository apiRepository;
  List<TaskModel> lstBooking = [];
  List<OrderModel> lstMachine = [];
  List<OrderFilterCoreModel> orderFilterCore = [];
  final Map<int, OrderRent> machineOrderRents = {};
  String productSearch = '';
  String productAddress = '';
  String productName = '';
  String lastReplaceDateFrom = '';
  String lastReplaceDateTo = '';
  String sortLastReplaceDate = '';
  bool isLoading = false;
  HistoryScreenBloc({required this.apiRepository})
    : super(HistoryScreenInitialState(initialIndex: 1)) {
    on<HistoryScreenTabPressEvent>(_mapTabPressEventToState);
    on<BookingDeleteTaskEvent>(_mapBookingDeleteTaskEventToState);
  }

  Future<FutureOr<void>> _mapTabPressEventToState(
    HistoryScreenTabPressEvent event,
    Emitter<HistoryScreenState> emit,
  ) async {
    emit(HistoryScreenInitialState(initialIndex: 1));
    emit(state.copyWith(initialIndex: event.index));
    isLoading = true;
    if (event.index == 0) {
      try {
        var url = AppConfig.instance.apiUri(
          ApiEndpoints.tasksByCustomer(App.instance.userApp?.id),
          {'page': "1"},
        );
        var res = await http.get(url);
        if (res.statusCode == HttpStatus.ok) {
          var l = Map<String, dynamic>.from(json.decode(res.body));
          lstBooking = List<TaskModel>.from(
            l["data"].map((model) => TaskModel.fromJson(model)),
          );
        }
      } catch (exception) {
        LoggerUtil.log(exception.toString());
      }
    } else {
      if (event.search != null) {
        productSearch = event.search!.trim();
      }
      if (event.address != null) {
        productAddress = event.address!.trim();
      }
      if (event.productName != null) {
        productName = event.productName!.trim();
      }
      if (event.lastReplaceDateFrom != null) {
        lastReplaceDateFrom = event.lastReplaceDateFrom!.trim();
      }
      if (event.lastReplaceDateTo != null) {
        lastReplaceDateTo = event.lastReplaceDateTo!.trim();
      }
      if (event.sortLastReplaceDate != null) {
        sortLastReplaceDate = event.sortLastReplaceDate!.trim();
      }
      try {
        final Map<String, String> queryParams = {};
        if (productSearch.isNotEmpty) {
          queryParams['search'] = productSearch;
        }
        if (productAddress.isNotEmpty) {
          queryParams['address'] = productAddress;
        }
        if (productName.isNotEmpty) {
          queryParams['product_name'] = productName;
        }
        if (lastReplaceDateFrom.isNotEmpty) {
          queryParams['next_replace_date_from'] = lastReplaceDateFrom;
        }
        if (lastReplaceDateTo.isNotEmpty) {
          queryParams['next_replace_date_to'] = lastReplaceDateTo;
        }
        if (sortLastReplaceDate == 'desc' || sortLastReplaceDate == 'asc') {
          queryParams['sort_next_replace_date'] = sortLastReplaceDate;
        }
        var url = AppConfig.instance.apiUri(
          ApiEndpoints.userProducts(App.instance.userApp?.id),
          queryParams.isNotEmpty ? queryParams : null,
        );
        var res = await http.get(url);
        if (res.statusCode == HttpStatus.ok) {
          var l = Map<String, dynamic>.from(json.decode(res.body));
          var m = Map<String, dynamic>.from(l["data"]);
          lstMachine = List<OrderModel>.from(
            m["listProducts"].map((model) => OrderModel.fromJson(model)),
          );
          machineOrderRents.clear();
          final List<OrderModel> rentMachinesToFetch = [];
          bool needFallbackFilterCore = false;
          for (final machine in lstMachine) {
            if (machine.id == null) continue;
            if (machine.orderRent != null) {
              machineOrderRents[machine.id!] = machine.orderRent!;
            }
            final bool isRentMachine =
                machine.orderRent != null ||
                (machine.orderTypeLabel ?? '').toLowerCase().contains('thuê');
            if (isRentMachine) {
              if (!_hasCompleteRentSchedule(machine.orderRent)) {
                rentMachinesToFetch.add(machine);
              }
            } else {
              final hasCoreEndTime = (machine.productFilterCoresModel ?? [])
                  .any(
                    (c) =>
                        (c.endTime ?? '').trim().isNotEmpty &&
                        !(c.endTime ?? '').contains('-0001'),
                  );
              final hasOrderCorePromise = (machine.orderFilterCoresModel ?? [])
                  .any((c) => (c.replaceDatePromise ?? '').trim().isNotEmpty);
              if (!hasCoreEndTime && !hasOrderCorePromise) {
                needFallbackFilterCore = true;
              }
            }
          }
          final List<Future<void>> extraRequests = [];
          if (rentMachinesToFetch.isNotEmpty) {
            extraRequests.addAll(
              rentMachinesToFetch.map(_fetchMachineOrderRent),
            );
          }
          if (needFallbackFilterCore) {
            extraRequests.add(_fetchLastReplaceFilterCore());
          }
          if (extraRequests.isNotEmpty) {
            await Future.wait(extraRequests);
          }
        }
      } catch (exception) {
        LoggerUtil.log(exception.toString());
      }
    }
    isLoading = false;
    emit(HistoryScreenInitialState(initialIndex: 1));
  }

  bool _hasCompleteRentSchedule(OrderRent? rent) {
    if (rent == null) return false;
    final rawStart = (rent.rentalDate ?? '').trim();
    final hasStartDate = rawStart.isNotEmpty && !rawStart.contains('-0001');
    final cycle = int.tryParse(rent.maintenanceCycleMonths?.trim() ?? '');
    return hasStartDate && cycle != null && cycle > 0;
  }

  Future<void> _fetchMachineOrderRent(OrderModel machine) async {
    final machineId = machine.id;
    if (machineId == null) return;
    try {
      final url = AppConfig.instance.apiUri(
        ApiEndpoints.userHistory(machineId),
        {'phone': App.instance.userApp?.phone?.toString() ?? ''},
      );
      final res = await http.get(url);
      if (res.statusCode == HttpStatus.ok) {
        final l = Map<String, dynamic>.from(json.decode(res.body));
        final data = l['data'];
        if (data is Map && data['product'] is Map) {
          final rawOrderRent = data['product']['order_rent'];
          if (rawOrderRent is List && rawOrderRent.isNotEmpty) {
            final rents = rawOrderRent
                .whereType<Map>()
                .map((e) => OrderRent.fromJson(Map<String, dynamic>.from(e)))
                .toList();
            if (rents.isNotEmpty) {
              machineOrderRents[machineId] = rents.firstWhere(
                (r) => r.rentStatus?.trim() == '1',
                orElse: () => rents.first,
              );
            }
          } else if (rawOrderRent is Map) {
            machineOrderRents[machineId] = OrderRent.fromJson(
              Map<String, dynamic>.from(rawOrderRent),
            );
          }
        }
      }
    } catch (exception) {
      LoggerUtil.log(exception.toString());
    }
  }

  Future<void> _fetchLastReplaceFilterCore() async {
    try {
      final url = AppConfig.instance.apiUri(
        ApiEndpoints.orderLastReplaceFilterCore(App.instance.userApp?.id),
      );
      final res = await http.get(url);
      if (res.statusCode == HttpStatus.ok) {
        final l = Map<String, dynamic>.from(json.decode(res.body));
        final rawData = l['data'];
        if (rawData is List) {
          orderFilterCore = rawData
              .whereType<Map>()
              .map(
                (model) => OrderFilterCoreModel.fromJson(
                  Map<String, dynamic>.from(model),
                ),
              )
              .toList();
        }
      }
    } catch (exception) {
      LoggerUtil.log(exception.toString());
    }
  }

  Future<void> _mapBookingDeleteTaskEventToState(
    BookingDeleteTaskEvent event,
    Emitter<HistoryScreenState> emit,
  ) async {
    isLoading = true;
    var url = AppConfig.instance.apiUri(ApiEndpoints.taskDelete, {
      'txt-uid': event.taskId.toString(),
      'des': event.des,
    });
    var res1 = await http.post(url);
    if (res1.statusCode == HttpStatus.ok) {
      var l = Map<String, dynamic>.from(json.decode(res1.body));
      if (l['status'] == 1) {
        emit(BookingDeleteSuccessState(initialIndex: 1));
      } else {
        emit(BookingDeleteErrorState(initialIndex: 1));
      }
    }
    add(HistoryScreenTabPressEvent(0));
    isLoading = false;
  }
}
