import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:socbay/application.dart';
import 'package:socbay/config/app_config.dart';
import 'package:socbay/data/data_provider/api_endpoints.dart';
import 'package:socbay/data/model/banner_model.dart';
import 'package:socbay/data/model/blog_model.dart';
import 'package:socbay/data/model/home_service_model.dart';
import 'package:socbay/data/model/order_filter_core_model.dart';
import 'package:socbay/data/model/order_model.dart';
import 'package:socbay/data/model/order_rent_model.dart';
import 'package:socbay/data/model/product_model.dart';
import 'package:socbay/data/model/staff_sales_income_model.dart';
import 'package:socbay/data/model/user_model.dart';
import 'package:socbay/data/repository/auth/api_repository.dart';
import 'package:socbay/db/database.dart';
import 'package:socbay/db/object_mapper/object_mapper.dart';
import 'package:socbay/utils/logger_util.dart';
import 'home_event.dart';
import 'home_state.dart';
import 'package:socbay/utils/auth_http.dart' as http;

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final ApiRepository apiRepository;
  UserModel? user;
  List<OrderModel> lstMachine = [];
  Map<int, OrderRent> machineOrderRents = {};
  List<BlogModel> blogs = [];
  List<ProductModel> products = [];
  List<BannerModel> banners = [];
  List<HomeServiceModel> services = [];
  List<HomeServiceModel> allServices = [];
  List<UserModel> favouriteStaffs = [];
  List<StaffSalesIncomeModel> staffSalesIncomes = [];
  List<OrderFilterCoreModel> orderFilterCore = [];
  List<UserModel> ktvList = [];
  bool isLoading = false;
  bool hasUnreadNotification = false;
  int pendingCollectionCount = 0;
  int totalOrderAll = 0;
  double totalPriceAll = 0;
  double totalChietKhauAll = 0;
  double totalTruTichDiem = 0;
  HomeBloc({required this.apiRepository}) : super(HomeInitialState()) {
    on<HomeStartedEvent>(_mapHomeStartedEventToState);
    on<HomeScreenGetUserProductEvent>(_mapGetProductsUsertoState);
    on<HomeScreenGetBlogsEvent>(_mapGetBlogsToState);
    on<HomeScreenGetListServiceEvent>(_mapGetListServiceEventToState);
    on<HomeScreenGetListBannerEvent>(_mapGetBannerEventToState);
    on<HomeRefreshPendingCollectionEvent>(_mapRefreshPendingCollection);
  }

  FutureOr<void> _mapHomeStartedEventToState(
    HomeStartedEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (isLoading) return;
    isLoading = true;
    emit(HomeInitialState());
    user = App.instance.userApp;
    if (!(App.instance.userApp?.isUserCustomer() == true)) {
      await _mapGetSalesIncome();
    }
    await Future.wait([
      _mapGetUserInfo(),
      _mapGetProductsUsertoState(null, emit),
      _mapGetBlogsToState(null, emit),
      _mapGetListServiceEventToState(null, emit),
      _mapGetBannerEventToState(null, emit),
      _mapGetLastReplaceFilterCore(),
      _mapGetNotificationBadge(),
      if (App.instance.userApp?.isUserRole() == true &&
          App.instance.userApp?.isAdminOrSuperAdmin != true)
        _mapGetPendingCollectionCount(),
      if (App.instance.userApp?.isUserRole() == false) _mapGetKtvList(),
    ]).then((value) {
      isLoading = false;
      emit(HomeInitialState());
    });
  }

  Future<void> _mapGetNotificationBadge() async {
    try {
      final res = await apiRepository.getNotificationBadge();
      if ((res.status == 1 || res.status == HttpStatus.ok) &&
          res.data != null) {
        hasUnreadNotification = res.data!;
      }
    } catch (ex) {
      LoggerUtil.error(ex.toString());
    }
  }

  Future<void> _mapGetPendingCollectionCount() async {
    try {
      final res = await apiRepository.getKtvCollections(
        tab: 'pending_collect',
        page: 1,
        perPage: 1,
      );
      if (res.status == HttpStatus.ok && res.data != null) {
        pendingCollectionCount = res.data!.summary.pendingCount;
      }
    } catch (ex) {
      LoggerUtil.error(ex.toString());
    }
  }

  FutureOr<void> _mapRefreshPendingCollection(
    HomeRefreshPendingCollectionEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (App.instance.userApp?.isUserRole() == true &&
        App.instance.userApp?.isAdminOrSuperAdmin != true) {
      await _mapGetPendingCollectionCount();
      emit(HomeInitialState());
    }
  }

  Future<void> markNotificationAsRead() async {
    try {
      hasUnreadNotification = false;
      await apiRepository.markNotificationAsRead();
    } catch (ex) {
      LoggerUtil.error(ex.toString());
    }
  }

  Future<void> _mapGetUserInfo() async {
    try {
      final prevUser = App.instance.userApp;
      final res = await apiRepository.getUserInfo();
      if (res.status == HttpStatus.ok && res.data != null) {
        var updatedUser = res.data!;
        if (updatedUser.roles.isEmpty &&
            (prevUser?.roles.isNotEmpty ?? false)) {
          updatedUser = updatedUser.copyWith(roles: prevUser!.roles);
        }
        if (updatedUser.permissions.isEmpty &&
            (prevUser?.permissions.isNotEmpty ?? false)) {
          updatedUser = updatedUser.copyWith(
            permissions: prevUser!.permissions,
          );
        }
        App.instance.userApp = updatedUser;
        user = updatedUser;
        if ((updatedUser.id ?? 0) > 0 &&
            (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS)) {
          final database = await $FloorAppDatabase
              .databaseBuilder('socbay.db')
              .build();
          try {
            final usr = UserModelToUser()(updatedUser);
            await database.userDao.deleteAllUser();
            await database.userDao.insertUser(usr);
          } finally {
            await database.close();
          }
        }
      } else {
        user = App.instance.userApp;
      }
    } catch (ex) {
      LoggerUtil.error(ex.toString());
      user = App.instance.userApp;
    }
  }

  Future<void> _mapGetProductsUsertoState(
    HomeScreenGetUserProductEvent? event,
    Emitter<HomeState> emit,
  ) async {
    try {
      var url = AppConfig.instance.apiUri(
        ApiEndpoints.userProducts(App.instance.userApp?.id.toString()),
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
        for (final machine in lstMachine) {
          if (machine.id == null) continue;
          if (machine.orderRent != null) {
            machineOrderRents[machine.id!] = machine.orderRent!;
          }
          final bool isRentMachine =
              machine.orderRent != null ||
              (machine.orderTypeLabel ?? '').toLowerCase().contains('thuê');
          if (isRentMachine && !_hasCompleteRentSchedule(machine.orderRent)) {
            rentMachinesToFetch.add(machine);
          }
        }
        if (rentMachinesToFetch.isNotEmpty) {
          await Future.wait(rentMachinesToFetch.map(_fetchMachineOrderRent));
        }
        if (event != null) {
          emit(HomeInitialState());
        }
      }
    } catch (exception) {
      LoggerUtil.log(exception.toString());
    }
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

  Future<void> _mapGetSalesIncome() async {
    try {
      final isSale = App.instance.userApp?.canViewSalesIncomeBySale == true;
      var url = AppConfig.instance.apiUri(
        isSale
            ? ApiEndpoints.orderSalesIncomeBySale(App.instance.userApp?.id)
            : ApiEndpoints.orderSalesIncome(App.instance.userApp?.id),
      );
      var res = await http.get(url);
      if (res.statusCode == HttpStatus.ok) {
        var l = Map<String, dynamic>.from(json.decode(res.body));
        var dataJson = l["data"];
        Iterable rawList = (dataJson is Map)
            ? dataJson.values
            : (dataJson is List ? dataJson : []);
        staffSalesIncomes = List<StaffSalesIncomeModel>.from(
          rawList.map((model) => StaffSalesIncomeModel.fromJson(model)),
        );
        totalOrderAll = 0;
        totalPriceAll = 0;
        totalChietKhauAll = 0;
        totalTruTichDiem = 0;
        for (var e in staffSalesIncomes) {
          totalPriceAll = totalPriceAll + double.parse(e.totalPrice ?? "0");
          totalChietKhauAll =
              totalChietKhauAll + double.parse(e.totalChietKhau ?? "0");
          totalTruTichDiem =
              totalTruTichDiem + int.parse(e.totalTruTichDiem ?? "0");
          totalOrderAll = totalOrderAll + int.parse(e.totalOrder ?? "0");
        }
        totalPriceAll =
            totalPriceAll - totalTruTichDiem * 1000 - totalChietKhauAll;
      }
    } catch (ex) {
      LoggerUtil.error(ex.toString());
    }
  }

  Future<void> _mapGetBlogsToState(
    HomeScreenGetBlogsEvent? event,
    Emitter<HomeState> emit,
  ) async {
    try {
      final url = Uri.parse(
        ApiEndpoints.geyserBlogs,
      ).replace(queryParameters: {'page': '1'});
      var res = await http.get(url);
      if (res.statusCode == HttpStatus.ok) {
        var l = Map<String, dynamic>.from(
          json.decode(utf8.decode(res.bodyBytes)),
        );
        final data = Map<String, dynamic>.from(l["data"]);
        blogs = List<BlogModel>.from(
          data["data"].map((model) => BlogModel.fromJson(model)),
        );
      }
    } catch (ex) {
      LoggerUtil.error(ex.toString());
    }
  }

  Future<void> _mapGetListServiceEventToState(
    HomeScreenGetListServiceEvent? event,
    Emitter<HomeState> emit,
  ) async {
    final user = App.instance.userApp!;
    if (user.isAdminOrSuperAdmin) {
      allServices = HomeServiceModel.staffServiceListSale;
    } else if (user.isUserCustomer()) {
      allServices = HomeServiceModel.serviceList;
    } else if (user.isUserRole()) {
      allServices = HomeServiceModel.staffServiceList;
    } else {
      allServices = HomeServiceModel.staffServiceListSale;
    }
  }

  Future<void> _mapGetBannerEventToState(
    HomeScreenGetListBannerEvent? event,
    Emitter<HomeState> emit,
  ) async {
    final res = await apiRepository.getBanners();
    if (res.status == HttpStatus.ok && res.data != null) {
      banners = res.data!;
    }
  }

  Future<void> _mapGetLastReplaceFilterCore() async {
    try {
      var url = AppConfig.instance.apiUri(
        ApiEndpoints.orderLastReplaceFilterCore(App.instance.userApp?.id),
      );
      var res = await http.get(url);
      if (res.statusCode == HttpStatus.ok) {
        var l = json.decode(res.body) as Map<String, dynamic>;
        orderFilterCore = (l["data"] as List)
            .map((model) => OrderFilterCoreModel.fromJson(model))
            .toList()
            .cast<OrderFilterCoreModel>();
      }
    } catch (ex) {
      LoggerUtil.error(ex.toString());
    }
  }

  Future<void> _mapGetKtvList() async {
    try {
      var url = AppConfig.instance.apiUri(ApiEndpoints.userSupport);
      var res = await http.get(url);
      if (res.statusCode == HttpStatus.ok) {
        var l = Map<String, dynamic>.from(json.decode(res.body));
        ktvList = List<UserModel>.from(
          l["data"].map((model) => UserModel.fromJson(model)),
        );
      }
    } catch (ex) {
      LoggerUtil.error(ex.toString());
    }
  }
}
