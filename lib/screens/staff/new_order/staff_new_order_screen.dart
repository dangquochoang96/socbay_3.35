import 'dart:io';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_format_money_vietnam/flutter_format_money_vietnam.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:socbay/blocs/staff/new_order/staff_new_order_bloc.dart';
import 'package:socbay/blocs/staff/new_order/staff_new_order_event.dart';
import 'package:socbay/blocs/staff/new_order/staff_new_order_state.dart';
import 'package:socbay/config/app_config.dart';
import 'package:socbay/data/model/bill_data.dart';
import 'package:socbay/data/model/machine_model.dart';
import 'package:socbay/data/model/order_filter_core_model.dart';
import 'package:socbay/data/model/order_model.dart';
import 'package:socbay/data/model/product_model.dart';
import 'package:socbay/routes.dart';
import 'package:socbay/utils/color_util.dart';
import 'package:socbay/utils/date_util.dart';
import 'package:socbay/utils/image_util.dart';
import 'package:socbay/utils/string_extension.dart';
import 'package:socbay/widgets/button_widget.dart';
import 'package:socbay/widgets/dialog/custom_alert_dialog.dart';
import 'package:socbay/widgets/loading_indicator.dart';
import 'package:socbay/widgets/my_app_bar.dart';
import 'package:socbay/widgets/task_ktv_collection_widgets.dart';
import 'package:socbay/utils/context_extension.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:socbay/application.dart';
import 'package:socbay/data/data_provider/api_endpoints.dart';
import 'package:socbay/data/model/warehouse_model.dart';
import 'package:socbay/utils/auth_http.dart' as http;
import 'dart:convert';
import 'package:socbay/components/qr_reader_view.dart';

class StaffNewOrderScreen extends StatefulWidget {
  final bool isRent;
  const StaffNewOrderScreen({super.key, this.isRent = false});

  @override
  State<StatefulWidget> createState() => _StaffNewOrderScreen();
}

class _StaffNewOrderScreen extends State<StaffNewOrderScreen> {
  late dynamic _bloc;
  late BillData billData;
  int _lastClickTime = 0;
  late Map<String, dynamic> billDataMap;
  int _currentSelectedProductValue = 0;
  final TextEditingController currentSelectedProductAllValue =
      TextEditingController();
  final List<OrderModel> _listProducts = [];
  final List<ProductModel> _listProductsAll = [];
  List<KeyValue> lstKeyValueCores = [];
  List<KeyValue> lstKeyValueMaintainCores = [];
  List<String> _ktvWarehouseCores = [];
  List<String> _ktvWarehouseCoreOnlyItems = [];
  List<String> _ktvWarehouseOtherServiceItems = [];
  List<String> _ktvWarehouseMachineItems = [];
  Map<String, String> _ktvWarehouseCategoryByName = {};
  Map<String, int> _ktvWarehouseProductIdByName = {};
  Map<String, int> _ktvWarehouseQtyByName = {};
  bool _isLoadingWarehouse = false;
  bool _isSelectedNewMachineFromWarehouse = false;
  bool _hasUserSelectedNewMachineSource = false;

  bool _isCoreCategory(String? categoryName) {
    final lower = (categoryName ?? '').trim().toLowerCase();
    if (lower.isEmpty) return false;
    return lower.contains('lõi lọc');
  }

  bool _isWaterPurifierCategory(String? categoryName) {
    final lower = (categoryName ?? '').trim().toLowerCase();
    if (lower.isEmpty) return false;
    return lower.contains('máy lọc nước');
  }

  bool _isInstallMachineCategory(String? categoryName) {
    final lower = (categoryName ?? '').trim().toLowerCase();
    if (lower.isEmpty) return false;
    return lower.contains('máy lọc nước') ||
        lower.contains('ion kiềm') ||
        lower.contains('lọc tổng');
  }

  bool _isAllowedInOtherServiceCategory(String? categoryName) {
    return !_isCoreCategory(categoryName) &&
        !_isWaterPurifierCategory(categoryName);
  }

  bool _hasUserSelectedPayment = false;

  bool _showRentalDetails = false;
  bool _isMachineCoresExpanded = true;
  bool _isAddingNewMachineForExistingTask = false;
  int _previousSelectedProductValue = 0;
  String _previousAddressSP = '';
  final Map<int, int> _editedCoreReplacementMonths = {};
  DateTime _selectedEndDate = DateTime.now().add(const Duration(days: 60 * 30));

  final TextEditingController _rentalDurationController = TextEditingController(
    text: '60',
  );
  final FocusNode _rentalDurationFocusNode = FocusNode();
  final TextEditingController _vatController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _cashAmountController = TextEditingController();
  final TextEditingController _transferAmountController =
      TextEditingController();

  TextEditingController chietKhauController = TextEditingController();
  TextEditingController subSavePointController = TextEditingController();
  TextEditingController dateController = TextEditingController();
  bool isListProductsSelected = true;
  TextEditingController addressCustomerController = TextEditingController();
  late TextEditingController addressCustomerControllerSP =
      TextEditingController(text: _bloc.taskModel?.productInfo?.address ?? '');
  final List<String> _listPath = [];
  late final ImagePicker _picker;
  bool _isLoading = false;

  bool get _hasPreassignedRentProduct {
    if (!widget.isRent ||
        _isNewInstallTask ||
        _bloc.orderDetail?.subType == '1') {
      return false;
    }
    final int taskProductId =
        int.tryParse(_bloc.taskModel?.productId ?? '') ??
        _bloc.taskModel?.productInfo?.id ??
        0;
    final bool hasTaskProductName = (_bloc.taskModel?.productInfo?.name ?? '')
        .trim()
        .isNotEmpty;
    return taskProductId > 0 || hasTaskProductName;
  }

  @override
  void initState() {
    _bloc = BlocProvider.of<StaffNewOrderBloc>(context);
    _hasUserSelectedPayment = false;
    _bloc.paymentType = null;
    _bloc.add(StaffNewOrderInitEvent());
    String dateDefault = widget.isRent
        ? _addMonths(DateTime.now(), 3).toDateString(format: "dd/MM/yyyy")
        : DateTime.now()
              .add(const Duration(days: 183))
              .toDateString(format: "dd/MM/yyyy");
    final int initTaskType =
        int.tryParse(
          _bloc.taskModel?.type ?? _bloc.args['taskType']?.toString() ?? '',
        ) ??
        0;
    final String? defaultCoreName = _getDefaultCoreName(initTaskType);
    final String defaultPrice = "0".toVND();
    if (defaultCoreName != null) {
      lstKeyValueCores.add(
        KeyValue(
          TextEditingController(text: defaultCoreName),
          TextEditingController(text: defaultPrice),
          null,
          [],
          true,
        ),
      );
    }
    _hadReplacementCores = _hasReplacementCores;
    if (_hadReplacementCores &&
        !_isNewInstallTask &&
        !_isExistingMachineServiceTask) {
      _populateDefaultMaintainSchedule(dateDefault);
    }
    _ensureRentVsbdRow();
    _picker = ImagePicker();
    _fetchKtvWarehouse();
    currentSelectedProductAllValue.addListener(() {
      _syncSelectedMachineToCoreTable();
      if (_getSelectedNewMachineProductId() > 0) {
        setState(() {
          _currentSelectedProductValue = 0;
          _showRentalDetails = true;
        });
      } else {
        setState(() {
          _showRentalDetails = false;
        });
      }
    });
    _rentalDurationController.addListener(() {
      _calculateEndDate();
    });
    _rentalDurationFocusNode.addListener(() {
      if (!_rentalDurationFocusNode.hasFocus) {
        final int? months = int.tryParse(_rentalDurationController.text.trim());
        if (months == null || months < 3) {
          _rentalDurationController.text = '3';
          _calculateEndDate();
        }
      }
    });
    _recalculateTotal();
    super.initState();
  }

  void _fetchKtvWarehouse() async {
    final user = App.instance.userApp;
    if (user == null) return;
    setState(() {
      _isLoadingWarehouse = true;
    });
    try {
      final url = AppConfig.instance.apiUri(
        ApiEndpoints.listWarehouseByUser(user.id.toString()),
      );
      final response = await http.get(url);
      if (response.statusCode == HttpStatus.ok) {
        final jsonRes = json.decode(response.body);
        if (jsonRes['code'] == 1 &&
            jsonRes['data'] != null &&
            jsonRes['data']['data_wasehouse'] != null) {
          final List<dynamic> whData = jsonRes['data']['data_wasehouse'];
          final whList = warehouseListFromJson(whData);

          final List<String> items = [];
          final List<String> coreOnlyItems = [];
          final List<String> otherServiceItems = [];
          final List<String> machineItems = [];
          final Map<String, String> categoryByName = {};
          final Map<String, int> productIdByName = {};
          final Map<String, int> qtyByName = {};
          for (var wh in whList) {
            final name = wh.product?.name;
            final qtyExist =
                double.tryParse(wh.quantityExist ?? '0')?.toInt() ?? 0;
            if (name != null && name.isNotEmpty && qtyExist > 0) {
              final String normalizedKey = name.trim().toLowerCase();
              final String categoryName =
                  (wh.product?.categoryName ?? wh.categoryName ?? '').trim();
              final int? productId =
                  wh.product?.id ?? int.tryParse(wh.productId ?? '');
              items.add(name);
              qtyByName[normalizedKey] =
                  (qtyByName[normalizedKey] ?? 0) + qtyExist;
              if (categoryName.isNotEmpty) {
                categoryByName[normalizedKey] = categoryName;
              }
              if (productId != null && productId > 0) {
                productIdByName[normalizedKey] = productId;
              }
              if (_isCoreCategory(categoryName)) {
                coreOnlyItems.add(name);
              }
              if (_isAllowedInOtherServiceCategory(categoryName)) {
                otherServiceItems.add(name);
              }
              if (_isInstallMachineCategory(categoryName) &&
                  !machineItems.any(
                    (e) => e.trim().toLowerCase() == normalizedKey,
                  )) {
                machineItems.add(name);
              }
            }
          }

          setState(() {
            _ktvWarehouseCores = items;
            _ktvWarehouseCoreOnlyItems = coreOnlyItems;
            _ktvWarehouseOtherServiceItems = otherServiceItems;
            _ktvWarehouseMachineItems = machineItems;
            _ktvWarehouseCategoryByName = categoryByName;
            _ktvWarehouseProductIdByName = productIdByName;
            _ktvWarehouseQtyByName = qtyByName;
            _isLoadingWarehouse = false;
            if (_isMachineInstallTask &&
                !_hasUserSelectedNewMachineSource &&
                currentSelectedProductAllValue.text.trim().isNotEmpty) {
              final String currentKey = currentSelectedProductAllValue.text
                  .trim()
                  .toLowerCase();
              final bool inWarehouseMachines = machineItems.any(
                (e) => e.trim().toLowerCase() == currentKey,
              );
              _isSelectedNewMachineFromWarehouse = inWarehouseMachines;
              _syncSelectedMachineToCoreTable();
            }
          });
        } else {
          setState(() {
            _isLoadingWarehouse = false;
          });
        }
      } else {
        setState(() {
          _isLoadingWarehouse = false;
        });
      }
    } catch (_) {
      setState(() {
        _isLoadingWarehouse = false;
      });
    }
  }

  int get _currentTaskType =>
      int.tryParse(
        _bloc.taskModel?.type ?? _bloc.args['taskType']?.toString() ?? '',
      ) ??
      0;

  bool get _isMachineInstallTask {
    final type = _currentTaskType;
    return type == 4 || type == 9 || type == 11 || type == 12;
  }

  bool get _isNewInstallTask {
    final type = _currentTaskType;
    return type == 4 || type == 8 || type == 9 || type == 11 || type == 12;
  }

  bool get _isAssistantFilterInstallTask => _currentTaskType == 10;

  bool get _hasHistoryMachine => _listProducts.any(
    (sv) =>
        (sv.id ?? 0) != 0 &&
        (widget.isRent
            ? sv.orderTypeLabel == 'Thuê'
            : sv.orderTypeLabel == 'Bán'),
  );

  bool get _canAddNewMachineOnExistingTask =>
      !widget.isRent &&
      _hasHistoryMachine &&
      !_isNewInstallTask &&
      !_isAssistantFilterInstallTask;

  bool get _isSelectedNewMachineMode =>
      _canAddNewMachineOnExistingTask &&
      (_isAddingNewMachineForExistingTask ||
          (_currentSelectedProductValue == 0 &&
              currentSelectedProductAllValue.text.trim().isNotEmpty));

  bool get _isNewMachineMaintainMode =>
      !_isAssistantFilterInstallTask &&
      (_isNewInstallTask || !_hasHistoryMachine || _isSelectedNewMachineMode);

  void _enterAddNewMachineMode({bool openPicker = true}) {
    if (!_canAddNewMachineOnExistingTask) return;
    setState(() {
      if (!_isAddingNewMachineForExistingTask) {
        _previousSelectedProductValue = _currentSelectedProductValue;
        _previousAddressSP = addressCustomerControllerSP.text;
      }
      _isAddingNewMachineForExistingTask = true;
      _currentSelectedProductValue = 0;
      _editedCoreReplacementMonths.clear();
      _lastSyncedNewMachineName = '';
      addressCustomerControllerSP.clear();
      lstKeyValueMaintainCores.removeWhere((row) => !row.isOtherService);
      _syncMaintainScheduleWithReplacementCores();
    });
    if (openPicker) {
      _showNewProductPickerSheet();
    }
  }

  void _exitAddNewMachineMode() {
    setState(() {
      _isAddingNewMachineForExistingTask = false;
      currentSelectedProductAllValue.clear();
      _lastSyncedNewMachineName = '';
      _editedCoreReplacementMonths.clear();
      if (_previousSelectedProductValue != 0) {
        _currentSelectedProductValue = _previousSelectedProductValue;
        addressCustomerControllerSP.text = _previousAddressSP;
      }
      lstKeyValueMaintainCores.removeWhere((row) => !row.isOtherService);
      _autoFillReplacementCoreNames(onlyIfEmpty: false);
      _syncMaintainScheduleWithReplacementCores();
    });
  }

  List<OrderModel> _getDuplicateExistingMachines(String newMachineName) {
    final normalizedNew = _normalizeSearchText(newMachineName);
    if (normalizedNew.isEmpty) return const [];
    return _listProducts.where((sv) {
      if ((sv.id ?? 0) == 0 || sv.orderTypeLabel != 'Bán') return false;
      final existingName = _normalizeSearchText(
        sv.product?.name ?? sv.proad?.name ?? '',
      );
      return existingName.isNotEmpty && existingName == normalizedNew;
    }).toList();
  }

  bool get _isCoreConfigTask {
    final type = _currentTaskType;
    return type == 1 || type == 2 || type == 3;
  }

  bool get _isExistingMachineServiceTask {
    final type = _currentTaskType;
    return type == 1 ||
        type == 2 ||
        type == 3 ||
        type == 5 ||
        type == 7 ||
        type == 10;
  }

  int _getNextAvailableCoreNumber() {
    final Set<int> usedCores = {};
    for (final row in lstKeyValueCores) {
      if (!row.isOtherService) {
        usedCores.addAll(row.selectedCores);
      }
    }
    int candidate = 1;
    while (usedCores.contains(candidate)) {
      candidate++;
    }
    return candidate;
  }

  // int _getNextAvailableMaintainCoreNumber() {
  //   final Set<int> usedCores = {};
  //   for (final row in lstKeyValueMaintainCores) {
  //     if (!row.isOtherService) {
  //       usedCores.addAll(row.selectedCores);
  //     }
  //   }
  //   int candidate = 1;
  //   while (usedCores.contains(candidate)) {
  //     candidate++;
  //   }
  //   return candidate;
  // }

  bool _hadReplacementCores = false;
  bool _userRemovedRentVsbd = false;

  KeyValue _buildRentVsbdMaintainRow() {
    final String vsbdDate = _addMonths(
      DateTime.now(),
      3,
    ).toDateString(format: "dd/MM/yyyy");
    return KeyValue(
      TextEditingController(text: "Vệ sinh bảo dưỡng"),
      TextEditingController(text: vsbdDate),
      null,
      [],
      true,
    );
  }

  void _ensureRentVsbdRow() {
    if (!widget.isRent || _userRemovedRentVsbd) return;
    final bool hasVsbd = lstKeyValueMaintainCores.any(
      (row) =>
          row.isOtherService &&
          row.key.text.trim().toLowerCase() == 'vệ sinh bảo dưỡng',
    );
    if (!hasVsbd) {
      lstKeyValueMaintainCores.insert(0, _buildRentVsbdMaintainRow());
    }
  }

  bool get _hasReplacementCores =>
      _isNewMachineMaintainMode ||
      lstKeyValueCores.any(
        (row) => !row.isOtherService && row.selectedCores.isNotEmpty,
      );

  void _populateDefaultMaintainSchedule([String? defaultDate]) {
    final String dateStr =
        defaultDate ??
        (widget.isRent
            ? _addMonths(DateTime.now(), 3).toDateString(format: "dd/MM/yyyy")
            : DateTime.now()
                  .add(const Duration(days: 183))
                  .toDateString(format: "dd/MM/yyyy"));
    final KeyValue comboRow = KeyValue(
      TextEditingController(),
      TextEditingController(text: dateStr),
      null,
      [1, 2, 3],
      false,
    );
    comboRow.key.text = comboRow.corePositionLabel;
    lstKeyValueMaintainCores
      ..clear()
      ..add(
        KeyValue(
          TextEditingController(text: "Vệ sinh bảo dưỡng"),
          TextEditingController(text: dateStr),
          null,
          [],
          true,
        ),
      )
      ..add(comboRow);
  }

  String _lastSyncedNewMachineName = '';

  void _syncMaintainScheduleWithReplacementCores() {
    final bool hasCores = _hasReplacementCores;
    if (hasCores != _hadReplacementCores) {
      _hadReplacementCores = hasCores;
      if (!hasCores) {
        lstKeyValueMaintainCores.clear();
      } else if (lstKeyValueMaintainCores.isEmpty &&
          !_isNewMachineMaintainMode &&
          !_isExistingMachineServiceTask) {
        _populateDefaultMaintainSchedule();
      }
    }
    _syncMaintainCoresFromProductFilterCores();
    _syncMaintainCoresFromSelectedNewMachine();
    _ensureRentVsbdRow();
  }

  ProductModel? _getSelectedNewMachineProduct() {
    final String selectedName = currentSelectedProductAllValue.text.trim();
    if (selectedName.isEmpty) return null;
    final String normalizedName = selectedName.toLowerCase();
    for (final item in _listProductsAll) {
      if ((item.name ?? '').trim() == selectedName) {
        return item;
      }
    }
    final int? warehouseId = _ktvWarehouseProductIdByName[normalizedName];
    for (final item in _listProductsAll) {
      if ((warehouseId != null && warehouseId > 0 && item.id == warehouseId) ||
          (item.name ?? '').trim().toLowerCase() == normalizedName) {
        return item;
      }
    }
    return null;
  }

  int _getSelectedNewMachineProductId() {
    if (_isAssistantFilterInstallTask) return 0;
    final ProductModel? selectedProduct = _getSelectedNewMachineProduct();
    if (selectedProduct != null && (selectedProduct.id ?? 0) > 0) {
      return selectedProduct.id!;
    }
    final String selectedName = currentSelectedProductAllValue.text.trim();
    if (selectedName.isEmpty) return 0;
    return _ktvWarehouseProductIdByName[selectedName.toLowerCase()] ?? 0;
  }

  void _refreshNewMachineMaintainDates() {
    if (!_isNewMachineMaintainMode) return;
    final selectedProduct = _getSelectedNewMachineProduct();
    final List<ProductFilterCoresModel> cores =
        selectedProduct?.productFilterCores ?? [];
    if (cores.isEmpty) return;
    final String fallbackDate = DateTime.now()
        .add(const Duration(days: 183))
        .toDateString(format: "dd/MM/yyyy");

    for (final row in lstKeyValueMaintainCores) {
      if (row.isOtherService || row.selectedCores.isEmpty) continue;
      final int coreNumber = row.selectedCores.first;
      if (coreNumber < 1 || coreNumber > cores.length) continue;
      final core = cores[coreNumber - 1];
      final String? effectiveTime =
          _editedCoreReplacementMonths[coreNumber]?.toString() ??
          core.replacementTime;
      final DateTime? nextDate = _calculateNextDateFromReplacementTime(
        effectiveTime,
      );
      row.value.text = nextDate != null
          ? nextDate.toDateString(format: "dd/MM/yyyy")
          : fallbackDate;
    }
  }

  void _syncMaintainCoresFromSelectedNewMachine() {
    if (!_isNewMachineMaintainMode) return;
    final String selectedName = currentSelectedProductAllValue.text.trim();
    if (selectedName.isEmpty) {
      if (_lastSyncedNewMachineName.isNotEmpty) {
        _lastSyncedNewMachineName = '';
        _editedCoreReplacementMonths.clear();
        lstKeyValueMaintainCores.removeWhere((row) => !row.isOtherService);
      }
      _ensureRentVsbdRow();
      return;
    }

    final selectedProduct = _getSelectedNewMachineProduct();
    if (selectedProduct == null || selectedProduct.id == null) {
      _ensureRentVsbdRow();
      return;
    }
    if (selectedName == _lastSyncedNewMachineName) {
      _ensureRentVsbdRow();
      return;
    }

    _lastSyncedNewMachineName = selectedName;
    _editedCoreReplacementMonths.clear();
    final List<ProductFilterCoresModel> cores =
        selectedProduct.productFilterCores ?? [];
    final String fallbackDate = DateTime.now()
        .add(const Duration(days: 183))
        .toDateString(format: "dd/MM/yyyy");

    final List<KeyValue> preservedOtherRows = lstKeyValueMaintainCores
        .where((row) => row.isOtherService)
        .toList();

    lstKeyValueMaintainCores
      ..clear()
      ..addAll(preservedOtherRows);
    _ensureRentVsbdRow();
    for (int i = 0; i < cores.length; i++) {
      final core = cores[i];
      final int coreNumber = i + 1;
      final DateTime? nextDate = _calculateNextDateFromReplacementTime(
        core.replacementTime,
      );
      final String dateStr = nextDate != null
          ? nextDate.toDateString(format: "dd/MM/yyyy")
          : fallbackDate;
      final String rawCoreName = (core.name ?? '').trim();
      final String coreLabel = rawCoreName.isNotEmpty
          ? "Lõi số $coreNumber: $rawCoreName"
          : "Lõi số $coreNumber";
      lstKeyValueMaintainCores.add(
        KeyValue(
          TextEditingController(text: coreLabel),
          TextEditingController(text: dateStr),
          null,
          [coreNumber],
          false,
        ),
      );
    }
  }

  DateTime _addMonths(DateTime date, int months) {
    final int totalMonths = date.year * 12 + (date.month - 1) + months;
    final int targetYear = totalMonths ~/ 12;
    final int targetMonth = (totalMonths % 12) + 1;
    final int lastDayOfMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final int targetDay = date.day > lastDayOfMonth ? lastDayOfMonth : date.day;
    return DateTime(targetYear, targetMonth, targetDay);
  }

  DateTime? _calculateNextDateFromReplacementTime(String? rawTime) {
    final text = (rawTime ?? '').trim();
    if (text.isEmpty) return null;
    final int? parsed = int.tryParse(text);
    final int months =
        parsed ??
        (int.tryParse(RegExp(r'(\d+)').firstMatch(text)?.group(1) ?? '') ?? 0);
    if (months <= 0) return null;

    return _addMonths(DateTime.now(), months);
  }

  List<ProductFilterCoresModel> _getSelectedProductFilterCores() {
    if (_currentSelectedProductValue != 0) {
      final selectedOrder = _listProducts.firstWhere(
        (item) => item.id == _currentSelectedProductValue,
        orElse: () => OrderModel(),
      );
      return selectedOrder.productFilterCoresModel ?? [];
    }
    final selectedProduct = _getSelectedNewMachineProduct();
    return selectedProduct?.productFilterCores ?? [];
  }

  String? _resolveProductCoreName(List<int> selectedCores) {
    if (selectedCores.isEmpty) return null;
    final List<ProductFilterCoresModel> productCores =
        _getSelectedProductFilterCores();
    if (productCores.isEmpty) return null;
    final List<int> sortedCores = [...selectedCores]..sort();
    final List<String> names = [];
    for (final c in sortedCores) {
      if (c >= 1 && c <= productCores.length) {
        final String name = (productCores[c - 1].name ?? '').trim();
        if (name.isNotEmpty) {
          names.add(name);
        }
      }
    }
    if (names.isEmpty) return null;
    return names.join(', ');
  }

  int? _resolveProductCoreProductId(List<int> selectedCores, String coreName) {
    if (selectedCores.length == 1) {
      final List<ProductFilterCoresModel> productCores =
          _getSelectedProductFilterCores();
      final int coreIndex = selectedCores.first - 1;
      if (coreIndex >= 0 && coreIndex < productCores.length) {
        final int? filterProductId = int.tryParse(
          productCores[coreIndex].filterProductId?.toString() ?? '',
        );
        if (filterProductId != null && filterProductId > 0) {
          return filterProductId;
        }
      }
    }
    final int? warehouseId =
        _ktvWarehouseProductIdByName[coreName.trim().toLowerCase()];
    if (warehouseId != null && warehouseId > 0) {
      return warehouseId;
    }
    return null;
  }

  int? _resolveCoreItemProductId(KeyValue item) {
    final String rawName = item.key.text.trim();
    if (rawName.isEmpty) return null;
    const Set<String> serviceOptions = {
      'kiểm tra; vsbd; dịch vụ khác...',
      'thu tiền đơn thuê/đại lý',
    };
    if (serviceOptions.contains(rawName.toLowerCase())) {
      return null;
    }
    if (item.productId != null && item.productId! > 0) {
      return item.productId;
    }
    final int? warehouseId =
        _ktvWarehouseProductIdByName[rawName.toLowerCase()];
    if (warehouseId != null && warehouseId > 0) {
      return warehouseId;
    }
    return null;
  }

  void _applyProductCoreNameToRow(KeyValue row, {bool onlyIfEmpty = true}) {
    if (row.isOtherService || row.selectedCores.isEmpty) {
      return;
    }
    if (onlyIfEmpty && row.key.text.trim().isNotEmpty) {
      return;
    }
    final String? coreName = _resolveProductCoreName(row.selectedCores);
    if (coreName != null && coreName.isNotEmpty) {
      row.key.text = coreName;
      row.productId = _resolveProductCoreProductId(row.selectedCores, coreName);
    }
  }

  void _autoFillReplacementCoreNames({bool onlyIfEmpty = true}) {
    final bool hasDefaultCore = _getDefaultCoreName() != null;
    for (int i = 0; i < lstKeyValueCores.length; i++) {
      final bool isFixedFirstRow = hasDefaultCore && i == 0;
      final bool isFixedMachineRow = lstKeyValueCores[i].isFixedMachineRow;
      if (isFixedFirstRow || isFixedMachineRow) continue;
      _applyProductCoreNameToRow(lstKeyValueCores[i], onlyIfEmpty: onlyIfEmpty);
    }
  }

  List<String> _getMissingWarehouseItems(
    KeyValue row, {
    required bool isFixedFirstRow,
  }) {
    if (_isLoadingWarehouse || isFixedFirstRow) return const [];
    final String rawName = row.key.text.trim();
    if (rawName.isEmpty) return const [];
    const Set<String> serviceOptions = {
      'kiểm tra; vsbd; dịch vụ khác...',
      'thu tiền đơn thuê/đại lý',
    };
    final String lowerRaw = rawName.toLowerCase();
    if (serviceOptions.contains(lowerRaw)) return const [];

    final Set<String> warehouseSet = _ktvWarehouseCores
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();

    if (warehouseSet.contains(lowerRaw)) return const [];

    if (!row.isOtherService &&
        row.selectedCores.length > 1 &&
        rawName.contains(',')) {
      final parts = rawName
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      return parts
          .where((p) => !warehouseSet.contains(p.toLowerCase()))
          .toList();
    }

    return [rawName];
  }

  List<ProductFilterCoresModel> _getExistingSelectedProductCores() {
    if (_isNewMachineMaintainMode || _currentSelectedProductValue == 0) {
      return [];
    }
    final selectedOrder = _listProducts.firstWhere(
      (item) => item.id == _currentSelectedProductValue,
      orElse: () => OrderModel(),
    );
    return selectedOrder.productFilterCoresModel ?? [];
  }

  void _syncMaintainCoresFromProductFilterCores() {
    if (_isNewMachineMaintainMode) return;
    if (_currentSelectedProductValue == 0) {
      if (_isCoreConfigTask) {
        lstKeyValueMaintainCores.removeWhere((row) => !row.isOtherService);
      }
      _ensureRentVsbdRow();
      return;
    }

    final List<ProductFilterCoresModel> productCores =
        _getExistingSelectedProductCores();
    if (productCores.isEmpty) {
      if (_isCoreConfigTask) {
        lstKeyValueMaintainCores.removeWhere((row) => !row.isOtherService);
      }
      _ensureRentVsbdRow();
      return;
    }

    final Set<int> replacingCoreNumbers = {};
    for (final row in lstKeyValueCores) {
      if (!row.isOtherService &&
          row.key.text.trim().isNotEmpty &&
          row.selectedCores.isNotEmpty) {
        replacingCoreNumbers.addAll(row.selectedCores);
      }
    }

    final String todayStr = DateFormat("dd/MM/yyyy").format(DateTime.now());
    final String fallbackDate = DateTime.now()
        .add(const Duration(days: 183))
        .toDateString(format: "dd/MM/yyyy");

    final List<KeyValue> preservedOtherRows = lstKeyValueMaintainCores
        .where((row) => row.isOtherService)
        .toList();

    final List<KeyValue> syncedCoreRows = [];
    for (int i = 0; i < productCores.length; i++) {
      final core = productCores[i];
      final int coreNumber = i + 1;
      final bool isBeingReplaced = replacingCoreNumbers.contains(coreNumber);
      final int? editedMonths = _editedCoreReplacementMonths[coreNumber];
      final String? effectiveReplacementTime = editedMonths != null
          ? editedMonths.toString()
          : core.replacementTime;

      final String replaceDateStr;
      final String nextDateStr;
      if (isBeingReplaced) {
        replaceDateStr = todayStr;
        final DateTime? nextDate = _calculateNextDateFromReplacementTime(
          effectiveReplacementTime,
        );
        nextDateStr = nextDate != null
            ? nextDate.toDateString(format: "dd/MM/yyyy")
            : fallbackDate;
      } else {
        final DateTime? parsedStart = _parseCoreDate(core.startTime);
        replaceDateStr = parsedStart != null
            ? DateFormat("dd/MM/yyyy").format(parsedStart)
            : "";
        final DateTime? parsedEnd = _parseCoreDate(core.endTime);
        nextDateStr = parsedEnd != null
            ? DateFormat("dd/MM/yyyy").format(parsedEnd)
            : "";
      }

      final String rawCoreName = (core.name ?? '').trim();
      final String coreLabel = rawCoreName.isNotEmpty
          ? "Lõi số $coreNumber: $rawCoreName"
          : "Lõi số $coreNumber";

      syncedCoreRows.add(
        KeyValue(
          TextEditingController(text: coreLabel),
          TextEditingController(text: nextDateStr),
          null,
          [coreNumber],
          false,
          replaceDateStr,
        ),
      );
    }

    lstKeyValueMaintainCores
      ..clear()
      ..addAll(preservedOtherRows)
      ..addAll(syncedCoreRows);
    _ensureRentVsbdRow();
  }

  String? _getDefaultCoreName([int? type]) {
    final taskType = type ?? _currentTaskType;
    return taskType == 7
        ? "Hỗ trợ online"
        : (taskType == 8
              ? "Giao hàng"
              : (taskType == 5
                    ? "Chuyển máy"
                    : (taskType == 9
                          ? "Lắp máy lọc tổng"
                          : (taskType == 10
                                ? "Phụ lắp máy lọc tổng"
                                : (taskType == 11
                                      ? "Lắp máy đơn sàn (công 200k)"
                                      : (taskType == 4 || taskType == 12
                                            ? "Lắp máy mới"
                                            : null))))));
  }

  String _getSelectedMachineName() {
    if (currentSelectedProductAllValue.text.trim().isNotEmpty) {
      return currentSelectedProductAllValue.text.trim();
    }
    if (_currentSelectedProductValue != 0) {
      final selectedProd = _listProducts.where(
        (e) => e.id == _currentSelectedProductValue,
      );
      if (selectedProd.isNotEmpty) {
        final name =
            selectedProd.first.product?.name ?? selectedProd.first.proad?.name;
        if (name != null && name.trim().isNotEmpty) {
          return name.trim();
        }
      }
    }
    final modelName = _bloc.taskModel?.productInfo?.name?.trim();
    if (modelName != null && modelName.isNotEmpty) {
      return modelName;
    }
    return '';
  }

  void _syncSelectedMachineToCoreTable() {
    _syncMaintainCoresFromSelectedNewMachine();
    if (!_isMachineInstallTask) return;
    final String machineName = _getSelectedMachineName();
    final String defaultPrice = "0".toVND();
    final String? defaultCoreName = _getDefaultCoreName();

    if (lstKeyValueCores.isEmpty) {
      if (defaultCoreName != null) {
        lstKeyValueCores.add(
          KeyValue(
            TextEditingController(text: defaultCoreName),
            TextEditingController(text: defaultPrice),
            null,
            [],
            true,
          ),
        );
      }
    } else if (defaultCoreName != null) {
      lstKeyValueCores[0].isOtherService = true;
      if (lstKeyValueCores[0].key.text.isEmpty) {
        lstKeyValueCores[0].key.text = defaultCoreName;
      }
    }

    final int machineRowIndex = lstKeyValueCores.indexWhere(
      (row) => row.isFixedMachineRow,
    );
    final bool shouldShowMachineInMaterials =
        _isSelectedNewMachineFromWarehouse && machineName.isNotEmpty;

    if (!shouldShowMachineInMaterials) {
      if (machineRowIndex != -1) {
        lstKeyValueCores.removeAt(machineRowIndex);
        _recalculateTotal();
      }
      return;
    }

    final int? selectedMachineProductId = _getSelectedNewMachineProductId() > 0
        ? _getSelectedNewMachineProductId()
        : (_currentSelectedProductValue != 0
              ? _listProducts
                    .firstWhere(
                      (e) => e.id == _currentSelectedProductValue,
                      orElse: () => OrderModel(),
                    )
                    .product
                    ?.id
              : null);

    if (machineRowIndex == -1) {
      final int insertIndex = lstKeyValueCores.isNotEmpty ? 1 : 0;
      lstKeyValueCores.insert(
        insertIndex,
        KeyValue(
          TextEditingController(text: machineName),
          TextEditingController(text: defaultPrice),
          null,
          [],
          true,
          null,
          selectedMachineProductId,
          true,
        ),
      );
    } else {
      lstKeyValueCores[machineRowIndex].isOtherService = true;
      lstKeyValueCores[machineRowIndex].isFixedMachineRow = true;
      if (lstKeyValueCores[machineRowIndex].key.text != machineName) {
        lstKeyValueCores[machineRowIndex].key.text = machineName;
      }
      lstKeyValueCores[machineRowIndex].productId = selectedMachineProductId;
      if (lstKeyValueCores[machineRowIndex].value.text.isEmpty) {
        lstKeyValueCores[machineRowIndex].value.text = defaultPrice;
      }
    }
  }

  void _calculateEndDate() {
    if (_rentalDurationController.text.isNotEmpty) {
      try {
        int rentalDuration = int.parse(_rentalDurationController.text);
        if (rentalDuration < 3) return;
        setState(() {
          _selectedEndDate = DateTime.now().add(
            Duration(days: rentalDuration * 30),
          );
        });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vui lòng nhập số tháng hợp lệ.')),
        );
      }
    }
  }

  @override
  void dispose() {
    _bloc.close();
    lstKeyValueCores.clear();
    lstKeyValueMaintainCores.clear();
    _rentalDurationFocusNode.dispose();
    _noteController.dispose();
    _cashAmountController.dispose();
    _transferAmountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<StaffNewOrderBloc, StaffNewOrderState>(
      builder: _builder,
      listener: _listener,
    );
  }

  void _listener(BuildContext context, StaffNewOrderState state) {
    if (state is StaffNewOrderInitialState) {
      setState(() {
        subSavePointController.text = _bloc.subSavePoint.toString();
        final int taskType = _currentTaskType;
        final String? defaultCoreName = _getDefaultCoreName(taskType);
        final String defaultPrice = "0".toVND();
        final bool hasDefaultCore = defaultCoreName != null;
        if (hasDefaultCore) {
          if (lstKeyValueCores.isEmpty) {
            lstKeyValueCores.add(
              KeyValue(
                TextEditingController(text: defaultCoreName),
                TextEditingController(text: defaultPrice),
                null,
                [],
                true,
              ),
            );
          } else {
            lstKeyValueCores[0].key.text = defaultCoreName;
            lstKeyValueCores[0].isOtherService = true;
            if (lstKeyValueCores[0].value.text.isEmpty) {
              lstKeyValueCores[0].value.text = defaultPrice;
            }
          }
          if (_isMachineInstallTask) {
            _syncSelectedMachineToCoreTable();
            final int skipCount =
                lstKeyValueCores.any((e) => e.isFixedMachineRow) ? 2 : 1;
            if (lstKeyValueCores.length > skipCount &&
                lstKeyValueCores
                    .skip(skipCount)
                    .every((e) => e.key.text.isEmpty && e.value.text.isEmpty)) {
              lstKeyValueCores.removeRange(skipCount, lstKeyValueCores.length);
            }
          } else {
            if (lstKeyValueCores.length > 1 &&
                lstKeyValueCores
                    .skip(1)
                    .every((e) => e.key.text.isEmpty && e.value.text.isEmpty)) {
              lstKeyValueCores.removeRange(1, lstKeyValueCores.length);
            }
          }
        } else {
          for (int i = 0; i < lstKeyValueCores.length; i++) {
            if (!lstKeyValueCores[i].isOtherService &&
                !lstKeyValueCores[i].hasCorePositionSelected) {
              lstKeyValueCores[i].selectedCores = [i + 1];
            }
          }
        }
        _syncMaintainScheduleWithReplacementCores();
        _recalculateTotal();
        final bool isNewInstall =
            taskType == 4 ||
            taskType == 8 ||
            taskType == 9 ||
            taskType == 11 ||
            taskType == 12;
        final bool isExcludedFromProductAutoFill =
            !_isAssistantFilterInstallTask &&
            (isNewInstall || _bloc.orderDetail?.subType == '1');
        if (isExcludedFromProductAutoFill) {
          _currentSelectedProductValue = 0;
          if (currentSelectedProductAllValue.text.isEmpty &&
              _bloc.taskModel?.productInfo?.name != null &&
              _bloc.taskModel!.productInfo!.name!.isNotEmpty) {
            currentSelectedProductAllValue.text =
                _bloc.taskModel!.productInfo!.name!;
            _syncSelectedMachineToCoreTable();
          }
        } else {
          _currentSelectedProductValue =
              int.tryParse(_bloc.taskModel?.productId ?? "") ??
              _bloc.taskModel?.productInfo?.id ??
              0;
        }
        _isLoading = _bloc.isLoading;
        addressCustomerController.text =
            _bloc.taskModel?.customer?.address ?? '';
        addressCustomerControllerSP.text =
            _bloc.taskModel?.productInfo?.address ?? '';
      });
    }
    if (state is StaffNewOrderGetListProductsSuccessState) {
      _listProducts.clear();
      _listProducts.add(
        OrderModel(
          id: 0,
          product: MachineModel(id: 0, name: "--Chọn sản phẩm--"),
        ),
      );

      // Filter products based on orderDetail type
      int orderDetailType = _bloc.orderDetail?.type != null
          ? int.tryParse(_bloc.orderDetail!.type!) ?? 0
          : 0;

      for (var element in _bloc.listProducts) {
        if (element.product != null) {
          bool shouldAdd = false;
          if (orderDetailType == 1) {
            shouldAdd = element.orderTypeLabel == 'Bán';
          } else if (orderDetailType == 3) {
            shouldAdd = element.orderTypeLabel == 'Thuê';
          } else {
            shouldAdd = true;
          }

          if (shouldAdd) {
            _listProducts.add(element);
          }
        }
      }
      setState(() {
        _isLoading = _bloc.isLoading;
        _autoFillReplacementCoreNames(onlyIfEmpty: true);
        _syncMaintainCoresFromProductFilterCores();
        _syncMaintainCoresFromSelectedNewMachine();
      });
    }
    if (state is StaffNewOrderGetListProductsAllSuccessState) {
      _listProductsAll.clear();
      for (var element in _bloc.listProductsAll) {
        _listProductsAll.add(element);
      }
      setState(() {
        _isLoading = _bloc.isLoading;
        _autoFillReplacementCoreNames(onlyIfEmpty: true);
        _syncMaintainCoresFromProductFilterCores();
        _syncMaintainCoresFromSelectedNewMachine();
      });
    }
    if (state is StaffCreateOrderCoresFailState) {
      context.showSnackBarSuccess("Đã xảy ra lỗi");
      setState(() {
        _isLoading = _bloc.isLoading;
        _syncMaintainCoresFromProductFilterCores();
        _syncMaintainCoresFromSelectedNewMachine();
      });
    }
    if (state is StaffCreateOrderCoresSuccessState) {
      setState(() {
        _isLoading = false;
      });
      if (widget.isRent &&
          _bloc.taskModel?.ktvCollections?.hasPending == true) {
        _handlePostCompleteKtvCollection();
      } else if (!widget.isRent &&
          (_bloc.paymentType == 2 || _bloc.paymentType == 3) &&
          state.orderPayment?.qrUrl != null &&
          state.orderPayment!.qrUrl!.isNotEmpty) {
        Navigator.pushReplacementNamed(
          context,
          Routes.staffQrPaymentScreen,
          arguments: {'order': state.order, 'orderPayment': state.orderPayment},
        );
      } else {
        _goToOrderManager();
      }
    }
    if (state is ServiceScreenUploadImageFailedState) {
      context.showSnackBar("Upload ảnh lỗi!");
      setState(() {
        _isLoading = _bloc.isLoading;
        _syncMaintainCoresFromProductFilterCores();
        _syncMaintainCoresFromSelectedNewMachine();
      });
    }
    if (state is ServiceScreenUploadImageSuccessState) {
      for (var element in state.paths) {
        _listPath.add(element);
      }
      setState(() {
        _isLoading = _bloc.isLoading;
        _syncMaintainCoresFromProductFilterCores();
        _syncMaintainCoresFromSelectedNewMachine();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ảnh đã được lưu thành công!')),
      );
    } else if (state is ServiceScreenUploadImageFailedState) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(state.message)));
    }
    if (state is StaffNewOrderUploadPaymentProofSuccessState) {
      if (state.paymentStatus == 0) {
        context.showSnackBarSuccess("Đã ghi nhận khách chưa thanh toán");
      } else {
        context.showSnackBarSuccess("Đã lưu ảnh bill thanh toán");
      }
      _goToOrderManager();
    }
    if (state is StaffNewOrderUploadPaymentProofFailState) {
      context.showSnackBar(state.message);
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _goToOrderManager() {
    Navigator.pushNamedAndRemoveUntil(
      context,
      Routes.orderManagerScreen,
      (route) => route.isFirst,
    );
  }

  Future<void> _handlePostCompleteKtvCollection() async {
    final collections = _bloc.taskModel?.ktvCollections;
    if (collections == null || !collections.hasPending) {
      _goToOrderManager();
      return;
    }
    final shouldCollect = await showPostCompleteKtvCollectionPrompt(
      context,
      customerName: _bloc.taskModel?.customer?.username ?? '',
      collections: collections,
    );
    if (!mounted) return;
    if (shouldCollect) {
      await openTaskKtvCollectionFlow(context, collections, onlyPending: true);
    }
    if (mounted) {
      _goToOrderManager();
    }
  }

  Widget _builder(BuildContext context, StaffNewOrderState state) {
    return Listener(
      onPointerDown: (PointerDownEvent event) =>
          FocusManager.instance.primaryFocus?.unfocus(),
      child: SafeArea(
        child: Scaffold(
          backgroundColor: const Color(0xFFF4F6F8),
          appBar: MyAppBar(title: "Tạo hóa đơn", isBackNavigation: true),
          body: LoadingIndicator(
            isLoading: _isLoading,
            child: ListView(
              addRepaintBoundaries: false,
              padding: const EdgeInsets.only(bottom: 16.0, top: 4.0),
              children: [
                if (widget.isRent)
                  TaskKtvCollectionReminderBanner(
                    collections: _bloc.taskModel?.ktvCollections,
                  ),
                _buildCard(
                  children: [
                    _buildSectionTitle(
                      'Thông tin khách hàng',
                      Icons.person_outline,
                      trailing: _bloc.isTaskLongDistance == true
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFFECACA),
                                ),
                              ),
                              child: const Text(
                                'Đơn xa',
                                style: TextStyle(
                                  color: ColorUtil.red,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            )
                          : null,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _bloc.taskModel?.customer?.username ?? '',
                            style: const TextStyle(
                              color: ColorUtil.raisinBlack,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _bloc.taskModel?.customer?.phone ?? '',
                          style: const TextStyle(
                            color: ColorUtil.bangladeshGreen,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: Color(0xFFF1F5F9), height: 16),
                    _buildInputRow(
                      'Địa chỉ khách',
                      _buildTextFieldWrapper(
                        TextField(
                          controller: addressCustomerController,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 10),
                            hintText: 'Nhập địa chỉ khách hàng...',
                          ),
                        ),
                      ),
                    ),
                    _buildInputRow(
                      'Vị trí lắp đặt',
                      _buildTextFieldWrapper(
                        TextField(
                          controller: addressCustomerControllerSP,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 10),
                            hintText: 'Nhập vị trí lắp đặt...',
                          ),
                        ),
                      ),
                      bottomPadding: 0,
                      isRequired: true,
                    ),
                  ],
                ),

                Builder(
                  builder: (context) {
                    final bool hasHistoryMachine = _hasHistoryMachine;
                    final bool isNewInstallTask = _isNewInstallTask;
                    final bool isAssistantInstallTask =
                        _isAssistantFilterInstallTask;
                    final bool canToggleNewMachine =
                        _canAddNewMachineOnExistingTask;
                    final bool isAddingNewMode = _isSelectedNewMachineMode;

                    // Khách cũ (có lịch sử máy): Lắp máy, Lắp lọc tổng (thợ chính), Lắp máy đơn sàn, Lắp máy và thay thế ẩn chọn sp cũ;
                    // Lắp lọc tổng (thợ phụ): chỉ chọn máy có sẵn của khách (sau khi thợ chính tạo máy mới), không cho thêm máy mới;
                    // các loại công việc khác (đơn bán) mặc định hiện chọn sp cũ và cho phép KTV chuyển sang thêm máy mới nếu cần.
                    // Khách mới (không có lịch sử máy): ẩn chọn sp cũ, chỉ hiện chọn sp mới (trừ thợ phụ lắp lọc tổng).
                    final bool hasLockedOldProduct =
                        _hasPreassignedRentProduct &&
                        _currentSelectedProductValue != 0;
                    final bool hasLockedNewProduct =
                        _hasPreassignedRentProduct &&
                        _currentSelectedProductValue == 0 &&
                        currentSelectedProductAllValue.text.trim().isNotEmpty;
                    final bool showOldProductField = isAssistantInstallTask
                        ? hasHistoryMachine
                        : (hasLockedOldProduct
                              ? true
                              : (hasLockedNewProduct
                                    ? false
                                    : (hasHistoryMachine &&
                                          !isNewInstallTask &&
                                          !isAddingNewMode)));
                    final bool showNewProductField = isAssistantInstallTask
                        ? false
                        : (hasLockedNewProduct
                              ? true
                              : (hasLockedOldProduct
                                    ? false
                                    : (!hasHistoryMachine ||
                                          isNewInstallTask ||
                                          isAddingNewMode)));
                    final bool showAssistantMissingMachineNotice =
                        isAssistantInstallTask && !hasHistoryMachine;

                    if (!showOldProductField &&
                        !showNewProductField &&
                        !showAssistantMissingMachineNotice) {
                      return const SizedBox.shrink();
                    }

                    final List<OrderModel> duplicateExistingMachines =
                        isAddingNewMode
                        ? _getDuplicateExistingMachines(
                            currentSelectedProductAllValue.text,
                          )
                        : const [];

                    return _buildCard(
                      children: [
                        _buildSectionTitle(
                          'Thông tin sản phẩm',
                          Icons.inventory_2_outlined,
                          trailing: canToggleNewMachine
                              ? InkWell(
                                  onTap: isAddingNewMode
                                      ? _exitAddNewMachineMode
                                      : () => _enterAddNewMachineMode(),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isAddingNewMode
                                          ? const Color(0xFFF1F5F9)
                                          : ColorUtil.bangladeshGreen
                                                .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: isAddingNewMode
                                            ? Colors.grey.shade300
                                            : ColorUtil.bangladeshGreen
                                                  .withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          isAddingNewMode
                                              ? Icons.swap_horiz_rounded
                                              : Icons.add_rounded,
                                          size: 15,
                                          color: isAddingNewMode
                                              ? ColorUtil.raisinBlack
                                              : ColorUtil.bangladeshGreen,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          isAddingNewMode
                                              ? 'Chọn máy đã có'
                                              : 'Thêm máy mới',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: isAddingNewMode
                                                ? ColorUtil.raisinBlack
                                                : ColorUtil.bangladeshGreen,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : null,
                        ),
                        if (isAddingNewMode)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 16,
                                  color: Color(0xFF1D4ED8),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Máy thêm mới sẽ tự động được tạo vào danh sách máy của khách khi hoàn tất đơn.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF1E40AF),
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (showAssistantMissingMachineNotice)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFFDE68A),
                              ),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  size: 17,
                                  color: Color(0xFFD97706),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Khách hàng chưa có máy trong hệ thống. Vui lòng đợi thợ chính tạo đơn lắp máy mới trước rồi chọn máy có sẵn của khách.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF92400E),
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (showOldProductField)
                          _buildInputRow(
                            'CHỌN SẢN PHẨM ĐÃ CÓ',
                            _buildDropdownFieldPruducts(),
                            bottomPadding: showNewProductField ? 10 : 0,
                          ),
                        if (showNewProductField)
                          _buildInputRow(
                            'CHỌN SẢN PHẨM THÊM MỚI',
                            _selectNewProduct(),
                            bottomPadding: duplicateExistingMachines.isNotEmpty
                                ? 10
                                : 0,
                          ),
                        if (duplicateExistingMachines.isNotEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFFDE68A),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  size: 17,
                                  color: Color(0xFFD97706),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Khách đã có máy này${duplicateExistingMachines.map((e) => (e.address ?? '').trim()).where((a) => a.isNotEmpty).isNotEmpty ? ' tại: ${duplicateExistingMachines.map((e) => (e.address ?? '').trim()).where((a) => a.isNotEmpty).join(', ')}' : ''}. Vui lòng ghi rõ Vị trí lắp đặt để phân biệt hoặc chọn lại máy đã có.',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF92400E),
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
                if (widget.isRent && _showRentalDetails)
                  _buildCard(
                    children: [
                      _buildSectionTitle(
                        'Chi tiết thuê',
                        Icons.calendar_month_outlined,
                      ),
                      _buildInputRow(
                        'Thời gian thuê (Tháng)',
                        _buildTextFieldWrapper(
                          TextField(
                            controller: _rentalDurationController,
                            focusNode: _rentalDurationFocusNode,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                              hintText: 'Tối thiểu 3 tháng...',
                            ),
                          ),
                        ),
                        bottomPadding: 0,
                      ),
                    ],
                  ),
                _itemFilterCoreTable(),
                _buildCard(
                  children: [
                    _buildInputRow(
                      'Ghi chú',
                      _buildTextFieldWrapper(
                        TextField(
                          controller: _noteController,
                          minLines: 2,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 10),
                            hintText: 'Nhập ghi chú...',
                          ),
                        ),
                      ),
                      bottomPadding: 0,
                    ),
                  ],
                ),
                _buildSelectedMachineCoresSection(),
                if (!_isExistingMachineServiceTask || _isNewMachineMaintainMode)
                  _itemFilterCoreMaintainTable(),
                if (!widget.isRent)
                  _buildCard(
                    padding: EdgeInsets.zero,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: const BoxDecoration(
                          color: ColorUtil.bangladeshGreen,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Text(
                              "Thanh toán",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildInfoRow(
                              'Tổng tiền',
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  _bloc.total.toString().toVND(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            _buildInputRow(
                              'Chiết khấu',
                              _buildTextFieldWrapper(
                                TextField(
                                  controller: chietKhauController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: const InputDecoration(
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    hintText:
                                        'Nhập số tiền chiết khấu (VNĐ)...',
                                  ),
                                  onChanged: (text) {
                                    if (text.isNotEmpty) {
                                      var moneyText = text
                                          .replaceAll(".", "")
                                          .replaceAll("đ", "")
                                          .nonBreaking
                                          .trim();
                                      int money = int.tryParse(moneyText) ?? 0;
                                      if (money > _bloc.total) {
                                        context.showSnackBar(
                                          "Chiết khấu không được vượt quá tổng tiền!",
                                        );
                                        setState(() {
                                          String formattedText = _bloc.total
                                              .toString()
                                              .toVND();
                                          chietKhauController
                                              .value = TextEditingValue(
                                            text: formattedText,
                                            selection: TextSelection.collapsed(
                                              offset: formattedText.length > 2
                                                  ? formattedText.length - 2
                                                  : formattedText.length,
                                            ),
                                          );
                                          _recalculateTotal();
                                        });
                                      } else {
                                        setState(() {
                                          String formattedText = moneyText
                                              .toVND();
                                          chietKhauController
                                              .value = TextEditingValue(
                                            text: formattedText,
                                            selection: TextSelection.collapsed(
                                              offset: formattedText.length > 2
                                                  ? formattedText.length - 2
                                                  : formattedText.length,
                                            ),
                                          );
                                          _recalculateTotal();
                                        });
                                      }
                                    } else {
                                      setState(() {
                                        _recalculateTotal();
                                      });
                                    }
                                  },
                                ),
                              ),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _buildInputRow(
                                    'Trừ tích điểm',
                                    _buildTextFieldWrapper(
                                      TextField(
                                        controller: subSavePointController,
                                        style: const TextStyle(
                                          color: ColorUtil.red,
                                        ),
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                        ],
                                        decoration: const InputDecoration(
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding: EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          hintText: 'Điểm trừ...',
                                        ),
                                        onChanged: (text) {
                                          if (text.isNotEmpty) {
                                            int subPoints =
                                                int.tryParse(text) ?? 0;
                                            var chietkhau =
                                                chietKhauController.text;
                                            int discount =
                                                int.tryParse(
                                                  chietkhau
                                                      .replaceAll(".", "")
                                                      .replaceAll("đ", "")
                                                      .nonBreaking
                                                      .trim(),
                                                ) ??
                                                0;
                                            int maxAllowedPointsValue =
                                                _bloc.total - discount;
                                            if (maxAllowedPointsValue < 0) {
                                              maxAllowedPointsValue = 0;
                                            }
                                            int maxAllowedPoints =
                                                maxAllowedPointsValue ~/ 1000;

                                            if (subPoints >
                                                _bloc.subSavePoint) {
                                              context.showSnackBar(
                                                "Không đủ điểm!",
                                              );
                                              setState(() {
                                                subSavePointController.text =
                                                    _bloc.subSavePoint
                                                        .toString();
                                                _recalculateTotal();
                                              });
                                            } else if (subPoints >
                                                maxAllowedPoints) {
                                              context.showSnackBar(
                                                "Số điểm trừ không được vượt quá số tiền thanh toán!",
                                              );
                                              setState(() {
                                                subSavePointController.text =
                                                    maxAllowedPoints.toString();
                                                _recalculateTotal();
                                              });
                                            } else {
                                              setState(() {
                                                _recalculateTotal();
                                              });
                                            }
                                          } else {
                                            setState(() {
                                              _recalculateTotal();
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                    bottomPadding: 10,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _buildInputRow(
                                    'Thuế VAT (%)',
                                    _buildTextFieldWrapper(
                                      TextField(
                                        controller: _vatController,
                                        style: const TextStyle(
                                          color: ColorUtil.red,
                                        ),
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                        ],
                                        decoration: const InputDecoration(
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding: EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          hintText: '% VAT...',
                                        ),
                                        onChanged: (text) {
                                          setState(() {
                                            _recalculateTotal();
                                          });
                                        },
                                      ),
                                    ),
                                    bottomPadding: 10,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Tổng thanh toán',
                                        style: TextStyle(
                                          color: ColorUtil.raisinBlack,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        _bloc.totalPay.toString().toVND(),
                                        style: const TextStyle(
                                          color: ColorUtil.red,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Tích điểm',
                                        style: TextStyle(
                                          color: ColorUtil.spanishGray,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      Text(
                                        _bloc.savePoint.toString(),
                                        style: const TextStyle(
                                          color: ColorUtil.bangladeshGreen,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Hình thức thanh toán:',
                              style: TextStyle(
                                color: ColorUtil.raisinBlack,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(child: _paymentItem('Tiền mặt', 1)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _paymentItem('Chuyển khoản', 2),
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: _paymentItem('Cả 2', 3)),
                              ],
                            ),
                            if (_bloc.paymentType == 2) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFBFDBFE),
                                  ),
                                ),
                                child: const Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.qr_code_2_outlined,
                                      color: Color(0xFF2563EB),
                                      size: 20,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Sau khi tạo đơn thành công, hệ thống sẽ hiển thị mã QR chuyển khoản. Kỹ thuật viên cho khách quét QR, sau đó chụp bill để kế toán kiểm tra.',
                                        style: TextStyle(
                                          color: Color(0xFF1E3A8A),
                                          fontSize: 13,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (_bloc.paymentType == 3) ...[
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _cashAmountController,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        CurrencyInputFormatter(),
                                      ],
                                      decoration: const InputDecoration(
                                        labelText: 'Tiền mặt',
                                        hintText: 'Số tiền mặt',
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 12,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.all(
                                            Radius.circular(12),
                                          ),
                                        ),
                                        suffixText: 'đ',
                                      ),
                                      onChanged: (val) {
                                        final cleanVal = val
                                            .replaceAll('.', '')
                                            .trim();
                                        final parsed =
                                            double.tryParse(cleanVal) ?? 0.0;
                                        final transferStr =
                                            _transferAmountController.text
                                                .replaceAll('.', '')
                                                .trim();
                                        final transfer =
                                            double.tryParse(transferStr) ?? 0.0;
                                        final maxCash =
                                            (_bloc.totalPay - transfer).clamp(
                                              0.0,
                                              _bloc.totalPay,
                                            );
                                        if (parsed > maxCash) {
                                          final formatted =
                                              NumberFormat.decimalPattern(
                                                'vi_VN',
                                              ).format(maxCash);
                                          _cashAmountController
                                              .value = TextEditingValue(
                                            text: formatted,
                                            selection: TextSelection.collapsed(
                                              offset: formatted.length,
                                            ),
                                          );
                                        }
                                        setState(() {});
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _transferAmountController,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        CurrencyInputFormatter(),
                                      ],
                                      decoration: const InputDecoration(
                                        labelText: 'Chuyển khoản',
                                        hintText: 'Số tiền CK',
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 12,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.all(
                                            Radius.circular(12),
                                          ),
                                        ),
                                        suffixText: 'đ',
                                      ),
                                      onChanged: (val) {
                                        final cleanVal = val
                                            .replaceAll('.', '')
                                            .trim();
                                        final parsed =
                                            double.tryParse(cleanVal) ?? 0.0;
                                        final cashStr = _cashAmountController
                                            .text
                                            .replaceAll('.', '')
                                            .trim();
                                        final cash =
                                            double.tryParse(cashStr) ?? 0.0;
                                        final maxTransfer =
                                            (_bloc.totalPay - cash).clamp(
                                              0.0,
                                              _bloc.totalPay,
                                            );
                                        if (parsed > maxTransfer) {
                                          final formatted =
                                              NumberFormat.decimalPattern(
                                                'vi_VN',
                                              ).format(maxTransfer);
                                          _transferAmountController
                                              .value = TextEditingValue(
                                            text: formatted,
                                            selection: TextSelection.collapsed(
                                              offset: formatted.length,
                                            ),
                                          );
                                        }
                                        setState(() {});
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFBFDBFE),
                                  ),
                                ),
                                child: const Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.qr_code_2_outlined,
                                      color: Color(0xFF2563EB),
                                      size: 20,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Sau khi tạo đơn thành công, hệ thống sẽ hiển thị mã QR chuyển khoản. Kỹ thuật viên cho khách quét QR, sau đó chụp bill để kế toán kiểm tra.',
                                        style: TextStyle(
                                          color: Color(0xFF1E3A8A),
                                          fontSize: 13,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                _buildSectionMedia(),
                ButtonWidget(
                  onTap: () {
                    if (widget.isRent) {
                      _bloc.paymentType = 1;
                    } else {
                      if (_bloc.totalPay == 0 &&
                          (_bloc.paymentType == null ||
                              _bloc.paymentType == 0)) {
                        _bloc.paymentType = 1;
                      }
                      if (_bloc.totalPay > 0 &&
                          (_bloc.paymentType == null ||
                              _bloc.paymentType == 0)) {
                        context.showSnackBar(
                          'Vui lòng chọn hình thức thanh toán',
                        );
                        return;
                      }
                    }
                    if (addressCustomerControllerSP.text.trim().isEmpty) {
                      context.showSnackBar('Vui lòng nhập vị trí lắp đặt');
                      return;
                    }
                    final int selectedNewProductId =
                        _getSelectedNewMachineProductId();
                    if (_isAssistantFilterInstallTask &&
                        _currentSelectedProductValue == 0) {
                      context.showSnackBar(
                        'Vui lòng chọn máy có sẵn của khách (sau khi thợ chính đã tạo máy mới)',
                      );
                      return;
                    }
                    if (_currentSelectedProductValue == 0 &&
                        selectedNewProductId == 0) {
                      context.showSnackBar('Vui lòng chọn sản phẩm');
                      return;
                    }
                    if (widget.isRent && _showRentalDetails) {
                      final int? rentalMonths = int.tryParse(
                        _rentalDurationController.text.trim(),
                      );
                      if (rentalMonths == null || rentalMonths < 3) {
                        context.showSnackBar(
                          'Thời gian thuê tối thiểu là 3 tháng',
                        );
                        return;
                      }
                    }
                    _syncSelectedMachineToCoreTable();
                    List<OrderFilterCoreModel> lst1 = [];
                    List<OrderFilterCoreModel> lst2 = [];
                    for (var item in lstKeyValueCores) {
                      if (item.key.text.isNotEmpty) {
                        if (!item.hasCorePositionSelected) {
                          context.showSnackBar(
                            'Vui lòng chọn vị trí lõi / combo cho vật tư ${item.key.text}',
                          );
                          return;
                        }
                        String priceValue = "0";
                        if (!widget.isRent) {
                          String priceText = item.value.text.trim();
                          if (priceText.isEmpty) {
                            context.showSnackBar(
                              'Vui lòng nhập thành tiền cho vật tư ${item.key.text}',
                            );
                            return;
                          }
                          priceValue = priceText
                              .replaceAll(".", "")
                              .replaceAll("đ", "")
                              .nonBreaking
                              .trim();
                        }
                        int qty = int.tryParse(item.quantity.text.trim()) ?? 1;
                        if (qty <= 0) qty = 1;
                        lst1.add(
                          OrderFilterCoreModel(
                            name: item.key.text,
                            price: priceValue,
                            quantity: qty,
                            coreNumber: item.coreNumberValue,
                            coreProductId: _resolveCoreItemProductId(item),
                          ),
                        );
                      }
                    }
                    for (var item in lstKeyValueMaintainCores) {
                      if (item.key.text.isNotEmpty) {
                        lst2.add(
                          OrderFilterCoreModel(
                            name: item.key.text,
                            replaceDate: item.replaceDate,
                            replaceDatePromise: item.value.text,
                            coreNumber: "0",
                          ),
                        );
                      }
                    }
                    if (lst1.isEmpty) {
                      context.showSnackBar('Chưa nhập chi tiết lần thay lõi');
                      return;
                    }

                    if (!widget.isRent && _bloc.paymentType == 3) {
                      final cash =
                          double.tryParse(
                            _cashAmountController.text
                                .replaceAll('.', '')
                                .trim(),
                          ) ??
                          0.0;
                      final transfer =
                          double.tryParse(
                            _transferAmountController.text
                                .replaceAll('.', '')
                                .trim(),
                          ) ??
                          0.0;
                      if ((cash + transfer - _bloc.totalPay).abs() > 0.01) {
                        context.showSnackBar(
                          'Tổng số tiền mặt và chuyển khoản phải bằng tổng tiền thanh toán (${_bloc.totalPay.toString().toVND()})',
                        );
                        return;
                      }
                    }

                    final bool hasNewProduct = selectedNewProductId > 0;
                    final int taskType =
                        int.tryParse(
                          _bloc.taskModel?.type ??
                              _bloc.args['taskType']?.toString() ??
                              '',
                        ) ??
                        0;
                    final int calculatedSubType;
                    if (taskType == 7) {
                      calculatedSubType = 4;
                    } else if (taskType == 8) {
                      calculatedSubType = 5;
                    } else if (taskType == 9) {
                      calculatedSubType = 6;
                    } else if (taskType == 10) {
                      calculatedSubType = 7;
                    } else if (taskType == 11) {
                      calculatedSubType = 8;
                    } else if (taskType == 12) {
                      calculatedSubType = 9;
                    } else if (taskType == 5 ||
                        (hasNewProduct && taskType == 4)) {
                      calculatedSubType = 1;
                    } else if (_bloc.totalPay != 0) {
                      calculatedSubType = 2;
                    } else {
                      calculatedSubType = 3;
                    }

                    String? productName;
                    if (_currentSelectedProductValue != 0) {
                      final selectedProd = _listProducts.where(
                        (e) => e.id == _currentSelectedProductValue,
                      );
                      if (selectedProd.isNotEmpty) {
                        productName = selectedProd.first.product?.name;
                      }
                      productName ??= _bloc.taskModel?.productInfo?.name;
                    }

                    String? newProductName;
                    final ProductModel? selectedNewProduct =
                        _getSelectedNewMachineProduct();
                    if (hasNewProduct &&
                        (selectedNewProduct?.name ?? '').trim().isNotEmpty) {
                      newProductName = selectedNewProduct!.name!.trim();
                    } else if (currentSelectedProductAllValue.text
                        .trim()
                        .isNotEmpty) {
                      newProductName = currentSelectedProductAllValue.text
                          .trim();
                    }

                    billData = BillData(
                      usernameId: _bloc.taskModel?.customer?.id,
                      saleId: _bloc.taskModel?.saleId,
                      name: _bloc.taskModel?.customer?.username ?? '',
                      address: addressCustomerController.text,
                      addressSP: addressCustomerControllerSP.text,
                      phone: _bloc.taskModel?.customer?.phone ?? '',
                      productId: _currentSelectedProductValue,
                      newProductId: selectedNewProductId,
                      productName: productName,
                      newProductName: newProductName,
                      subType: calculatedSubType,
                      lstNew: lst1,
                      lstMaintain: lst2,
                      total: widget.isRent ? 0 : _bloc.total,
                      discount: widget.isRent
                          ? 0
                          : (int.tryParse(
                                  chietKhauController.text
                                      .replaceAll(".", "")
                                      .replaceAll("đ", "")
                                      .nonBreaking
                                      .trim(),
                                ) ??
                                0),
                      vat: widget.isRent
                          ? 0
                          : (int.tryParse(_vatController.text) ?? 0),
                      totalPay: widget.isRent ? 0 : _bloc.totalPay,
                      savePoint: widget.isRent ? 0 : _bloc.savePoint,
                      subSavePoint:
                          widget.isRent ||
                              (_bloc.total == 0 && _bloc.totalPay == 0)
                          ? 0
                          : (int.tryParse(subSavePointController.text) ?? 0),
                      paymentType: widget.isRent ? 1 : _bloc.paymentType!,
                      images: _listPath,
                      staff: _bloc.taskModel?.staff?.username,
                      ghichu: _noteController.text,
                      isLongDistance: _bloc.isTaskLongDistance,
                    );

                    Navigator.pushNamed(
                      context,
                      Routes.billScreen,
                      arguments: billData,
                    ).then(
                      (value) => {
                        if (value != null && value is List<File>)
                          {
                            setState(() {
                              _bloc.add(StaffNewOrderUploadImageEvent(value));
                            }),
                          }
                        else
                          {context.showSnackBar('Chưa lưu ảnh hóa đơn')},
                      },
                    );
                  },
                  padding: const EdgeInsets.symmetric(vertical: 12.0),
                  borderRadius: BorderRadius.circular(12),
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                  color: ColorUtil.bangladeshGreen,
                  child: const Text(
                    "Hóa đơn điện tử",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (App.instance.userApp?.isUserRole() == true)
                  ButtonWidget(
                    onTap: () {
                      if (App.instance.userApp?.isUserRole() != true) return;
                      if (_isLoading) return;
                      if (widget.isRent) {
                        _bloc.paymentType = 1;
                      } else {
                        if (_bloc.totalPay == 0 &&
                            (_bloc.paymentType == null ||
                                _bloc.paymentType == 0)) {
                          _bloc.paymentType = 1;
                        }
                        if (_bloc.totalPay > 0 &&
                            (_bloc.paymentType == null ||
                                _bloc.paymentType == 0)) {
                          context.showSnackBar(
                            'Vui lòng chọn hình thức thanh toán',
                          );
                          return;
                        }
                      }
                      final now = DateTime.now().millisecondsSinceEpoch;
                      if (now - _lastClickTime < 2000) return;
                      _lastClickTime = now;
                      if (addressCustomerControllerSP.text.trim().isEmpty) {
                        context.showSnackBar('Vui lòng nhập vị trí lắp đặt');
                        return;
                      }
                      final int selectedNewProductId =
                          _getSelectedNewMachineProductId();
                      if (_isAssistantFilterInstallTask &&
                          _currentSelectedProductValue == 0) {
                        context.showSnackBar(
                          'Vui lòng chọn máy có sẵn của khách (sau khi thợ chính đã tạo máy mới)',
                        );
                        return;
                      }
                      if (_currentSelectedProductValue == 0 &&
                          selectedNewProductId == 0) {
                        context.showSnackBar('Vui lòng chọn sản phẩm');
                        return;
                      }
                      if (widget.isRent && _showRentalDetails) {
                        final int? rentalMonths = int.tryParse(
                          _rentalDurationController.text.trim(),
                        );
                        if (rentalMonths == null || rentalMonths < 3) {
                          context.showSnackBar(
                            'Thời gian thuê tối thiểu là 3 tháng',
                          );
                          return;
                        }
                      }
                      _bloc.total =
                          int.tryParse(
                            _bloc.total
                                .toString()
                                .replaceAll(".", "")
                                .replaceAll("đ", "")
                                .nonBreaking
                                .trim(),
                          ) ??
                          0;
                      _bloc.chietKhau =
                          int.tryParse(
                            chietKhauController.text
                                .replaceAll(".", "")
                                .replaceAll("đ", "")
                                .nonBreaking
                                .trim(),
                          ) ??
                          0;
                      _bloc.subSavePoint =
                          int.tryParse(
                            subSavePointController.text
                                .replaceAll(".", "")
                                .replaceAll("đ", "")
                                .nonBreaking
                                .trim(),
                          ) ??
                          0;
                      _bloc.totalPay =
                          int.tryParse(
                            _bloc.totalPay
                                .toString()
                                .replaceAll(".", "")
                                .replaceAll("đ", "")
                                .nonBreaking
                                .trim(),
                          ) ??
                          0;
                      _bloc.savePoint = _bloc.savePoint;
                      if (_bloc.totalPay < 0) {
                        context.showSnackBar('Tổng thanh toán không được âm');
                        return;
                      }
                      _syncSelectedMachineToCoreTable();
                      List<OrderFilterCoreModel> lst1 = [];
                      for (var item in lstKeyValueCores) {
                        if (item.key.text.isNotEmpty) {
                          if (!item.hasCorePositionSelected) {
                            context.showSnackBar(
                              'Vui lòng chọn vị trí lõi / combo cho vật tư ${item.key.text}',
                            );
                            return;
                          }
                          String priceValue = "0";
                          if (!widget.isRent) {
                            String priceText = item.value.text.trim();
                            if (priceText.isEmpty) {
                              context.showSnackBar(
                                'Vui lòng nhập thành tiền cho vật tư ${item.key.text}',
                              );
                              return;
                            }
                            priceValue = priceText
                                .replaceAll(".", "")
                                .replaceAll("đ", "")
                                .nonBreaking
                                .trim();
                          }
                          int qty =
                              int.tryParse(item.quantity.text.trim()) ?? 1;
                          if (qty <= 0) qty = 1;
                          lst1.add(
                            OrderFilterCoreModel(
                              name: item.key.text,
                              price: priceValue,
                              quantity: qty,
                              coreNumber: item.coreNumberValue,
                              coreProductId: _resolveCoreItemProductId(item),
                            ),
                          );
                        }
                      }

                      if (lst1.isEmpty) {
                        context.showSnackBar('Chưa nhập chi tiết lần thay lõi');
                        return;
                      }

                      if (_listPath.isEmpty) {
                        context.showSnackBar('Vui lòng lưu ảnh!');
                        return;
                      }

                      if (!widget.isRent && _bloc.paymentType == 3) {
                        final cash =
                            double.tryParse(
                              _cashAmountController.text
                                  .replaceAll('.', '')
                                  .trim(),
                            ) ??
                            0.0;
                        final transfer =
                            double.tryParse(
                              _transferAmountController.text
                                  .replaceAll('.', '')
                                  .trim(),
                            ) ??
                            0.0;
                        if ((cash + transfer - _bloc.totalPay).abs() > 0.01) {
                          context.showSnackBar(
                            'Tổng số tiền mặt và chuyển khoản phải bằng tổng tiền thanh toán (${_bloc.totalPay.toString().toVND()})',
                          );
                          return;
                        }
                      }

                      final bool hasNewProduct = selectedNewProductId > 0;
                      final int taskType =
                          int.tryParse(
                            _bloc.taskModel?.type ??
                                _bloc.args['taskType']?.toString() ??
                                '',
                          ) ??
                          0;
                      final int subType;
                      if (taskType == 7) {
                        subType = 4;
                      } else if (taskType == 8) {
                        subType = 5;
                      } else if (taskType == 9) {
                        subType = 6;
                      } else if (taskType == 10) {
                        subType = 7;
                      } else if (taskType == 11) {
                        subType = 8;
                      } else if (taskType == 12) {
                        subType = 9;
                      } else if (taskType == 5 ||
                          (hasNewProduct && taskType == 4)) {
                        subType = 1;
                      } else if (_bloc.totalPay != 0) {
                        subType = 2;
                      } else {
                        subType = 3;
                      }

                      List<Map<String, dynamic>>? productFilterCoresPayload;
                      if (_currentSelectedProductValue == 0 &&
                          _isNewMachineMaintainMode) {
                        final selectedNewProduct =
                            _getSelectedNewMachineProduct();
                        final cores =
                            selectedNewProduct?.productFilterCores ?? [];
                        if (cores.isNotEmpty) {
                          productFilterCoresPayload = List.generate(
                            cores.length,
                            (i) {
                              final core = cores[i];
                              final int coreNumber = i + 1;
                              final String replacementTime =
                                  (_editedCoreReplacementMonths[coreNumber]
                                              ?.toString() ??
                                          core.replacementTime ??
                                          '')
                                      .trim();
                              return {
                                'id': core.id,
                                'filter_product_id': core.filterProductId,
                                'replacement_time': replacementTime,
                              };
                            },
                          );
                        }
                      }

                      _bloc.add(
                        StaffCreateOrderEvent(
                          _currentSelectedProductValue,
                          selectedNewProductId,
                          lst1,
                          const [],
                          widget.isRent ? 0 : _bloc.total,
                          widget.isRent
                              ? 0
                              : (int.tryParse(
                                      chietKhauController.text
                                          .replaceAll(".", "")
                                          .replaceAll("đ", "")
                                          .nonBreaking
                                          .trim(),
                                    ) ??
                                    0),
                          widget.isRent ||
                                  (_bloc.total == 0 && _bloc.totalPay == 0)
                              ? 0
                              : (int.tryParse(subSavePointController.text) ??
                                    0),
                          widget.isRent ? 0 : _bloc.totalPay,
                          widget.isRent ? 0 : _bloc.savePoint,
                          widget.isRent ? 1 : _bloc.paymentType!,
                          widget.isRent || _vatController.text.isEmpty
                              ? '0'
                              : _vatController.text,
                          _listPath,
                          addressCustomerController.text,
                          addressCustomerControllerSP.text,
                          widget.isRent ? _rentalDurationController.text : '0',
                          '0',
                          '0',
                          widget.isRent ? _selectedEndDate : DateTime.now(),
                          _noteController.text,
                          subType,
                          cashAmount: !widget.isRent && _bloc.paymentType == 3
                              ? (double.tryParse(
                                      _cashAmountController.text
                                          .replaceAll('.', '')
                                          .trim(),
                                    ) ??
                                    0.0)
                              : null,
                          transferAmount:
                              !widget.isRent && _bloc.paymentType == 3
                              ? (double.tryParse(
                                      _transferAmountController.text
                                          .replaceAll('.', '')
                                          .trim(),
                                    ) ??
                                    0.0)
                              : null,
                          machineSellerId: _bloc.taskModel?.machineSellerId,
                          productFilterCores: productFilterCoresPayload,
                        ),
                      );
                    },
                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                    borderRadius: BorderRadius.circular(12),
                    margin: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                    color: Colors.blue,
                    child: Text(
                      !widget.isRent &&
                              (_bloc.paymentType == 2 || _bloc.paymentType == 3)
                          ? "TẠO ĐƠN & HIỂN THỊ QR"
                          : "HOÀN THÀNH",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionMedia() {
    return _buildCard(
      children: [
        _buildSectionTitle('Đính kèm', Icons.attach_file_outlined),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.cloud_upload_outlined,
                      color: Colors.blue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Tải ảnh/video lên để kỹ thuật xem xét (tối đa 15 ảnh, video < 15s).',
                      style: TextStyle(
                        color: ColorUtil.spanishGray,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 104,
                width: double.infinity,
                child: ListView.builder(
                  itemCount: _listPath.length + 1,
                  shrinkWrap: true,
                  scrollDirection: Axis.horizontal,
                  itemBuilder: (BuildContext context, int index) {
                    return index < _listPath.length
                        ? _buildItemMedia(_listPath[index])
                        : _buildDefaultItemMedia();
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDefaultItemMedia() {
    return GestureDetector(
      onTap: _showModalBottomSheetMedia,
      child: Container(
        height: 104,
        width: 96,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(
            color: Colors.grey.shade300,
            width: 1,
            style: BorderStyle.solid,
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_photo_alternate_outlined,
              color: Colors.grey,
              size: 32,
            ),
            SizedBox(height: 8),
            Text('Thêm', style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildItemMedia(String path) {
    return Row(
      children: [
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8.0),
              child: ImageUtil.loadNetWorkImage(
                url: "$protocol${AppConfig.instance.values.apiUrl}$path",
                width: 120,
                height: 200,
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: GestureDetector(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey,
                    borderRadius: BorderRadius.circular(60),
                  ),
                  child: const Icon(
                    Icons.delete,
                    color: Colors.white,
                    size: 25,
                  ),
                ),
                onTap: () {
                  setState(() {
                    _listPath.remove(path);
                    _bloc.paths.remove(path);
                  });
                },
              ),
            ),
          ],
        ),
        const SizedBox(width: 5.0),
      ],
    );
  }

  String _normalizeSearchText(String text) {
    final lower = text.toLowerCase().trim();
    const withDiacritics =
        'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ';
    const withoutDiacritics =
        'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';
    final buffer = StringBuffer();
    for (int i = 0; i < lower.length; i++) {
      final ch = lower[i];
      final idx = withDiacritics.indexOf(ch);
      buffer.write(idx >= 0 ? withoutDiacritics[idx] : ch);
    }
    return buffer.toString();
  }

  Widget _buildProductSelectorTrigger({
    required IconData leadingIcon,
    required String placeholder,
    required String? selectedTitle,
    String? selectedSubtitle,
    int? coreCount,
    required VoidCallback onTap,
    VoidCallback? onClear,
    bool isLocked = false,
    bool isLoading = false,
  }) {
    final bool hasSelection =
        selectedTitle != null && selectedTitle.trim().isNotEmpty;

    return Material(
      color: hasSelection ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: (isLocked || isLoading)
            ? null
            : () {
                FocusManager.instance.primaryFocus?.unfocus();
                onTap();
              },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasSelection
                  ? ColorUtil.bangladeshGreen.withValues(alpha: 0.5)
                  : Colors.grey.shade300,
              width: hasSelection ? 1.2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: hasSelection
                      ? ColorUtil.bangladeshGreen.withValues(alpha: 0.14)
                      : Colors.grey.shade200.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  leadingIcon,
                  size: 20,
                  color: hasSelection
                      ? ColorUtil.bangladeshGreen
                      : Colors.grey.shade600,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      hasSelection
                          ? selectedTitle.trim()
                          : (isLoading
                                ? 'Đang tải danh sách sản phẩm...'
                                : placeholder),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: hasSelection
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: hasSelection
                            ? ColorUtil.raisinBlack
                            : Colors.grey.shade500,
                        height: 1.3,
                      ),
                    ),
                    if (hasSelection &&
                        ((selectedSubtitle != null &&
                                selectedSubtitle.trim().isNotEmpty) ||
                            (coreCount != null && coreCount > 0))) ...[
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (coreCount != null && coreCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: ColorUtil.bangladeshGreen.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '$coreCount lõi',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: ColorUtil.bangladeshGreen,
                                ),
                              ),
                            ),
                          if (selectedSubtitle != null &&
                              selectedSubtitle.trim().isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 13,
                                  color: Colors.grey.shade600,
                                ),
                                const SizedBox(width: 2),
                                Flexible(
                                  child: Text(
                                    selectedSubtitle.trim(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (isLoading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: ColorUtil.bangladeshGreen,
                  ),
                )
              else ...[
                if (hasSelection && onClear != null && !isLocked)
                  InkWell(
                    onTap: onClear,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ),
                Icon(
                  isLocked
                      ? Icons.lock_outline_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: isLocked ? 18 : 22,
                  color: isLocked
                      ? Colors.grey.shade500
                      : (hasSelection
                            ? ColorUtil.bangladeshGreen
                            : Colors.grey.shade500),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownFieldPruducts() {
    final List<OrderModel> selectableProducts = _listProducts.where((sv) {
      if ((sv.id ?? 0) == 0) return false;
      if (widget.isRent) {
        return sv.orderTypeLabel == 'Thuê';
      } else {
        return sv.orderTypeLabel == 'Bán';
      }
    }).toList();

    OrderModel? selectedOrder;
    for (final item in selectableProducts) {
      if (item.id == _currentSelectedProductValue) {
        selectedOrder = item;
        break;
      }
    }

    final bool isLocked =
        _hasPreassignedRentProduct && _currentSelectedProductValue != 0;
    final String? selectedName = selectedOrder != null
        ? (selectedOrder.product?.name ?? selectedOrder.proad?.name ?? '')
        : (isLocked ? _bloc.taskModel?.productInfo?.name : null);
    final String? selectedAddress =
        selectedOrder?.address ??
        (isLocked ? _bloc.taskModel?.productInfo?.address : null);
    final int? coreCount = selectedOrder?.productFilterCoresModel?.length;

    return _buildProductSelectorTrigger(
      leadingIcon: Icons.inventory_2_outlined,
      placeholder: 'Chọn sản phẩm đã có...',
      selectedTitle: selectedName,
      selectedSubtitle: selectedAddress,
      coreCount: coreCount,
      isLocked: isLocked,
      isLoading: _bloc.isLoadingProducts,
      onTap: () => _showOldProductPickerSheet(selectableProducts),
      onClear: (selectedOrder != null && !isLocked)
          ? () {
              setState(() {
                _currentSelectedProductValue = 0;
                _editedCoreReplacementMonths.clear();
                _syncMaintainCoresFromProductFilterCores();
              });
            }
          : null,
    );
  }

  void _showOldProductPickerSheet(List<OrderModel> products) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return _SearchableProductSheet<OrderModel>(
          title: 'Chọn sản phẩm đã có',
          searchHint: 'Tìm theo tên máy hoặc vị trí lắp đặt...',
          items: products,
          initialHeightFactor: 0.82,
          autofocus: false,
          bottomAction: _canAddNewMachineOnExistingTask
              ? InkWell(
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _enterAddNewMachineMode();
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: ColorUtil.bangladeshGreen.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: ColorUtil.bangladeshGreen.withValues(
                          alpha: 0.35,
                        ),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_circle_outline_rounded,
                          size: 18,
                          color: ColorUtil.bangladeshGreen,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Không thấy máy này? Thêm máy mới',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: ColorUtil.bangladeshGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
          matchesQuery: (sv, normalizedQuery) {
            final name = _normalizeSearchText(
              sv.product?.name ?? sv.proad?.name ?? '',
            );
            final address = _normalizeSearchText(sv.address ?? '');
            return name.contains(normalizedQuery) ||
                address.contains(normalizedQuery);
          },
          normalizeText: _normalizeSearchText,
          itemBuilder: (context, sv) {
            final bool isSelected = sv.id == _currentSelectedProductValue;
            final String name = sv.product?.name ?? sv.proad?.name ?? '';
            final String address = sv.address?.trim() ?? '';
            final int coresLen = sv.productFilterCoresModel?.length ?? 0;

            return Material(
              color: isSelected ? const Color(0xFFF0FDF4) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () {
                  setState(() {
                    _currentSelectedProductValue = sv.id ?? 0;
                    _editedCoreReplacementMonths.clear();
                    if (_currentSelectedProductValue != 0) {
                      currentSelectedProductAllValue.text = '';
                      addressCustomerControllerSP.text = sv.address ?? '';
                      _autoFillReplacementCoreNames(onlyIfEmpty: false);
                      _syncMaintainCoresFromProductFilterCores();
                    }
                  });
                  Navigator.pop(sheetContext);
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? ColorUtil.bangladeshGreen
                          : Colors.grey.shade200,
                      width: isSelected ? 1.4 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isSelected
                                    ? ColorUtil.bangladeshGreen
                                    : ColorUtil.raisinBlack,
                                height: 1.3,
                              ),
                            ),
                            if (address.isNotEmpty || coresLen > 0) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (coresLen > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: ColorUtil.bangladeshGreen
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '$coresLen lõi',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: ColorUtil.bangladeshGreen,
                                        ),
                                      ),
                                    ),
                                  if (address.isNotEmpty)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.location_on_outlined,
                                          size: 13,
                                          color: Colors.grey.shade600,
                                        ),
                                        const SizedBox(width: 2),
                                        Flexible(
                                          child: Text(
                                            address,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isSelected)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: ColorUtil.bangladeshGreen,
                          size: 22,
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  DateTime? _parseCoreDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty || dateStr.contains("-0001")) {
      return null;
    }
    return DateTime.tryParse(dateStr);
  }

  String _formatCoreDate(String? dateStr) {
    final parsed = _parseCoreDate(dateStr);
    if (parsed != null) {
      return DateFormat("dd/MM/yyyy").format(parsed);
    }
    if (dateStr == null || dateStr.isEmpty || dateStr.contains("-0001")) {
      return "Chưa có";
    }
    return dateStr;
  }

  Widget _buildSelectedMachineCoresSection() {
    if (_currentSelectedProductValue == 0) {
      return const SizedBox.shrink();
    }

    final selectedOrder = _listProducts.firstWhere(
      (item) => item.id == _currentSelectedProductValue,
      orElse: () => OrderModel(),
    );
    final List<ProductFilterCoresModel> cores =
        selectedOrder.productFilterCoresModel ?? [];
    if (cores.isEmpty) {
      return const SizedBox.shrink();
    }

    final DateTime today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    final Set<int> replacingCoreNumbers = {};
    for (final row in lstKeyValueCores) {
      if (!row.isOtherService &&
          row.key.text.trim().isNotEmpty &&
          row.selectedCores.isNotEmpty) {
        replacingCoreNumbers.addAll(row.selectedCores);
      }
    }

    return _buildCard(
      padding: EdgeInsets.zero,
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _isMachineCoresExpanded = !_isMachineCoresExpanded;
            });
          },
          borderRadius: _isMachineCoresExpanded
              ? const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                )
              : BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: ColorUtil.bangladeshGreen,
              borderRadius: _isMachineCoresExpanded
                  ? const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    )
                  : BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Danh sách hẹn lịch",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "${cores.length} lõi",
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      _isMachineCoresExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 22,
                      color: Colors.white,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_isMachineCoresExpanded) ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: cores.length,
            separatorBuilder: (_, _) => Divider(
              height: 1,
              indent: 12,
              endIndent: 12,
              color: Colors.grey.shade200,
            ),
            itemBuilder: (context, index) {
              final core = cores[index];
              final int coreNumber = index + 1;
              final bool isBeingReplaced = replacingCoreNumbers.contains(
                coreNumber,
              );
              final String coreName = (core.name ?? '').trim().isNotEmpty
                  ? core.name!.trim()
                  : "Lõi số $coreNumber";
              final int? editedMonths =
                  _editedCoreReplacementMonths[coreNumber];
              final bool isCycleEdited = editedMonths != null;
              final String? effectiveReplacementTime = isCycleEdited
                  ? editedMonths.toString()
                  : core.replacementTime;
              final String cycleText =
                  (effectiveReplacementTime ?? '').trim().isNotEmpty
                  ? "${effectiveReplacementTime!.trim()} tháng"
                  : "Chưa cài đặt";
              final DateTime? calculatedNextDate = isBeingReplaced
                  ? _calculateNextDateFromReplacementTime(
                      effectiveReplacementTime,
                    )
                  : null;
              final DateTime? parsedEndDate =
                  calculatedNextDate ?? _parseCoreDate(core.endTime);
              final bool isOverdue =
                  parsedEndDate != null && parsedEndDate.isBefore(today);
              final String lastDateText = isBeingReplaced
                  ? DateFormat("dd/MM/yyyy").format(today)
                  : _formatCoreDate(core.startTime);
              final String nextDateText = calculatedNextDate != null
                  ? DateFormat("dd/MM/yyyy").format(calculatedNextDate)
                  : _formatCoreDate(core.endTime);

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          constraints: const BoxConstraints(minWidth: 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isBeingReplaced
                                ? ColorUtil.bangladeshGreen
                                : ColorUtil.bangladeshGreen.withValues(
                                    alpha: 0.1,
                                  ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            "Lõi $coreNumber",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: isBeingReplaced
                                  ? Colors.white
                                  : ColorUtil.bangladeshGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            coreName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: ColorUtil.raisinBlack,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 13,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            "Ngày thay: $lastDateText",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: [
                          InkWell(
                            onTap: () => _showEditCoreCycleSheet(
                              coreNumber,
                              coreName,
                              effectiveReplacementTime,
                            ),
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isCycleEdited
                                    ? ColorUtil.bangladeshGreen.withValues(
                                        alpha: 0.12,
                                      )
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: isCycleEdited
                                      ? ColorUtil.bangladeshGreen.withValues(
                                          alpha: 0.4,
                                        )
                                      : Colors.grey.shade300,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.autorenew_rounded,
                                    size: 13,
                                    color: isCycleEdited
                                        ? ColorUtil.bangladeshGreen
                                        : Colors.grey.shade600,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Chu kỳ: $cycleText",
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isCycleEdited
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                      color: isCycleEdited
                                          ? ColorUtil.bangladeshGreen
                                          : Colors.grey.shade700,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 12,
                                    color: isCycleEdited
                                        ? ColorUtil.bangladeshGreen
                                        : Colors.grey.shade500,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isOverdue
                                  ? const Color(0xFFFEF2F2)
                                  : ColorUtil.bangladeshGreen.withValues(
                                      alpha: 0.08,
                                    ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isOverdue
                                    ? const Color(0xFFFECACA)
                                    : ColorUtil.bangladeshGreen.withValues(
                                        alpha: 0.2,
                                      ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.event_available_outlined,
                                  size: 13,
                                  color: isOverdue
                                      ? const Color(0xFFDC2626)
                                      : ColorUtil.bangladeshGreen,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  "Tiếp theo: $nextDateText",
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: isOverdue
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: isOverdue
                                        ? const Color(0xFFDC2626)
                                        : ColorUtil.raisinBlack,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  void _showEditCoreCycleSheet(
    int coreNumber,
    String coreName,
    String? currentRawTime,
  ) {
    final TextEditingController cycleController = TextEditingController(
      text: (currentRawTime ?? '').replaceAll(RegExp(r'[^0-9]'), ''),
    );
    final List<int> quickMonths = [3, 6, 9, 12, 18, 24, 36];
    final bool hasCustomEdit = _editedCoreReplacementMonths.containsKey(
      coreNumber,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final int? currentVal = int.tryParse(cycleController.text.trim());
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Sửa chu kỳ thay • Lõi $coreNumber",
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: ColorUtil.raisinBlack,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              coreName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: ColorUtil.spanishGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Chọn nhanh (tháng)",
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: ColorUtil.raisinBlack,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: quickMonths.map((m) {
                      final bool selected = currentVal == m;
                      return ChoiceChip(
                        label: Text("$m tháng"),
                        selected: selected,
                        selectedColor: ColorUtil.bangladeshGreen.withValues(
                          alpha: 0.15,
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: selected
                              ? ColorUtil.bangladeshGreen
                              : ColorUtil.raisinBlack,
                        ),
                        onSelected: (_) {
                          setModalState(() {
                            cycleController.text = m.toString();
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: cycleController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setModalState(() {}),
                    decoration: InputDecoration(
                      labelText: "Số tháng chu kỳ",
                      hintText: "Nhập số tháng (VD: 6, 12, 24)...",
                      suffixText: "tháng",
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: ColorUtil.bangladeshGreen,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (hasCustomEdit) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setState(() {
                                _editedCoreReplacementMonths.remove(coreNumber);
                                _syncMaintainCoresFromProductFilterCores();
                                _refreshNewMachineMaintainDates();
                              });
                              Navigator.pop(sheetContext);
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: ColorUtil.raisinBlack,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text("Mặc định"),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: () {
                            final int? months = int.tryParse(
                              cycleController.text.trim(),
                            );
                            if (months == null || months <= 0) {
                              context.showSnackBar(
                                "Vui lòng nhập số tháng hợp lệ (> 0)",
                              );
                              return;
                            }
                            setState(() {
                              _editedCoreReplacementMonths[coreNumber] = months;
                              _syncMaintainCoresFromProductFilterCores();
                              _refreshNewMachineMaintainDates();
                            });
                            Navigator.pop(sheetContext);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ColorUtil.bangladeshGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            "Áp dụng",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _itemFilterCoreTable() {
    return Column(
      children: [
        _buildCard(
          padding: EdgeInsets.zero,
          children: [_tableCoreReplacement()],
        ),
        _buildCard(padding: EdgeInsets.zero, children: [_tableOtherServices()]),
      ],
    );
  }

  Widget _itemFilterCoreMaintainTable() {
    return _buildCard(
      padding: EdgeInsets.zero,
      children: [_tableActionMaintain()],
    );
  }

  void _addCoreReplacementRow() {
    setState(() {
      final int nextCoreNum = _getNextAvailableCoreNumber();
      final KeyValue newRow = KeyValue(
        TextEditingController(),
        TextEditingController(),
        null,
        [nextCoreNum],
        false,
      );
      _applyProductCoreNameToRow(newRow, onlyIfEmpty: true);
      lstKeyValueCores.add(newRow);
      _syncMaintainScheduleWithReplacementCores();
    });
  }

  void _addOtherServiceRow() {
    setState(() {
      lstKeyValueCores.add(
        KeyValue(
          TextEditingController(),
          TextEditingController(),
          null,
          [],
          true,
        ),
      );
    });
  }

  Widget _tableCoreReplacement() {
    final List<int> coreIndices = [];
    for (int i = 0; i < lstKeyValueCores.length; i++) {
      if (!lstKeyValueCores[i].isOtherService) {
        coreIndices.add(i);
      }
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: ColorUtil.bangladeshGreen,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Lõi lọc thay thế",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      "Chọn số lõi để cập nhật ngày hẹn lịch",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => _scanQrCodeReplacement(isOtherService: false),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.qr_code_scanner,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _addCoreReplacementRow,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (coreIndices.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Column(
              children: [
                Text(
                  "Chưa có lõi lọc thay thế",
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _addCoreReplacementRow,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text("Thêm lõi thay thế"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ColorUtil.bangladeshGreen,
                    side: BorderSide(
                      color: ColorUtil.bangladeshGreen.withValues(alpha: 0.5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          ...List.generate(coreIndices.length, (displayIdx) {
            final int actualIndex = coreIndices[displayIdx];
            return _buildReplacementRowItem(
              actualIndex: actualIndex,
              displayIndex: displayIdx,
              isCoreConfigMode: true,
              isReadOnlyRow: false,
              isFixedFirstRow: false,
              isFixedMachineRow: false,
            );
          }),
      ],
    );
  }

  Widget _tableOtherServices() {
    final List<int> otherIndices = [];
    for (int i = 0; i < lstKeyValueCores.length; i++) {
      if (lstKeyValueCores[i].isOtherService) {
        otherIndices.add(i);
      }
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: Color(0xFF334155),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Phụ kiện, vật tư khác & Dịch vụ",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      "Kiểm tra, VSBD, phụ kiện không phải lõi",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => _scanQrCodeReplacement(isOtherService: true),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.qr_code_scanner,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _addOtherServiceRow,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (otherIndices.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Column(
              children: [
                Text(
                  "Chưa có phụ kiện / dịch vụ (Kiểm tra, VSBD, khác...)",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _addOtherServiceRow,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text("Thêm phụ kiện / dịch vụ"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF334155),
                    side: BorderSide(
                      color: const Color(0xFF334155).withValues(alpha: 0.45),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          ...List.generate(otherIndices.length, (displayIdx) {
            final int actualIndex = otherIndices[displayIdx];
            final bool hasDefaultCore = _getDefaultCoreName() != null;
            final bool isFixedFirstRow = hasDefaultCore && actualIndex == 0;
            final bool isFixedMachineRow =
                lstKeyValueCores[actualIndex].isFixedMachineRow;
            final bool isReadOnlyRow = isFixedFirstRow || isFixedMachineRow;
            return _buildReplacementRowItem(
              actualIndex: actualIndex,
              displayIndex: displayIdx,
              isCoreConfigMode: false,
              isReadOnlyRow: isReadOnlyRow,
              isFixedFirstRow: isFixedFirstRow,
              isFixedMachineRow: isFixedMachineRow,
              isAccessoryRow: true,
            );
          }),
      ],
    );
  }

  Widget _buildReplacementRowItem({
    required int actualIndex,
    required int displayIndex,
    required bool isCoreConfigMode,
    required bool isReadOnlyRow,
    required bool isFixedFirstRow,
    required bool isFixedMachineRow,
    bool isAccessoryRow = false,
  }) {
    final int i = actualIndex;
    final KeyValue currentItem = lstKeyValueCores[i];
    final bool hasPos = currentItem.hasCorePositionSelected;
    final bool isComboPos =
        !currentItem.isOtherService && currentItem.selectedCores.length > 1;
    final List<String> missingWarehouseItems = _getMissingWarehouseItems(
      currentItem,
      isFixedFirstRow: isFixedFirstRow,
    );
    final bool isMissingFromWarehouse = missingWarehouseItems.isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: displayIndex.isEven ? Colors.white : const Color(0xFFFAFAFA),
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isCoreConfigMode) ...[
            // Hàng 1: Chọn vị trí lõi / Combo + Nút xoá
            SizedBox(
              height: 40,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _showCorePositionSelector(context, i),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: hasPos
                              ? const Color(0xFFF0FDF4)
                              : const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: hasPos
                                ? ColorUtil.bangladeshGreen.withValues(
                                    alpha: 0.45,
                                  )
                                : const Color(
                                    0xFFF59E0B,
                                  ).withValues(alpha: 0.6),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: ColorUtil.bangladeshGreen.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                "${displayIndex + 1}",
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: ColorUtil.bangladeshGreen,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              hasPos
                                  ? (isComboPos
                                        ? Icons.widgets_outlined
                                        : Icons.filter_alt_outlined)
                                  : Icons.tune_rounded,
                              size: 17,
                              color: hasPos
                                  ? ColorUtil.bangladeshGreen
                                  : const Color(0xFFD97706),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                hasPos
                                    ? currentItem.corePositionLabel
                                    : 'Chọn số lõi / Combo thay thế...',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: hasPos
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: hasPos
                                      ? ColorUtil.bangladeshGreen
                                      : const Color(0xFFB45309),
                                ),
                              ),
                            ),
                            if (hasPos) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: ColorUtil.bangladeshGreen.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  isComboPos
                                      ? '${currentItem.selectedCores.length} lõi'
                                      : 'Lõi lẻ',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: ColorUtil.bangladeshGreen,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                            ],
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: hasPos
                                  ? ColorUtil.bangladeshGreen
                                  : const Color(0xFFD97706),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      setState(() {
                        lstKeyValueCores.removeAt(i);
                        _syncMaintainScheduleWithReplacementCores();
                        _recalculateTotal();
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: Color(0xFFDC2626),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          // Ô chọn tên lõi / vật tư trong kho
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: _isLoadingWarehouse
                      ? Container(
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : isMissingFromWarehouse
                      ? InkWell(
                          onTap: isReadOnlyRow
                              ? (isFixedMachineRow
                                    ? () {
                                        context.showSnackBar(
                                          'Vui lòng chọn máy ở mục "Thông tin sản phẩm"',
                                        );
                                      }
                                    : null)
                              : () {
                                  _showCoreSearchSelector(context, i);
                                },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 46),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFFF59E0B),
                              ),
                            ),
                            child: Row(
                              children: [
                                isCoreConfigMode
                                    ? const Icon(
                                        Icons.inventory_2_outlined,
                                        size: 18,
                                        color: Color(0xFFD97706),
                                      )
                                    : Container(
                                        width: 22,
                                        height: 22,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: const Color(
                                            0xFFF59E0B,
                                          ).withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          "${displayIndex + 1}",
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFFD97706),
                                          ),
                                        ),
                                      ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        lstKeyValueCores[i].key.text,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: ColorUtil.raisinBlack,
                                          height: 1.2,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Row(
                                        children: [
                                          Icon(
                                            Icons.warning_amber_rounded,
                                            size: 12,
                                            color: Color(0xFFD97706),
                                          ),
                                          SizedBox(width: 3),
                                          Expanded(
                                            child: Text(
                                              'Sản phẩm không có trong kho cá nhân của KTV',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w500,
                                                color: Color(0xFFB45309),
                                                height: 1.2,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (!isReadOnlyRow &&
                                    lstKeyValueCores[i]
                                        .key
                                        .text
                                        .isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  InkWell(
                                    onTap: () {
                                      setState(() {
                                        lstKeyValueCores[i].key.clear();
                                        lstKeyValueCores[i].value.clear();
                                        lstKeyValueCores[i].quantity.text = '1';
                                        lstKeyValueCores[i].productId = null;
                                        _syncMaintainScheduleWithReplacementCores();
                                        _recalculateTotal();
                                      });
                                    },
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        )
                      : SizedBox(
                          height: 40,
                          child: TextFormField(
                            controller: lstKeyValueCores[i].key,
                            readOnly: true,
                            textAlignVertical: TextAlignVertical.center,
                            onTap: isReadOnlyRow
                                ? (isFixedMachineRow
                                      ? () {
                                          context.showSnackBar(
                                            'Vui lòng chọn máy ở mục "Thông tin sản phẩm"',
                                          );
                                        }
                                      : null)
                                : () {
                                    _showCoreSearchSelector(context, i);
                                  },
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: isReadOnlyRow
                                  ? Colors.grey.shade100
                                  : Colors.white,
                              hintText: isFixedMachineRow
                                  ? 'Chọn máy ở Thông tin sản phẩm'
                                  : (isAccessoryRow
                                        ? 'Chọn phụ kiện, vật tư hoặc dịch vụ...'
                                        : (_ktvWarehouseCores.isEmpty
                                              ? 'Kho trống!'
                                              : (isCoreConfigMode && hasPos
                                                    ? 'Chọn tên lõi cho ${currentItem.corePositionLabel}...'
                                                    : 'Chọn tên lõi / vật tư trong kho...'))),
                              hintStyle: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade400,
                                fontWeight: FontWeight.w400,
                              ),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 0,
                              ),
                              prefixIconConstraints: const BoxConstraints(
                                minWidth: 38,
                                minHeight: 40,
                              ),
                              prefixIcon: Padding(
                                padding: const EdgeInsets.only(
                                  left: 8,
                                  right: 6,
                                ),
                                child: Center(
                                  widthFactor: 1,
                                  child: isCoreConfigMode
                                      ? Icon(
                                          Icons.inventory_2_outlined,
                                          size: 18,
                                          color: Colors.grey.shade600,
                                        )
                                      : Container(
                                          width: 22,
                                          height: 22,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color:
                                                (isAccessoryRow
                                                        ? const Color(
                                                            0xFF334155,
                                                          )
                                                        : ColorUtil
                                                              .bangladeshGreen)
                                                    .withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            "${displayIndex + 1}",
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.bold,
                                              color: isAccessoryRow
                                                  ? const Color(0xFF334155)
                                                  : ColorUtil.bangladeshGreen,
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                              suffixIconConstraints: const BoxConstraints(
                                minWidth: 34,
                                minHeight: 40,
                              ),
                              suffixIcon: isReadOnlyRow
                                  ? null
                                  : (lstKeyValueCores[i].key.text.isNotEmpty
                                        ? InkWell(
                                            onTap: () {
                                              setState(() {
                                                lstKeyValueCores[i].key.clear();
                                                lstKeyValueCores[i].value
                                                    .clear();
                                                lstKeyValueCores[i]
                                                        .quantity
                                                        .text =
                                                    '1';
                                                lstKeyValueCores[i].productId =
                                                    null;
                                                _syncMaintainScheduleWithReplacementCores();
                                                _recalculateTotal();
                                              });
                                            },
                                            child: Icon(
                                              Icons.close_rounded,
                                              size: 16,
                                              color: Colors.grey.shade600,
                                            ),
                                          )
                                        : Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            size: 20,
                                            color: Colors.grey.shade600,
                                          )),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(
                                  color: ColorUtil.bangladeshGreen,
                                  width: 1.2,
                                ),
                              ),
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: ColorUtil.raisinBlack,
                            ),
                          ),
                        ),
                ),
                if (!isReadOnlyRow && !isCoreConfigMode) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      setState(() {
                        lstKeyValueCores.removeAt(i);
                        _syncMaintainScheduleWithReplacementCores();
                        _recalculateTotal();
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: Color(0xFFDC2626),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Hàng dưới: Ô Số lượng + Ô Giá (căn thẳng mép trái & phải với hàng trên)
          SizedBox(
            height: 40,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Bộ điều chỉnh số lượng (Stepper)
                Container(
                  decoration: BoxDecoration(
                    color: isReadOnlyRow ? Colors.grey.shade100 : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(7),
                            bottomLeft: Radius.circular(7),
                          ),
                        ),
                        child: Text(
                          "SL",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: double.infinity,
                        color: Colors.grey.shade300,
                      ),
                      InkWell(
                        onTap: isReadOnlyRow
                            ? null
                            : () {
                                int q =
                                    int.tryParse(
                                      lstKeyValueCores[i].quantity.text.trim(),
                                    ) ??
                                    1;
                                if (q > 1) {
                                  setState(() {
                                    lstKeyValueCores[i].quantity.text = (q - 1)
                                        .toString();
                                    _recalculateTotal();
                                  });
                                }
                              },
                        child: SizedBox(
                          width: 30,
                          height: double.infinity,
                          child: Icon(
                            Icons.remove_rounded,
                            size: 16,
                            color: isReadOnlyRow
                                ? Colors.grey.shade400
                                : ColorUtil.bangladeshGreen,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 34,
                        child: TextField(
                          controller: lstKeyValueCores[i].quantity,
                          textAlign: TextAlign.center,
                          textAlignVertical: TextAlignVertical.center,
                          keyboardType: TextInputType.number,
                          readOnly: isReadOnlyRow,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            hintText: '1',
                          ),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: ColorUtil.raisinBlack,
                          ),
                          onChanged: (text) {
                            _recalculateTotal();
                          },
                        ),
                      ),
                      InkWell(
                        onTap: isReadOnlyRow
                            ? null
                            : () {
                                int q =
                                    int.tryParse(
                                      lstKeyValueCores[i].quantity.text.trim(),
                                    ) ??
                                    1;
                                setState(() {
                                  lstKeyValueCores[i].quantity.text = (q + 1)
                                      .toString();
                                  _recalculateTotal();
                                });
                              },
                        child: SizedBox(
                          width: 30,
                          height: double.infinity,
                          child: Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: isReadOnlyRow
                                ? Colors.grey.shade400
                                : ColorUtil.bangladeshGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!widget.isRent) ...[
                  const SizedBox(width: 8),
                  // Ô nhập Giá / Thành tiền
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(7),
                                bottomLeft: Radius.circular(7),
                              ),
                            ),
                            child: Text(
                              "Giá",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: double.infinity,
                            color: Colors.grey.shade300,
                          ),
                          Expanded(
                            child: TextField(
                              controller: lstKeyValueCores[i].value,
                              textAlign: TextAlign.right,
                              textAlignVertical: TextAlignVertical.center,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: InputDecoration(
                                hintText: '0 đ',
                                hintStyle: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade400,
                                  fontWeight: FontWeight.w500,
                                ),
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 0,
                                ),
                                border: InputBorder.none,
                              ),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: ColorUtil.raisinBlack,
                              ),
                              onChanged: (text) {
                                if (lstKeyValueCores[i].key.text == '') {
                                  lstKeyValueCores[i].value.text = '';
                                  context.showSnackBar(
                                    "Vui lòng chọn sản phẩm!",
                                  );
                                  return;
                                } else {
                                  setState(() {
                                    final cleanDigits = text
                                        .replaceAll(".", "")
                                        .replaceAll("đ", "")
                                        .nonBreaking
                                        .trim();
                                    if (cleanDigits.isEmpty) {
                                      lstKeyValueCores[i].value.value =
                                          const TextEditingValue(
                                            text: '',
                                            selection: TextSelection.collapsed(
                                              offset: 0,
                                            ),
                                          );
                                    } else {
                                      String formattedText = cleanDigits
                                          .toVND();
                                      lstKeyValueCores[i].value.value =
                                          TextEditingValue(
                                            text: formattedText,
                                            selection: TextSelection.collapsed(
                                              offset: formattedText.length > 2
                                                  ? formattedText.length - 2
                                                  : formattedText.length,
                                            ),
                                          );
                                    }
                                    _recalculateTotal();
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableActionMaintain() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: ColorUtil.bangladeshGreen,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
          ),
          child: const Row(
            children: [
              Text(
                "Hẹn lịch bảo dưỡng",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        if (!(_isNewMachineMaintainMode &&
                (_getSelectedNewMachineProduct()
                        ?.productFilterCores
                        ?.isNotEmpty ??
                    false)) &&
            _getExistingSelectedProductCores().isEmpty)
          Container(
            color: const Color(0xFFFFF3CD),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: const Row(
              children: [
                Expanded(
                  flex: 1,
                  child: Text(
                    "Tên lõi",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: ColorUtil.raisinBlack,
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  flex: 1,
                  child: Text(
                    "Ngày thay tiếp theo",
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: ColorUtil.raisinBlack,
                    ),
                  ),
                ),
                SizedBox(width: 48),
              ],
            ),
          ),
        if (lstKeyValueMaintainCores.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Center(
              child: Text(
                "Chưa có lịch hẹn bảo dưỡng",
                style: TextStyle(color: ColorUtil.spanishGray, fontSize: 13),
              ),
            ),
          )
        else
          ...List.generate(lstKeyValueMaintainCores.length, (i) {
            final KeyValue maintainItem = lstKeyValueMaintainCores[i];
            final bool isVsbdRow = maintainItem.isOtherService;
            final bool isComboMaintain =
                !isVsbdRow && maintainItem.selectedCores.length > 1;
            final List<ProductFilterCoresModel> newMachineCores =
                _isNewMachineMaintainMode
                ? (_getSelectedNewMachineProduct()?.productFilterCores ?? [])
                : [];
            DateTime? earliestMaintainDate;
            if (_isNewMachineMaintainMode && newMachineCores.isNotEmpty) {
              for (final item in lstKeyValueMaintainCores) {
                if (item.isOtherService || item.selectedCores.length != 1) {
                  continue;
                }
                final parsed = DateFormat(
                  "dd/MM/yyyy",
                ).tryParse(item.value.text.trim());
                if (parsed != null &&
                    (earliestMaintainDate == null ||
                        parsed.isBefore(earliestMaintainDate))) {
                  earliestMaintainDate = parsed;
                }
              }
            }
            final int? newMachineCoreNumber =
                (_isNewMachineMaintainMode &&
                    !isVsbdRow &&
                    maintainItem.selectedCores.length == 1 &&
                    maintainItem.selectedCores.first >= 1 &&
                    maintainItem.selectedCores.first <= newMachineCores.length)
                ? maintainItem.selectedCores.first
                : null;
            final List<ProductFilterCoresModel> existingMachineCores =
                _getExistingSelectedProductCores();
            final int? existingMachineCoreNumber =
                (!_isNewMachineMaintainMode &&
                    !isVsbdRow &&
                    maintainItem.selectedCores.length == 1 &&
                    maintainItem.selectedCores.first >= 1 &&
                    maintainItem.selectedCores.first <=
                        existingMachineCores.length)
                ? maintainItem.selectedCores.first
                : null;

            if (newMachineCoreNumber != null) {
              final core = newMachineCores[newMachineCoreNumber - 1];
              final int? editedMonths =
                  _editedCoreReplacementMonths[newMachineCoreNumber];
              final bool isCycleEdited = editedMonths != null;
              final String? effectiveReplacementTime = isCycleEdited
                  ? editedMonths.toString()
                  : core.replacementTime;
              final String cycleText =
                  (effectiveReplacementTime ?? '').trim().isNotEmpty
                  ? "${effectiveReplacementTime!.trim()} tháng"
                  : "Chưa cài đặt";
              final String coreName = (core.name ?? '').trim().isNotEmpty
                  ? core.name!.trim()
                  : (maintainItem.key.text.trim().isNotEmpty
                        ? maintainItem.key.text.trim()
                        : "Lõi $newMachineCoreNumber");
              final DateTime? currentMaintainDate = DateFormat(
                "dd/MM/yyyy",
              ).tryParse(maintainItem.value.text.trim());
              final bool isNearestNextDate =
                  earliestMaintainDate != null &&
                  currentMaintainDate != null &&
                  currentMaintainDate.year == earliestMaintainDate.year &&
                  currentMaintainDate.month == earliestMaintainDate.month &&
                  currentMaintainDate.day == earliestMaintainDate.day;

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade200),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          constraints: const BoxConstraints(minWidth: 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: ColorUtil.bangladeshGreen.withValues(
                              alpha: 0.1,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            "Lõi $newMachineCoreNumber",
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: ColorUtil.bangladeshGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            coreName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: ColorUtil.raisinBlack,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: [
                          InkWell(
                            onTap: () => _showEditCoreCycleSheet(
                              newMachineCoreNumber,
                              coreName,
                              effectiveReplacementTime,
                            ),
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isCycleEdited
                                    ? ColorUtil.bangladeshGreen.withValues(
                                        alpha: 0.12,
                                      )
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: isCycleEdited
                                      ? ColorUtil.bangladeshGreen.withValues(
                                          alpha: 0.4,
                                        )
                                      : Colors.grey.shade300,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.autorenew_rounded,
                                    size: 13,
                                    color: isCycleEdited
                                        ? ColorUtil.bangladeshGreen
                                        : Colors.grey.shade600,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Chu kỳ: $cycleText",
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isCycleEdited
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                      color: isCycleEdited
                                          ? ColorUtil.bangladeshGreen
                                          : Colors.grey.shade700,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 12,
                                    color: isCycleEdited
                                        ? ColorUtil.bangladeshGreen
                                        : Colors.grey.shade500,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isNearestNextDate
                                  ? const Color(0xFFFFF7ED)
                                  : ColorUtil.bangladeshGreen.withValues(
                                      alpha: 0.08,
                                    ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isNearestNextDate
                                    ? const Color(0xFFFB923C)
                                    : ColorUtil.bangladeshGreen.withValues(
                                        alpha: 0.2,
                                      ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.event_available_outlined,
                                  size: 13,
                                  color: isNearestNextDate
                                      ? const Color(0xFFEA580C)
                                      : ColorUtil.bangladeshGreen,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  "Thay tiếp: ${maintainItem.value.text}",
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: isNearestNextDate
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isNearestNextDate
                                        ? const Color(0xFFEA580C)
                                        : ColorUtil.raisinBlack,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            if (existingMachineCoreNumber != null) {
              final core = existingMachineCores[existingMachineCoreNumber - 1];
              final bool isBeingReplaced = lstKeyValueCores.any(
                (row) =>
                    !row.isOtherService &&
                    row.key.text.trim().isNotEmpty &&
                    row.selectedCores.contains(existingMachineCoreNumber),
              );
              final int? editedMonths =
                  _editedCoreReplacementMonths[existingMachineCoreNumber];
              final bool isCycleEdited = editedMonths != null;
              final String? effectiveReplacementTime = isCycleEdited
                  ? editedMonths.toString()
                  : core.replacementTime;
              final String cycleText =
                  (effectiveReplacementTime ?? '').trim().isNotEmpty
                  ? "${effectiveReplacementTime!.trim()} tháng"
                  : "Chưa cài đặt";
              final String coreName = (core.name ?? '').trim().isNotEmpty
                  ? core.name!.trim()
                  : (maintainItem.key.text.trim().isNotEmpty
                        ? maintainItem.key.text.trim()
                        : "Lõi $existingMachineCoreNumber");
              final String lastDateText =
                  (maintainItem.replaceDate ?? '').trim().isNotEmpty
                  ? maintainItem.replaceDate!.trim()
                  : "Chưa có";
              final String nextDateText =
                  maintainItem.value.text.trim().isNotEmpty
                  ? maintainItem.value.text.trim()
                  : "Chưa có";
              final DateTime today = DateTime(
                DateTime.now().year,
                DateTime.now().month,
                DateTime.now().day,
              );
              final DateTime? parsedNextDate = DateFormat(
                "dd/MM/yyyy",
              ).tryParse(nextDateText);
              final bool isOverdue =
                  !isBeingReplaced &&
                  parsedNextDate != null &&
                  parsedNextDate.isBefore(today);

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade200),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          constraints: const BoxConstraints(minWidth: 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isBeingReplaced
                                ? ColorUtil.bangladeshGreen
                                : ColorUtil.bangladeshGreen.withValues(
                                    alpha: 0.1,
                                  ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            "Lõi $existingMachineCoreNumber",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: isBeingReplaced
                                  ? Colors.white
                                  : ColorUtil.bangladeshGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            coreName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: ColorUtil.raisinBlack,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 13,
                          color: isBeingReplaced
                              ? ColorUtil.bangladeshGreen
                              : Colors.grey.shade600,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            "Ngày thay: $lastDateText",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: isBeingReplaced
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                              color: isBeingReplaced
                                  ? ColorUtil.bangladeshGreen
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: [
                          InkWell(
                            onTap: () => _showEditCoreCycleSheet(
                              existingMachineCoreNumber,
                              coreName,
                              effectiveReplacementTime,
                            ),
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isCycleEdited
                                    ? ColorUtil.bangladeshGreen.withValues(
                                        alpha: 0.12,
                                      )
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: isCycleEdited
                                      ? ColorUtil.bangladeshGreen.withValues(
                                          alpha: 0.4,
                                        )
                                      : Colors.grey.shade300,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.autorenew_rounded,
                                    size: 13,
                                    color: isCycleEdited
                                        ? ColorUtil.bangladeshGreen
                                        : Colors.grey.shade600,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Chu kỳ: $cycleText",
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isCycleEdited
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                      color: isCycleEdited
                                          ? ColorUtil.bangladeshGreen
                                          : Colors.grey.shade700,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 12,
                                    color: isCycleEdited
                                        ? ColorUtil.bangladeshGreen
                                        : Colors.grey.shade500,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isOverdue
                                  ? const Color(0xFFFEF2F2)
                                  : ColorUtil.bangladeshGreen.withValues(
                                      alpha: 0.08,
                                    ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isOverdue
                                    ? const Color(0xFFFECACA)
                                    : ColorUtil.bangladeshGreen.withValues(
                                        alpha: 0.2,
                                      ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.event_available_outlined,
                                  size: 13,
                                  color: isOverdue
                                      ? const Color(0xFFDC2626)
                                      : ColorUtil.bangladeshGreen,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  "Thay tiếp: $nextDateText",
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: isOverdue || isBeingReplaced
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: isOverdue
                                        ? const Color(0xFFDC2626)
                                        : (isBeingReplaced
                                              ? ColorUtil.bangladeshGreen
                                              : ColorUtil.raisinBlack),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: isVsbdRow
                        ? TextFormField(
                            controller: maintainItem.key,
                            readOnly: true,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.grey.shade100,
                              hintText: 'Tên lõi...',
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: ColorUtil.raisinBlack,
                            ),
                          )
                        : InkWell(
                            onTap: () =>
                                _showMaintainCorePositionSelector(context, i),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: ColorUtil.bangladeshGreen.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isComboMaintain
                                        ? Icons.widgets_outlined
                                        : Icons.filter_alt_outlined,
                                    size: 16,
                                    color: ColorUtil.bangladeshGreen,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      maintainItem.key.text.isNotEmpty
                                          ? maintainItem.key.text
                                          : maintainItem.corePositionLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: ColorUtil.bangladeshGreen,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 18,
                                    color: ColorUtil.bangladeshGreen,
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      controller: maintainItem.value,
                      textAlign: TextAlign.right,
                      readOnly: true,
                      enabled: false,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: ColorUtil.raisinBlack,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        hintText: 'dd/MM/yyyy',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        disabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      setState(() {
                        if (widget.isRent &&
                            maintainItem.isOtherService &&
                            maintainItem.key.text.trim().toLowerCase() ==
                                'vệ sinh bảo dưỡng') {
                          _userRemovedRentVsbd = true;
                        }
                        lstKeyValueMaintainCores.removeAt(i);
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: Color(0xFFDC2626),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  void _recalculateTotal() {
    _bloc.total = 0;
    for (var item in lstKeyValueCores) {
      _bloc.total +=
          int.tryParse(
            item.value.text
                .replaceAll(".", "")
                .replaceAll("đ", "")
                .nonBreaking
                .trim(),
          ) ??
          0;
    }

    var chietkhau = chietKhauController.text;
    int discount =
        int.tryParse(
          chietkhau.replaceAll(".", "").replaceAll("đ", "").nonBreaking.trim(),
        ) ??
        0;

    if (discount > _bloc.total) {
      discount = _bloc.total;
      chietKhauController.value = TextEditingValue(
        text: discount.toString().toVND(),
        selection: TextSelection.collapsed(
          offset: discount.toString().toVND().length > 2
              ? discount.toString().toVND().length - 2
              : discount.toString().toVND().length,
        ),
      );
    }

    int subPoints = int.tryParse(subSavePointController.text) ?? 0;
    int maxAllowedPointsValue = _bloc.total - discount;
    if (maxAllowedPointsValue < 0) {
      maxAllowedPointsValue = 0;
    }
    int maxAllowedPoints = maxAllowedPointsValue ~/ 1000;

    int maxPointsLimit = _bloc.subSavePoint;
    if (maxPointsLimit > maxAllowedPoints) {
      maxPointsLimit = maxAllowedPoints;
    }

    if (subPoints > maxPointsLimit) {
      subPoints = maxPointsLimit;
      if (subSavePointController.text != subPoints.toString()) {
        subSavePointController.text = subPoints.toString();
      }
    }

    int subSavePointVal = subPoints * 1000;
    int baseAmount = _bloc.total - discount - subSavePointVal;
    if (baseAmount < 0) {
      baseAmount = 0;
    }

    double vatPercent = double.tryParse(_vatController.text) ?? 0;
    _bloc.vatPercentage = vatPercent;
    _bloc.vatAmount = (baseAmount * vatPercent / 100).round();

    _bloc.totalPay = baseAmount + _bloc.vatAmount;
    _bloc.savePoint = (_bloc.totalPay * 3 / 100000).ceil();

    if (_bloc.totalPay == 0) {
      _bloc.paymentType = 1;
      _hasUserSelectedPayment = false;
    } else {
      if (!_hasUserSelectedPayment) {
        _bloc.paymentType = null;
      }
    }
  }

  Future<void> _scanQrCodeReplacement({bool isOtherService = false}) async {
    if (await Permission.camera.request().isGranted) {
      final barcode = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (context) => QrcodeReaderView(
            onScan: (result) async {
              Navigator.pop(context, result);
            },
          ),
        ),
      );
      if (barcode != null && barcode.isNotEmpty) {
        setState(() {
          _isLoading = true;
        });
        try {
          final url = AppConfig.instance.apiUri(
            ApiEndpoints.getProductByBarcode(barcode),
          );
          final response = await http.get(url);
          if (response.statusCode == HttpStatus.ok) {
            final jsonRes = json.decode(response.body);
            if (jsonRes['code'] == 1 && jsonRes['data'] != null) {
              final product = ProductModel.fromJson(jsonRes['data']);
              final productName = product.name;

              if (productName != null && productName.isNotEmpty) {
                String? matchedCore;
                try {
                  matchedCore = _ktvWarehouseCores.firstWhere(
                    (core) => core.toLowerCase() == productName.toLowerCase(),
                  );
                } catch (_) {
                  matchedCore = null;
                }

                if (matchedCore != null) {
                  final String? scannedCategory =
                      product.categoryName ??
                      _ktvWarehouseCategoryByName[matchedCore
                          .trim()
                          .toLowerCase()];
                  if (!isOtherService && !_isCoreCategory(scannedCategory)) {
                    context.showSnackBar(
                      "Sản phẩm '$matchedCore' không thuộc danh mục lõi lọc, vui lòng thêm ở mục Phụ kiện / Dịch vụ!",
                    );
                    return;
                  }
                  if (isOtherService && _isCoreCategory(scannedCategory)) {
                    context.showSnackBar(
                      "Sản phẩm '$matchedCore' thuộc danh mục lõi lọc, vui lòng thêm ở mục Lõi lọc thay thế!",
                    );
                    return;
                  }
                  if (isOtherService &&
                      _isWaterPurifierCategory(scannedCategory)) {
                    context.showSnackBar(
                      "Sản phẩm '$matchedCore' thuộc danh mục máy lọc nước, không thể thêm vào mục Phụ kiện / Dịch vụ!",
                    );
                    return;
                  }
                  final int? scannedProductId =
                      product.id ??
                      _ktvWarehouseProductIdByName[matchedCore
                          .trim()
                          .toLowerCase()];
                  setState(() {
                    final bool hasDefaultCore = _getDefaultCoreName() != null;
                    if (isOtherService) {
                      int emptyIndex = -1;
                      for (int i = 0; i < lstKeyValueCores.length; i++) {
                        final bool isFixedRow =
                            (hasDefaultCore && i == 0) ||
                            lstKeyValueCores[i].isFixedMachineRow;
                        if (!isFixedRow &&
                            lstKeyValueCores[i].isOtherService &&
                            lstKeyValueCores[i].key.text.isEmpty) {
                          emptyIndex = i;
                          break;
                        }
                      }
                      if (emptyIndex != -1) {
                        lstKeyValueCores[emptyIndex].key.text = matchedCore!;
                        lstKeyValueCores[emptyIndex].productId =
                            scannedProductId;
                      } else {
                        lstKeyValueCores.add(
                          KeyValue(
                            TextEditingController(text: matchedCore),
                            TextEditingController(),
                            null,
                            [],
                            true,
                            null,
                            scannedProductId,
                          ),
                        );
                      }
                    } else {
                      int emptyIndex = -1;
                      for (int i = 0; i < lstKeyValueCores.length; i++) {
                        final bool isFixedRow =
                            (hasDefaultCore && i == 0) ||
                            lstKeyValueCores[i].isFixedMachineRow;
                        if (!isFixedRow &&
                            !lstKeyValueCores[i].isOtherService &&
                            lstKeyValueCores[i].key.text.isEmpty) {
                          emptyIndex = i;
                          break;
                        }
                      }
                      if (emptyIndex != -1) {
                        lstKeyValueCores[emptyIndex].key.text = matchedCore!;
                        lstKeyValueCores[emptyIndex].productId =
                            scannedProductId;
                      } else {
                        final int nextCoreNum = _getNextAvailableCoreNumber();
                        lstKeyValueCores.add(
                          KeyValue(
                            TextEditingController(text: matchedCore),
                            TextEditingController(),
                            null,
                            [nextCoreNum],
                            false,
                            null,
                            scannedProductId,
                          ),
                        );
                      }
                      _syncMaintainScheduleWithReplacementCores();
                    }
                  });
                  context.showSnackBar(
                    isOtherService
                        ? "Đã thêm phụ kiện/vật tư: $matchedCore"
                        : "Đã thêm lõi: $matchedCore",
                  );
                } else {
                  context.showSnackBar(
                    "Lõi '$productName' không có trong kho cá nhân!",
                  );
                }
              } else {
                context.showSnackBar("Không tìm thấy tên sản phẩm!");
              }
            } else {
              context.showSnackBar("Không tìm thấy sản phẩm với mã này!");
            }
          } else {
            context.showSnackBar("Lỗi tải thông tin sản phẩm!");
          }
        } catch (e) {
          context.showSnackBar("Đã xảy ra lỗi: $e");
        } finally {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } else {
      CustomAlertDialog.show(
        context,
        leftText: "Cài đặt",
        rightText: "Hủy",
        title: "Thông báo",
        isLeftPositive: true,
        leftAction: () {
          Navigator.pop(context);
          openAppSettings();
        },
        rightAction: () {
          Navigator.pop(context);
        },
        content: "Ứng dụng cần quyền camera để quét mã QR",
      );
    }
  }

  void _showCoreSearchSelector(BuildContext context, int index) {
    final bool isCoreOnlyRow = !lstKeyValueCores[index].isOtherService;
    final bool isOtherServiceRow = lstKeyValueCores[index].isOtherService;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        String searchQuery = "";
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final List<String> filteredList = [];
            const String manualOption = "Kiểm tra; VSBD; Dịch vụ khác...";
            if (!isCoreOnlyRow) {
              if (searchQuery.isEmpty ||
                  manualOption.toLowerCase().contains(
                    searchQuery.toLowerCase(),
                  )) {
                filteredList.add(manualOption);
              }
              if (widget.isRent) {
                const String rentOption = "Thu tiền đơn thuê/đại lý";
                if (searchQuery.isEmpty ||
                    rentOption.toLowerCase().contains(
                      searchQuery.toLowerCase(),
                    )) {
                  filteredList.add(rentOption);
                }
              }
            }
            final List<String> sourceWarehouseItems = isCoreOnlyRow
                ? _ktvWarehouseCoreOnlyItems
                : (isOtherServiceRow
                      ? _ktvWarehouseOtherServiceItems
                      : _ktvWarehouseCores);
            filteredList.addAll(
              sourceWarehouseItems.where(
                (core) =>
                    core.toLowerCase().contains(searchQuery.toLowerCase()),
              ),
            );

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.6,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.grey.shade200),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isOtherServiceRow
                                ? 'Chọn phụ kiện / dịch vụ'
                                : (isCoreOnlyRow
                                      ? 'Chọn lõi lọc'
                                      : 'Chọn lõi / máy'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: TextField(
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: isOtherServiceRow
                              ? 'Tìm kiếm phụ kiện, vật tư, dịch vụ...'
                              : 'Tìm kiếm lõi...',
                          prefixIcon: const Icon(Icons.search),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        onChanged: (val) {
                          setModalState(() {
                            searchQuery = val;
                          });
                        },
                      ),
                    ),
                    Expanded(
                      child: filteredList.isEmpty
                          ? Center(
                              child: Text(
                                isOtherServiceRow
                                    ? 'Không tìm thấy phụ kiện / dịch vụ phù hợp'
                                    : 'Không tìm thấy lõi phù hợp',
                                style: const TextStyle(color: Colors.grey),
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: filteredList.length,
                              itemBuilder: (context, i) {
                                final item = filteredList[i];
                                final String? categoryName =
                                    _ktvWarehouseCategoryByName[item
                                        .trim()
                                        .toLowerCase()];
                                return ListTile(
                                  title: Text(
                                    item,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                  subtitle:
                                      categoryName != null &&
                                          categoryName.isNotEmpty
                                      ? Text(
                                          categoryName,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: Colors.grey.shade600,
                                          ),
                                        )
                                      : null,
                                  onTap: () {
                                    setState(() {
                                      lstKeyValueCores[index].key.text = item;
                                      final bool isManualService =
                                          item == manualOption ||
                                          item == "Thu tiền đơn thuê/đại lý";
                                      lstKeyValueCores[index].productId =
                                          isManualService
                                          ? null
                                          : _ktvWarehouseProductIdByName[item
                                                .trim()
                                                .toLowerCase()];
                                      if (isOtherServiceRow ||
                                          isManualService) {
                                        lstKeyValueCores[index]
                                          ..selectedCores = []
                                          ..isOtherService = true;
                                      }
                                      _syncMaintainScheduleWithReplacementCores();
                                    });
                                    Navigator.pop(context);
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showCorePositionSelector(BuildContext context, int index) {
    final currentRow = lstKeyValueCores[index];
    List<int> tempSelectedCores = [...currentRow.selectedCores]..sort();
    bool tempIsOther = currentRow.isOtherService;
    bool isComboMode = !tempIsOther && tempSelectedCores.length > 1;

    // Tập hợp các số lõi đã được chọn ở các dòng khác để hiển thị gợi ý
    final Set<int> coresInOtherRows = {};
    for (int r = 0; r < lstKeyValueCores.length; r++) {
      if (r != index && !lstKeyValueCores[r].isOtherService) {
        coresInOtherRows.addAll(lstKeyValueCores[r].selectedCores);
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            tempSelectedCores.sort();
            final bool hasAnySelection =
                tempIsOther || tempSelectedCores.isNotEmpty;

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.grey.shade200),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: ColorUtil.bangladeshGreen.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.tune_rounded,
                              color: ColorUtil.bangladeshGreen,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Đổi vị trí lõi / Combo (Mục #${index + 1})',
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.bold,
                                    color: ColorUtil.raisinBlack,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isComboMode
                                      ? 'Tích chọn các lõi trong Combo'
                                      : 'Chạm vào số lõi để đổi ngay',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),

                    // Chuyển chế độ: Đổi lõi lẻ vs Chọn Combo
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setModalState(() {
                                    isComboMode = false;
                                    if (tempSelectedCores.length > 1) {
                                      tempSelectedCores = [
                                        tempSelectedCores.first,
                                      ];
                                    }
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: !isComboMode
                                        ? Colors.white
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: !isComboMode
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.06,
                                              ),
                                              blurRadius: 4,
                                              offset: const Offset(0, 1),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.filter_alt_outlined,
                                        size: 16,
                                        color: !isComboMode
                                            ? ColorUtil.bangladeshGreen
                                            : Colors.grey.shade600,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Lõi lẻ',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: !isComboMode
                                              ? ColorUtil.bangladeshGreen
                                              : Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setModalState(() {
                                    isComboMode = true;
                                    tempIsOther = false;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isComboMode
                                        ? Colors.white
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: isComboMode
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.06,
                                              ),
                                              blurRadius: 4,
                                              offset: const Offset(0, 1),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.widgets_outlined,
                                        size: 16,
                                        color: isComboMode
                                            ? ColorUtil.bangladeshGreen
                                            : Colors.grey.shade600,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Chọn Combo (Nhiều lõi)',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: isComboMode
                                              ? ColorUtil.bangladeshGreen
                                              : Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Grid Lõi 1 -> Lõi 12
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isComboMode
                                ? 'TÍCH CHỌN CÁC LÕI TRONG COMBO'
                                : 'CHỌN VỊ TRÍ LÕI THAY THẾ',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          if (isComboMode && hasAnySelection)
                            InkWell(
                              onTap: () {
                                setModalState(() {
                                  tempSelectedCores.clear();
                                  tempIsOther = false;
                                });
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                child: Text(
                                  'Bỏ chọn hết',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFDC2626),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 12,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                              childAspectRatio: 1.75,
                            ),
                        itemBuilder: (context, idx) {
                          final int coreNum = idx + 1;
                          final bool isSelected =
                              !tempIsOther &&
                              tempSelectedCores.contains(coreNum);
                          final bool isUsedElsewhere = coresInOtherRows
                              .contains(coreNum);

                          return InkWell(
                            onTap: isUsedElsewhere
                                ? null
                                : () {
                                    if (!isComboMode) {
                                      // Chế độ Đổi lõi lẻ: chạm 1 lần là đổi ngay và đóng bảng
                                      setState(() {
                                        lstKeyValueCores[index]
                                          ..selectedCores = [coreNum]
                                          ..isOtherService = false;
                                        _applyProductCoreNameToRow(
                                          lstKeyValueCores[index],
                                          onlyIfEmpty: false,
                                        );
                                        _syncMaintainScheduleWithReplacementCores();
                                      });
                                      Navigator.pop(sheetContext);
                                    } else {
                                      setModalState(() {
                                        tempIsOther = false;
                                        if (tempSelectedCores.contains(
                                          coreNum,
                                        )) {
                                          tempSelectedCores.remove(coreNum);
                                        } else {
                                          tempSelectedCores.add(coreNum);
                                        }
                                      });
                                    }
                                  },
                            borderRadius: BorderRadius.circular(10),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? ColorUtil.bangladeshGreen
                                    : (isUsedElsewhere
                                          ? Colors.grey.shade100
                                          : Colors.white),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected
                                      ? ColorUtil.bangladeshGreen
                                      : (isUsedElsewhere
                                            ? Colors.grey.shade200
                                            : Colors.grey.shade300),
                                  width: isSelected ? 1.5 : 1,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: ColorUtil.bangladeshGreen
                                              .withValues(alpha: 0.22),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Stack(
                                children: [
                                  Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Lõi số $coreNum',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: isSelected
                                                ? Colors.white
                                                : (isUsedElsewhere
                                                      ? Colors.grey.shade400
                                                      : ColorUtil.raisinBlack),
                                          ),
                                        ),
                                        if (isUsedElsewhere && !isSelected)
                                          Text(
                                            'Đã chọn ở dòng khác',
                                            style: TextStyle(
                                              fontSize: 9,
                                              color: Colors.grey.shade400,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    const Positioned(
                                      top: 4,
                                      right: 4,
                                      child: Icon(
                                        Icons.check_circle_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 14),

                    if (isComboMode)
                      // Thanh xác nhận ở dưới cùng khi chọn Combo / Nhiều lõi
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          border: Border(
                            top: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                        child: !hasAnySelection
                            ? SizedBox(
                                height: 44,
                                child: ElevatedButton(
                                  onPressed: null,
                                  style: ElevatedButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: const Text(
                                    'Vui lòng tích chọn các lõi trong Combo',
                                  ),
                                ),
                              )
                            : (!tempIsOther && tempSelectedCores.length > 1)
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Text(
                                      'Đã chọn: Combo ${tempSelectedCores.join(", ")} (${tempSelectedCores.length} lõi)',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: ColorUtil.raisinBlack,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: SizedBox(
                                          height: 44,
                                          child: OutlinedButton.icon(
                                            onPressed: () {
                                              setState(() {
                                                final sorted = [
                                                  ...tempSelectedCores,
                                                ]..sort();
                                                // Dòng hiện tại nhận lõi đầu tiên
                                                lstKeyValueCores[index]
                                                  ..selectedCores = [
                                                    sorted.first,
                                                  ]
                                                  ..isOtherService = false;
                                                _applyProductCoreNameToRow(
                                                  lstKeyValueCores[index],
                                                  onlyIfEmpty: false,
                                                );

                                                // Các lõi tiếp theo điền vào dòng trống kế tiếp hoặc tạo dòng mới
                                                int insertPos = index + 1;
                                                for (
                                                  int k = 1;
                                                  k < sorted.length;
                                                  k++
                                                ) {
                                                  final int cNum = sorted[k];
                                                  if (insertPos <
                                                          lstKeyValueCores
                                                              .length &&
                                                      !lstKeyValueCores[insertPos]
                                                          .isOtherService &&
                                                      lstKeyValueCores[insertPos]
                                                          .key
                                                          .text
                                                          .isEmpty) {
                                                    lstKeyValueCores[insertPos]
                                                      ..selectedCores = [cNum]
                                                      ..isOtherService = false;
                                                    _applyProductCoreNameToRow(
                                                      lstKeyValueCores[insertPos],
                                                      onlyIfEmpty: false,
                                                    );
                                                  } else {
                                                    final KeyValue
                                                    newRow = KeyValue(
                                                      TextEditingController(),
                                                      TextEditingController(),
                                                      null,
                                                      [cNum],
                                                      false,
                                                    );
                                                    _applyProductCoreNameToRow(
                                                      newRow,
                                                      onlyIfEmpty: true,
                                                    );
                                                    lstKeyValueCores.insert(
                                                      insertPos,
                                                      newRow,
                                                    );
                                                  }
                                                  insertPos++;
                                                }
                                                _syncMaintainScheduleWithReplacementCores();
                                              });
                                              Navigator.pop(sheetContext);
                                            },
                                            icon: const Icon(
                                              Icons
                                                  .format_list_bulleted_rounded,
                                              size: 17,
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  ColorUtil.bangladeshGreen,
                                              side: const BorderSide(
                                                color:
                                                    ColorUtil.bangladeshGreen,
                                                width: 1.2,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                            label: Text(
                                              'Tách ${tempSelectedCores.length} dòng lẻ',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: SizedBox(
                                          height: 44,
                                          child: ElevatedButton.icon(
                                            onPressed: () {
                                              setState(() {
                                                lstKeyValueCores[index]
                                                  ..selectedCores = [
                                                    ...tempSelectedCores,
                                                  ]
                                                  ..isOtherService = false;
                                                _applyProductCoreNameToRow(
                                                  lstKeyValueCores[index],
                                                  onlyIfEmpty: false,
                                                );
                                                _syncMaintainScheduleWithReplacementCores();
                                              });
                                              Navigator.pop(sheetContext);
                                            },
                                            icon: const Icon(
                                              Icons.widgets_outlined,
                                              size: 17,
                                              color: Colors.white,
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  ColorUtil.bangladeshGreen,
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                            label: Text(
                                              'Xác nhận Combo (${tempSelectedCores.length} lõi)',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              )
                            : SizedBox(
                                height: 44,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      lstKeyValueCores[index]
                                        ..selectedCores = tempIsOther
                                            ? []
                                            : [...tempSelectedCores]
                                        ..isOtherService = tempIsOther;
                                      if (!tempIsOther) {
                                        _applyProductCoreNameToRow(
                                          lstKeyValueCores[index],
                                          onlyIfEmpty: false,
                                        );
                                      }
                                      _syncMaintainScheduleWithReplacementCores();
                                    });
                                    Navigator.pop(sheetContext);
                                  },
                                  icon: const Icon(
                                    Icons.check_circle_outline_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: ColorUtil.bangladeshGreen,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  label: Text(
                                    tempIsOther
                                        ? 'Xác nhận: Phụ kiện / Dịch vụ'
                                        : 'Xác nhận: Lõi số ${tempSelectedCores.first}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showMaintainCorePositionSelector(BuildContext context, int index) {
    final currentRow = lstKeyValueMaintainCores[index];
    List<int> tempSelectedCores = [...currentRow.selectedCores]..sort();
    bool isComboMode = tempSelectedCores.length > 1;

    final Set<int> coresInOtherRows = {};
    for (int r = 0; r < lstKeyValueMaintainCores.length; r++) {
      if (r != index) {
        coresInOtherRows.addAll(lstKeyValueMaintainCores[r].selectedCores);
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            tempSelectedCores.sort();
            final bool hasAnySelection = tempSelectedCores.isNotEmpty;

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.grey.shade200),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: ColorUtil.bangladeshGreen.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.event_repeat_rounded,
                              color: ColorUtil.bangladeshGreen,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Chọn lõi / Combo hẹn lịch bảo dưỡng',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.bold,
                                    color: ColorUtil.raisinBlack,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isComboMode
                                      ? 'Tích chọn các lõi trong Combo'
                                      : 'Chạm vào số lõi để đổi ngay',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),

                    // Chuyển chế độ: Lõi lẻ vs Chọn Combo
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setModalState(() {
                                    isComboMode = false;
                                    if (tempSelectedCores.length > 1) {
                                      tempSelectedCores = [
                                        tempSelectedCores.first,
                                      ];
                                    }
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: !isComboMode
                                        ? Colors.white
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: !isComboMode
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.06,
                                              ),
                                              blurRadius: 4,
                                              offset: const Offset(0, 1),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.filter_alt_outlined,
                                        size: 16,
                                        color: !isComboMode
                                            ? ColorUtil.bangladeshGreen
                                            : Colors.grey.shade600,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Lõi lẻ',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: !isComboMode
                                              ? ColorUtil.bangladeshGreen
                                              : Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setModalState(() {
                                    isComboMode = true;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isComboMode
                                        ? Colors.white
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: isComboMode
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.06,
                                              ),
                                              blurRadius: 4,
                                              offset: const Offset(0, 1),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.widgets_outlined,
                                        size: 16,
                                        color: isComboMode
                                            ? ColorUtil.bangladeshGreen
                                            : Colors.grey.shade600,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Chọn Combo (Nhiều lõi)',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: isComboMode
                                              ? ColorUtil.bangladeshGreen
                                              : Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Grid Lõi 1 -> Lõi 12
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isComboMode
                                ? 'TÍCH CHỌN CÁC LÕI TRONG COMBO'
                                : 'CHỌN VỊ TRÍ LÕI HẸN BẢO DƯỠNG',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          if (isComboMode && hasAnySelection)
                            InkWell(
                              onTap: () {
                                setModalState(() {
                                  tempSelectedCores.clear();
                                });
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                child: Text(
                                  'Bỏ chọn hết',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFDC2626),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 12,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                              childAspectRatio: 1.75,
                            ),
                        itemBuilder: (context, idx) {
                          final int coreNum = idx + 1;
                          final bool isSelected = tempSelectedCores.contains(
                            coreNum,
                          );
                          final bool isUsedElsewhere = coresInOtherRows
                              .contains(coreNum);

                          return InkWell(
                            onTap: isUsedElsewhere
                                ? null
                                : () {
                                    if (!isComboMode) {
                                      setState(() {
                                        lstKeyValueMaintainCores[index]
                                          ..selectedCores = [coreNum]
                                          ..isOtherService = false;
                                        lstKeyValueMaintainCores[index]
                                                .key
                                                .text =
                                            lstKeyValueMaintainCores[index]
                                                .corePositionLabel;
                                      });
                                      Navigator.pop(sheetContext);
                                    } else {
                                      setModalState(() {
                                        if (tempSelectedCores.contains(
                                          coreNum,
                                        )) {
                                          tempSelectedCores.remove(coreNum);
                                        } else {
                                          tempSelectedCores.add(coreNum);
                                        }
                                      });
                                    }
                                  },
                            borderRadius: BorderRadius.circular(10),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? ColorUtil.bangladeshGreen
                                    : (isUsedElsewhere
                                          ? Colors.grey.shade100
                                          : Colors.white),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected
                                      ? ColorUtil.bangladeshGreen
                                      : (isUsedElsewhere
                                            ? Colors.grey.shade200
                                            : Colors.grey.shade300),
                                  width: isSelected ? 1.5 : 1,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: ColorUtil.bangladeshGreen
                                              .withValues(alpha: 0.22),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Stack(
                                children: [
                                  Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Lõi số $coreNum',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: isSelected
                                                ? Colors.white
                                                : (isUsedElsewhere
                                                      ? Colors.grey.shade400
                                                      : ColorUtil.raisinBlack),
                                          ),
                                        ),
                                        if (isUsedElsewhere && !isSelected)
                                          Text(
                                            'Đã chọn ở dòng khác',
                                            style: TextStyle(
                                              fontSize: 9,
                                              color: Colors.grey.shade400,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    const Positioned(
                                      top: 4,
                                      right: 4,
                                      child: Icon(
                                        Icons.check_circle_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 14),

                    if (isComboMode)
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          border: Border(
                            top: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                        child: !hasAnySelection
                            ? SizedBox(
                                height: 44,
                                child: ElevatedButton(
                                  onPressed: null,
                                  style: ElevatedButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: const Text(
                                    'Vui lòng tích chọn các lõi trong Combo',
                                  ),
                                ),
                              )
                            : (tempSelectedCores.length > 1)
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Text(
                                      'Đã chọn: Combo ${tempSelectedCores.join(", ")} (${tempSelectedCores.length} lõi)',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: ColorUtil.raisinBlack,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: SizedBox(
                                          height: 44,
                                          child: OutlinedButton.icon(
                                            onPressed: () {
                                              setState(() {
                                                final sorted = [
                                                  ...tempSelectedCores,
                                                ]..sort();
                                                final String currentDate =
                                                    lstKeyValueMaintainCores[index]
                                                        .value
                                                        .text;
                                                lstKeyValueMaintainCores[index]
                                                  ..selectedCores = [
                                                    sorted.first,
                                                  ]
                                                  ..isOtherService = false;
                                                lstKeyValueMaintainCores[index]
                                                        .key
                                                        .text =
                                                    lstKeyValueMaintainCores[index]
                                                        .corePositionLabel;

                                                int insertPos = index + 1;
                                                for (
                                                  int k = 1;
                                                  k < sorted.length;
                                                  k++
                                                ) {
                                                  final int cNum = sorted[k];
                                                  lstKeyValueMaintainCores
                                                      .insert(
                                                        insertPos,
                                                        KeyValue(
                                                          TextEditingController(
                                                            text:
                                                                "Lõi số $cNum",
                                                          ),
                                                          TextEditingController(
                                                            text: currentDate,
                                                          ),
                                                          null,
                                                          [cNum],
                                                          false,
                                                        ),
                                                      );
                                                  insertPos++;
                                                }
                                              });
                                              Navigator.pop(sheetContext);
                                            },
                                            icon: const Icon(
                                              Icons
                                                  .format_list_bulleted_rounded,
                                              size: 17,
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  ColorUtil.bangladeshGreen,
                                              side: const BorderSide(
                                                color:
                                                    ColorUtil.bangladeshGreen,
                                                width: 1.2,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                            label: Text(
                                              'Tách ${tempSelectedCores.length} dòng lẻ',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: SizedBox(
                                          height: 44,
                                          child: ElevatedButton.icon(
                                            onPressed: () {
                                              setState(() {
                                                lstKeyValueMaintainCores[index]
                                                  ..selectedCores = [
                                                    ...tempSelectedCores,
                                                  ]
                                                  ..isOtherService = false;
                                                lstKeyValueMaintainCores[index]
                                                        .key
                                                        .text =
                                                    lstKeyValueMaintainCores[index]
                                                        .corePositionLabel;
                                              });
                                              Navigator.pop(sheetContext);
                                            },
                                            icon: const Icon(
                                              Icons.widgets_outlined,
                                              size: 17,
                                              color: Colors.white,
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  ColorUtil.bangladeshGreen,
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                            label: Text(
                                              'Xác nhận Combo (${tempSelectedCores.length} lõi)',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              )
                            : SizedBox(
                                height: 44,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      lstKeyValueMaintainCores[index]
                                        ..selectedCores = [...tempSelectedCores]
                                        ..isOtherService = false;
                                      lstKeyValueMaintainCores[index].key.text =
                                          lstKeyValueMaintainCores[index]
                                              .corePositionLabel;
                                    });
                                    Navigator.pop(sheetContext);
                                  },
                                  icon: const Icon(
                                    Icons.check_circle_outline_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: ColorUtil.bangladeshGreen,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  label: Text(
                                    'Xác nhận: Lõi số ${tempSelectedCores.first}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showModalBottomSheetMedia() {
    showModalBottomSheet(
      useSafeArea: true,
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.image),
                title: const Text('Image'),
                onTap: _onChooseImages,
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Camera'),
                onTap: () {
                  getImage(ImageSource.camera);
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _onChooseImages() async {
    Navigator.of(context).pop();

    List<File>? files = await onGetMultiPhoto(
      context: context,
      funcPermission: () {},
      picker: _picker,
    );

    if (files != null && files.isNotEmpty) {
      List<File> compressedFiles = [];

      for (var file in files) {
        final targetPath = '${file.path}_compressed.jpg';

        final compressedFile = await FlutterImageCompress.compressAndGetFile(
          file.absolute.path,
          targetPath,
          quality: 85,
          format: CompressFormat.jpeg,
          keepExif: true,
        );

        if (compressedFile != null) {
          compressedFiles.add(File(compressedFile.path));
        } else {
          compressedFiles.add(file); // fallback nếu lỗi nén
        }
      }

      if (_listPath.length + compressedFiles.length <= 15) {
        setState(() {
          _isLoading = true;
        });
        _bloc.add(StaffNewOrderUploadImageEvent(compressedFiles));
      } else {
        context.showSnackBar('Chỉ được chọn tối đa 15 ảnh!');
        return;
      }
    }
  }

  Future getImage(ImageSource img) async {
    if (await Permission.camera.request().isGranted) {
      if (_listPath.length >= 15) {
        context.showSnackBar('Chỉ được chọn tối đa 15 ảnh!');
        return;
      } else {
        final picker = ImagePicker();
        File? galleryFile;
        final pickedFile = await picker.pickImage(
          source: img,
          imageQuality: 30,
        );
        List<File>? files = [];
        if (pickedFile != null) {
          galleryFile = File(pickedFile.path);
          files.add(galleryFile);
          if (_listPath.length + files.length <= 15) {
            setState(() {
              _isLoading = true;
            });
            _bloc.add(StaffNewOrderUploadImageEvent(files));
          } else {
            context.showSnackBar('Chỉ được chọn tối đa 15 ảnh!');
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            // is this context <<<
            const SnackBar(content: Text('Nothing is selected')),
          );
        }
      }
    } else {
      CustomAlertDialog.show(
        context,
        leftText: "Cài đặt",
        rightText: "Hủy",
        isLeftPositive: true,
        leftAction: () {
          Navigator.pop(context);
          openAppSettings();
        },
        content: 'Vui lòng cấp quyền truy cập camera.',
      );
    }
  }

  Future<List<File>?> onGetMultiPhoto({
    required BuildContext context,
    required ImagePicker picker,
    required Function funcPermission,
  }) async {
    bool isGranted = true;
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      isGranted = await Permission.photos.request().isGranted;
    }
    if (isGranted) {
      try {
        final pickedFiles = await picker.pickMultiImage(imageQuality: 30);

        if (pickedFiles.isNotEmpty) {
          final List<File> listFile = [];
          for (var item in pickedFiles) {
            File imageFile = File(item.path);
            listFile.add(imageFile);
          }
          return listFile;
        } else {
          // showSnackBarError(context: context, message: 'File error');
        }
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } else {
      funcPermission();
    }
    return null;
  }

  List<ProductModel> _getWarehouseMachineProducts() {
    final List<ProductModel> result = [];
    for (final name in _ktvWarehouseMachineItems) {
      final String normalized = name.trim().toLowerCase();
      final int? whProductId = _ktvWarehouseProductIdByName[normalized];
      ProductModel? matched;
      for (final p in _listProductsAll) {
        if ((whProductId != null && whProductId > 0 && p.id == whProductId) ||
            (p.name ?? '').trim().toLowerCase() == normalized) {
          matched = p;
          break;
        }
      }
      if (matched != null) {
        result.add(matched);
      } else {
        result.add(
          ProductModel(
            id: whProductId,
            name: name,
            categoryName: _ktvWarehouseCategoryByName[normalized],
          ),
        );
      }
    }
    return result;
  }

  Widget _selectNewProduct() {
    final ProductModel? selectedProduct = _getSelectedNewMachineProduct();
    final String selectedText = currentSelectedProductAllValue.text.trim();
    final int? coreCount = selectedProduct?.productFilterCores?.length;
    final bool isLocked = _hasPreassignedRentProduct && selectedText.isNotEmpty;
    final String? selectedSubtitle =
        (_isMachineInstallTask && selectedText.isNotEmpty)
        ? (_isSelectedNewMachineFromWarehouse
              ? 'Kho cá nhân KTV (có lưu xuống vật tư)'
              : 'Danh sách hệ thống (không lưu xuống vật tư)')
        : null;

    return _buildProductSelectorTrigger(
      leadingIcon: _isMachineInstallTask
          ? Icons.warehouse_outlined
          : Icons.add_box_outlined,
      placeholder: _isMachineInstallTask
          ? 'Chọn máy từ kho cá nhân KTV...'
          : 'Tìm và chọn sản phẩm thêm mới...',
      selectedTitle: selectedText.isNotEmpty ? selectedText : null,
      selectedSubtitle: selectedSubtitle,
      coreCount: coreCount,
      isLocked: isLocked,
      isLoading:
          _bloc.isLoadingProducts ||
          _bloc.isLoadingProductsAll ||
          (_isMachineInstallTask && _isLoadingWarehouse),
      onTap: _showNewProductPickerSheet,
      onClear: (selectedText.isNotEmpty && !isLocked)
          ? () {
              _isSelectedNewMachineFromWarehouse = false;
              _hasUserSelectedNewMachineSource = false;
              currentSelectedProductAllValue.clear();
              _syncSelectedMachineToCoreTable();
              setState(() {});
            }
          : null,
    );
  }

  void _showNewProductPickerSheet() {
    if (_isMachineInstallTask) {
      _showWarehouseMachinePickerSheet();
      return;
    }
    _showSystemNewProductPickerSheet(allowBackToWarehouse: false);
  }

  void _showWarehouseMachinePickerSheet() {
    final List<ProductModel> warehouseProducts = _getWarehouseMachineProducts();
    final String currentSelectedName = currentSelectedProductAllValue.text
        .trim();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return _SearchableProductSheet<ProductModel>(
          title: 'Chọn máy từ kho cá nhân',
          searchHint: 'Tìm máy lọc nước, ion kiềm, lọc tổng trong kho...',
          items: warehouseProducts,
          initialHeightFactor: 0.85,
          autofocus: warehouseProducts.isNotEmpty,
          matchesQuery: (sv, normalizedQuery) {
            final name = _normalizeSearchText(sv.name ?? '');
            final category = _normalizeSearchText(
              _ktvWarehouseCategoryByName[(sv.name ?? '')
                      .trim()
                      .toLowerCase()] ??
                  sv.categoryName ??
                  '',
            );
            return name.contains(normalizedQuery) ||
                category.contains(normalizedQuery);
          },
          normalizeText: _normalizeSearchText,
          bottomAction: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(sheetContext);
                _showSystemNewProductPickerSheet(allowBackToWarehouse: true);
              },
              icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
              label: const Text(
                'Không có trong kho? Chọn từ danh sách hệ thống',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: ColorUtil.bangladeshGreen,
                side: BorderSide(
                  color: ColorUtil.bangladeshGreen.withValues(alpha: 0.55),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          itemBuilder: (context, sv) {
            final String name = (sv.name ?? '').trim();
            final String normalizedKey = name.toLowerCase();
            final bool isSelected =
                _isSelectedNewMachineFromWarehouse &&
                name.isNotEmpty &&
                name.toLowerCase() == currentSelectedName.toLowerCase();
            final int coresLen = sv.productFilterCores?.length ?? 0;
            final String categoryName =
                _ktvWarehouseCategoryByName[normalizedKey] ??
                (sv.categoryName ?? '').trim();
            final int? stockQty = _ktvWarehouseQtyByName[normalizedKey];

            return Material(
              color: isSelected ? const Color(0xFFF0FDF4) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () {
                  _hasUserSelectedNewMachineSource = true;
                  _isSelectedNewMachineFromWarehouse = true;
                  currentSelectedProductAllValue.text = name;
                  _syncSelectedMachineToCoreTable();
                  _autoFillReplacementCoreNames(onlyIfEmpty: false);
                  setState(() {});
                  Navigator.pop(sheetContext);
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? ColorUtil.bangladeshGreen
                          : Colors.grey.shade200,
                      width: isSelected ? 1.4 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isSelected
                                    ? ColorUtil.bangladeshGreen
                                    : ColorUtil.raisinBlack,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                if (categoryName.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFF6FF),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      categoryName,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1D4ED8),
                                      ),
                                    ),
                                  ),
                                if (stockQty != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Tồn kho: $stockQty',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFB45309),
                                      ),
                                    ),
                                  ),
                                if (coresLen > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ColorUtil.bangladeshGreen
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '$coresLen lõi lọc',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: ColorUtil.bangladeshGreen,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isSelected)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: ColorUtil.bangladeshGreen,
                          size: 22,
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showSystemNewProductPickerSheet({required bool allowBackToWarehouse}) {
    final List<ProductModel> allProducts = _listProductsAll
        .where((sv) => (sv.name ?? '').trim().isNotEmpty)
        .toList();
    final String currentSelectedName = currentSelectedProductAllValue.text
        .trim();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return _SearchableProductSheet<ProductModel>(
          title: allowBackToWarehouse
              ? 'Chọn máy từ danh sách hệ thống'
              : 'Chọn sản phẩm thêm mới',
          searchHint: 'Nhập tên sản phẩm để tìm kiếm...',
          items: allProducts,
          initialHeightFactor: 0.85,
          autofocus: true,
          matchesQuery: (sv, normalizedQuery) {
            final name = _normalizeSearchText(sv.name ?? '');
            return name.contains(normalizedQuery);
          },
          normalizeText: _normalizeSearchText,
          bottomAction: allowBackToWarehouse
              ? SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _showWarehouseMachinePickerSheet();
                    },
                    icon: const Icon(Icons.warehouse_outlined, size: 18),
                    label: const Text(
                      'Quay lại chọn từ kho cá nhân KTV',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ColorUtil.bangladeshGreen,
                      side: BorderSide(
                        color: ColorUtil.bangladeshGreen.withValues(
                          alpha: 0.55,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                )
              : null,
          itemBuilder: (context, sv) {
            final String name = (sv.name ?? '').trim();
            final bool isSelected =
                (!_isMachineInstallTask ||
                    !_isSelectedNewMachineFromWarehouse) &&
                name.isNotEmpty &&
                name == currentSelectedName;
            final int coresLen = sv.productFilterCores?.length ?? 0;

            return Material(
              color: isSelected ? const Color(0xFFF0FDF4) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () {
                  _hasUserSelectedNewMachineSource = true;
                  _isSelectedNewMachineFromWarehouse = false;
                  currentSelectedProductAllValue.text = name;
                  _syncSelectedMachineToCoreTable();
                  _autoFillReplacementCoreNames(onlyIfEmpty: false);
                  setState(() {});
                  Navigator.pop(sheetContext);
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? ColorUtil.bangladeshGreen
                          : Colors.grey.shade200,
                      width: isSelected ? 1.4 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isSelected
                                    ? ColorUtil.bangladeshGreen
                                    : ColorUtil.raisinBlack,
                                height: 1.3,
                              ),
                            ),
                            if (coresLen > 0) ...[
                              const SizedBox(height: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: ColorUtil.bangladeshGreen.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '$coresLen lõi lọc',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: ColorUtil.bangladeshGreen,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isSelected)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: ColorUtil.bangladeshGreen,
                          size: 22,
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCard({
    required List<Widget> children,
    EdgeInsetsGeometry? padding,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 5.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: ColorUtil.bangladeshGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: ColorUtil.bangladeshGreen, size: 18),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: ColorUtil.raisinBlack,
              ),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String title, Widget valueWidget) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              title,
              style: const TextStyle(
                color: ColorUtil.spanishGray,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(flex: 3, child: valueWidget),
        ],
      ),
    );
  }

  Widget _buildInputRow(
    String title,
    Widget inputWidget, {
    double bottomPadding = 10.0,
    bool isRequired = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              text: title,
              style: const TextStyle(
                color: ColorUtil.raisinBlack,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              children: isRequired
                  ? const [
                      TextSpan(
                        text: ' *',
                        style: TextStyle(
                          color: ColorUtil.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ]
                  : null,
            ),
          ),
          const SizedBox(height: 5),
          inputWidget,
        ],
      ),
    );
  }

  Widget _buildTextFieldWrapper(Widget child) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
      child: child,
    );
  }

  Widget _paymentItem(String title, int value) {
    final bool isSelected = _bloc.paymentType == value;
    return Material(
      color: isSelected ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () {
          setState(() {
            _hasUserSelectedPayment = true;
            _bloc.paymentType = value;
          });
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? ColorUtil.bangladeshGreen
                  : Colors.grey.shade300,
              width: isSelected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 16,
                color: isSelected
                    ? ColorUtil.bangladeshGreen
                    : Colors.grey.shade500,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? ColorUtil.bangladeshGreen
                        : ColorUtil.raisinBlack,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class KeyValue {
  late TextEditingController key;
  late TextEditingController value;
  late TextEditingController quantity;
  List<int> selectedCores;
  bool isOtherService;
  String? replaceDate;
  int? productId;
  bool isFixedMachineRow;

  //late TextEditingController selectedDate;
  KeyValue(
    this.key,
    this.value, [
    TextEditingController? quantity,
    List<int>? selectedCores,
    this.isOtherService = false,
    this.replaceDate,
    this.productId,
    this.isFixedMachineRow = false,
  ]) : selectedCores = selectedCores ?? [] {
    this.quantity = quantity ?? TextEditingController(text: "1");
  }

  bool get hasCorePositionSelected =>
      isOtherService || selectedCores.isNotEmpty;

  String get corePositionLabel {
    if (isOtherService) return "Phụ kiện / Dịch vụ";
    if (selectedCores.isEmpty) return "";
    final sorted = [...selectedCores]..sort();
    if (sorted.length == 1) {
      return "Lõi số ${sorted.first}";
    }
    return "Combo ${sorted.join(', ')}";
  }

  String get coreNumberValue {
    if (isOtherService || selectedCores.isEmpty) return "0";
    final sorted = [...selectedCores]..sort();
    return sorted.join('|');
  }
}

class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.selection.baseOffset == 0) {
      return newValue;
    }

    String cleanText = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanText.isEmpty) {
      return newValue.copyWith(
        text: '',
        selection: const TextSelection.collapsed(offset: 0),
      );
    }

    double value = double.tryParse(cleanText) ?? 0;
    final formatter = NumberFormat.decimalPattern('vi_VN');
    String formatted = formatter.format(value);

    return newValue.copyWith(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _SearchableProductSheet<T> extends StatefulWidget {
  final String title;
  final String searchHint;
  final List<T> items;
  final double initialHeightFactor;
  final bool autofocus;
  final String Function(String) normalizeText;
  final bool Function(T item, String normalizedQuery) matchesQuery;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget? bottomAction;

  const _SearchableProductSheet({
    required this.title,
    required this.searchHint,
    required this.items,
    required this.initialHeightFactor,
    required this.autofocus,
    required this.normalizeText,
    required this.matchesQuery,
    required this.itemBuilder,
    this.bottomAction,
  });

  @override
  State<_SearchableProductSheet<T>> createState() =>
      _SearchableProductSheetState<T>();
}

class _SearchableProductSheetState<T>
    extends State<_SearchableProductSheet<T>> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String query = widget.normalizeText(_searchController.text);
    final List<T> filtered = query.isEmpty
        ? widget.items
        : widget.items
              .where((item) => widget.matchesQuery(item, query))
              .toList();

    final mediaQuery = MediaQuery.of(context);
    final double keyboardHeight = mediaQuery.viewInsets.bottom;
    final double availableHeight =
        mediaQuery.size.height - keyboardHeight - mediaQuery.padding.top;
    final double sheetHeight = keyboardHeight > 0
        ? (availableHeight * 0.94).clamp(240.0, availableHeight)
        : mediaQuery.size.height * widget.initialHeightFactor;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: SizedBox(
        height: sheetHeight,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: ColorUtil.raisinBlack,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: ColorUtil.bangladeshGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${filtered.length} sản phẩm',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: ColorUtil.bangladeshGreen,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextField(
                controller: _searchController,
                autofocus: widget.autofocus,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade500,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: ColorUtil.bangladeshGreen,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: Icon(
                            Icons.cancel_rounded,
                            size: 18,
                            color: Colors.grey.shade400,
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: const Color(0xFFF4F6F8),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: ColorUtil.bangladeshGreen,
                      width: 1.2,
                    ),
                  ),
                ),
              ),
            ),
            Divider(height: 1, color: Colors.grey.shade200),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 44,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Không tìm thấy sản phẩm phù hợp',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            if (_searchController.text.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                                child: const Text(
                                  'Xóa từ khóa tìm kiếm',
                                  style: TextStyle(
                                    color: ColorUtil.bangladeshGreen,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) =>
                          widget.itemBuilder(context, filtered[index]),
                    ),
            ),
            if (widget.bottomAction != null) ...[
              Divider(height: 1, color: Colors.grey.shade200),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  mediaQuery.padding.bottom > 0
                      ? mediaQuery.padding.bottom + 8
                      : 14,
                ),
                child: widget.bottomAction!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
