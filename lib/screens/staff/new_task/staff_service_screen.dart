// ignore_for_file: use_build_context_synchronously

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:socbay/blocs/staff/new_task/staff_service_screen_bloc.dart';
import 'package:socbay/blocs/staff/new_task/staff_service_screen_event.dart';
import 'package:socbay/blocs/staff/new_task/staff_service_screen_state.dart';
import 'package:socbay/blocs/tab_bar/tab_bar_bloc.dart';
import 'package:socbay/blocs/tab_bar/tab_bar_event.dart';
import 'package:socbay/blocs/task/task_screen_bloc.dart';
import 'package:socbay/blocs/task/task_screen_event.dart';
import 'package:socbay/config/app_config.dart';
import 'package:socbay/data/model/home_service_model.dart';
import 'package:socbay/data/model/machine_model.dart';
import 'package:socbay/data/model/order_model.dart';
import 'package:socbay/data/model/request/create_task_request.dart';
import 'package:socbay/data/model/request/user_address_request.dart';
import 'package:socbay/data/model/task_model.dart';
import 'package:socbay/services/local_notification_service.dart';
import 'package:socbay/utils/color_util.dart';
import 'package:socbay/utils/context_extension.dart';
import 'package:socbay/utils/date_util.dart';
import 'package:socbay/utils/file_util.dart';
import 'package:socbay/utils/image_util.dart';
import 'package:socbay/widgets/button_widget.dart';
import 'package:socbay/widgets/dialog/custom_alert_dialog.dart';
import 'package:socbay/widgets/loading_indicator.dart';
import 'package:socbay/widgets/my_app_bar.dart';
import 'package:location/location.dart' as location_dart;
import 'package:socbay/widgets/text_field_default.dart';
import 'package:image/image.dart' as img;

import 'package:socbay/data/data_provider/api_endpoints.dart';
import 'package:socbay/data/model/product_model.dart';
import 'staff_service_screen_sale.dart';
import '../../../application.dart';
import '../../../data/model/user_model.dart';
import '../../my_task/my_task/my_task_tab.dart';
import '../technique/technique_screen.dart';

class StaffServiceScreen extends StatefulWidget {
  final TaskOrderType initialOrderType;

  const StaffServiceScreen({
    super.key,
    this.initialOrderType = TaskOrderType.service,
  });

  @override
  State<StaffServiceScreen> createState() => _ServiceScreenState();
}

class _ServiceScreenState extends State<StaffServiceScreen> {
  late StaffServiceScreenBloc _bloc;

  late TextEditingController staffFavoriteTxtController;
  late TextEditingController describeRequestTxtController;
  late TextEditingController _nameTextController;
  late TextEditingController addressSPRequestTxtController;

  late TextEditingController _addressTextController;
  late TextEditingController _customServiceNameController;

  bool get _isOtherServiceSelected => _currentSelectedValue == '6';

  String _currentText = '';
  location_dart.LocationData? locationData;
  late LocaNotificationService service;

  int? _notificationIndex;
  List<HomeServiceModel> _listService = [];
  final List<OrderModel> _listProducts = [];
  final List<String> _listPath = [];
  String? _currentSelectedValue;
  int _currentSelectedProductValue = 0;
  String _dateStart = '';
  String _timeStart = '';
  bool _addNewCustomer = false;
  DateTime? selectedDate;
  TimeOfDay? selectedTime;
  late final ImagePicker _picker;
  final customerController = TextEditingController();
  late TabBarBloc _tabBarBloc;
  UserModel? _favouriteStaff;
  UserModel? _machineSeller;
  bool _isCustomerMachineSeller = false;
  late TaskOrderType _selectedOrderType;
  bool _isLongDistance = false;

  @override
  void initState() {
    _bloc = BlocProvider.of(context);
    _selectedOrderType = widget.initialOrderType;
    _tabBarBloc = BlocProvider.of<TabBarBloc>(context);
    staffFavoriteTxtController = TextEditingController();
    describeRequestTxtController = TextEditingController();
    _nameTextController = TextEditingController();
    _addressTextController = TextEditingController();
    _customServiceNameController = TextEditingController();
    addressSPRequestTxtController = TextEditingController();
    service = LocaNotificationService.instance;
    service.initialize();
    listenToNotification();
    _listService = _selectedOrderType == TaskOrderType.rent
        ? HomeServiceModel.rentTaskServiceList
        : HomeServiceModel.taskServiceList;
    _listProducts.add(
      OrderModel(id: 0, product: MachineModel(id: 0, name: "--Chọn máy--")),
    );
    final rawIdx = int.tryParse(_bloc.args['index']?.toString() ?? '') ?? 0;
    final safeIdx = _listService.isEmpty
        ? 0
        : rawIdx.clamp(0, _listService.length - 1).toInt();
    _currentSelectedValue = _listService.isNotEmpty
        ? _listService[safeIdx].id.toString()
        : null;
    _picker = ImagePicker();

    if (selectedDate != null) {
      setState(() {
        _dateStart = selectedDate!.toDateString(format: 'dd/MM/yyyy');
      });
    } else {
      setState(() {
        _dateStart = DateTime.now().toDateString(format: 'dd/MM/yyyy');
      });
    }

    if (selectedTime != null) {
      setState(() {
        _timeStart = selectedTime!.toTimeString();
      });
    } else {
      setState(() {
        _timeStart = DateFormat('HH:mm').format(DateTime.now());
      });
    }
    customerController.addListener(_onSearchCustomer);
    _bloc.add(const StaffServiceScreenGetMachineSellersEvent());
    super.initState();
  }

  @override
  void dispose() {
    staffFavoriteTxtController.dispose();
    describeRequestTxtController.dispose();
    _nameTextController.dispose();
    _addressTextController.dispose();
    _customServiceNameController.dispose();
    customerController.dispose();
    addressSPRequestTxtController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<StaffServiceScreenBloc, StaffServiceScreenState>(
      builder: _builder,
      listener: _listener,
    );
  }

  void _listener(BuildContext context, StaffServiceScreenState state) {
    if (state is StaffServiceScreenCheckCustomerSuccessState) {
      _listProducts.clear();
      _listProducts.add(
        OrderModel(
          id: 0,
          product: MachineModel(id: 0, name: "--Chọn máy--"),
          proad: ProductModel(address: "chọn máy"),
        ),
      );
      for (var element in _bloc.listProducts) {
        if (_productName(element).isNotEmpty) {
          _listProducts.add(element);
        }
      }
      setState(() {
        _resetSelectedProductIfHidden();
        _addNewCustomer = false;
        customerController.text = _bloc.customerInfor?.username ?? '';
      });
    }
    if (state is StaffServiceScreenCheckCustomerFailedState) {
      setState(() {
        _addNewCustomer = true;
      });
    }

    if (state is StaffServiceScreenChangeTypeServiceState) {
      setState(() {
        _currentSelectedValue = state.typeService;
        if (!_isOtherServiceSelected) {
          _customServiceNameController.clear();
        }
      });
    }

    if (state is StaffServiceScreenCreateTaskSuccessState) {
      CustomAlertDialog.show(
        context,
        content: "Đăng ký dịch vụ thành công",
        leftText: "Ok",
        isLeftPositive: true,
        backListener: () {},
        isShowTitle: false,
        leftAction: () async {
          _tabBarBloc.add(const TabBarPressed(index: 1));
          context.read<TaskScreenBloc>().add(
            const StaffTaskScreenGetTaskByDayEvent(isRefresh: true),
          );
          Navigator.popUntil(context, (route) => route.isFirst);
        },
      );
    }

    if (state is StaffServiceScreenCreateTaskFailedState) {
      context.showSnackBar(state.message);
    }

    if (state is StaffServiceScreenUploadImageSuccessState) {
      for (var element in state.paths) {
        setState(() {
          _listPath.add(element);
        });
      }
    }
    if (state is UserAddressScreenCreateAddressSuccessState) {
      context.showSnackBar('Thêm khách hàng thành công!');
      setState(() {
        _addNewCustomer = false;
        _currentText = '';
        _onSearchCustomer();
      });
    }
    if (state is UserAddressScreenCreateAddressFailState) {
      context.showSnackBar('Thêm khách hàng thất bại!');
    }
  }

  // ─── helpers ───────────────────────────────────────────────────────────────

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16.0),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: ColorUtil.bangladeshGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: ColorUtil.bangladeshGreen, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: ColorUtil.raisinBlack,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── builder ───────────────────────────────────────────────────────────────

  Widget _builder(BuildContext context, StaffServiceScreenState state) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: MyAppBar(
        isBackNavigation: true,
        title: 'Đăng ký công việc',
        centerTitle: true,
      ),
      body: LoadingIndicator(
        isLoading: _bloc.isLoading,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                _buildCardServiceAndCustomer(),
                const SizedBox(height: 16),
                _buildCardScheduling(),
                const SizedBox(height: 16),
                _buildCardStaffAndRequest(),
                const SizedBox(height: 16),
                _buildCardMedia(),
                const SizedBox(height: 32),
                _buildBookingButton(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── card 1: dịch vụ, khách hàng, máy ─────────────────────────────────────

  Widget _buildCardServiceAndCustomer() {
    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            '1. Thông tin dịch vụ & Khách hàng',
            Icons.home_repair_service_rounded,
          ),
          _buildOrderTypeDropdown(),
          const SizedBox(height: 16),
          _buildDropdownField(),
          if (_isOtherServiceSelected) ...[
            const SizedBox(height: 16),
            _buildCustomServiceNameField(),
          ],
          const SizedBox(height: 16),
          _buildLongDistanceSwitch(),
          const SizedBox(height: 16),
          _buildSearchCustomer(),
          const SizedBox(height: 16),
          _buildDropdownFieldPruducts(),
        ],
      ),
    );
  }

  Widget _buildDropdownField() {
    final hasValue = _listService.any(
      (e) => e.id.toString() == _currentSelectedValue,
    );
    return DropdownButtonFormField<String>(
      key: ValueKey(
        'service_${_selectedOrderType.name}_${hasValue ? _currentSelectedValue : ''}',
      ),
      initialValue: hasValue ? _currentSelectedValue : null,
      decoration: InputDecoration(
        labelText: 'Loại dịch vụ',
        labelStyle: TextStyle(
          color: ColorUtil.bangladeshGreen.withValues(alpha: 0.8),
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
        prefixIcon: const Icon(
          Icons.construction_rounded,
          color: ColorUtil.bangladeshGreen,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: ColorUtil.bangladeshGreen,
            width: 1.5,
          ),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      isExpanded: true,
      hint: const Text(
        'Chọn loại dịch vụ',
        style: TextStyle(color: ColorUtil.silverChalice, fontSize: 14),
      ),
      icon: const Icon(
        Icons.arrow_drop_down_rounded,
        color: ColorUtil.spanishGray,
        size: 28,
      ),
      onChanged: (String? newValue) {
        if (newValue != null) {
          _bloc.add(StaffServiceScreenChangeTypeServiceEvent(newValue));
        }
      },
      items: _listService.map((HomeServiceModel sv) {
        return DropdownMenuItem<String>(
          value: sv.id.toString(),
          child: Text(
            sv.name ?? '',
            style: const TextStyle(fontSize: 14, color: ColorUtil.raisinBlack),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCustomServiceNameField() {
    return TextField(
      controller: _customServiceNameController,
      style: const TextStyle(fontSize: 14, color: ColorUtil.raisinBlack),
      decoration: InputDecoration(
        labelText: 'Tên dịch vụ khác',
        hintText: 'Nhập tên dịch vụ...',
        labelStyle: TextStyle(
          color: ColorUtil.bangladeshGreen.withValues(alpha: 0.8),
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: const TextStyle(
          color: ColorUtil.silverChalice,
          fontSize: 14,
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
        prefixIcon: const Icon(
          Icons.edit_note_rounded,
          color: ColorUtil.bangladeshGreen,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: ColorUtil.bangladeshGreen,
            width: 1.5,
          ),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildLongDistanceSwitch() {
    return InkWell(
      onTap: () {
        setState(() {
          _isLongDistance = !_isLongDistance;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _isLongDistance
                ? ColorUtil.bangladeshGreen.withValues(alpha: 0.5)
                : Colors.grey.shade200,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.explore_outlined,
              color: ColorUtil.bangladeshGreen,
              size: 22,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Đơn xa',
                style: TextStyle(
                  color: ColorUtil.raisinBlack,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              _isLongDistance ? 'Có' : 'Không',
              style: TextStyle(
                color: _isLongDistance ? ColorUtil.red : ColorUtil.spanishGray,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 8),
            Switch(
              value: _isLongDistance,
              activeThumbColor: ColorUtil.bangladeshGreen,
              onChanged: (bool value) {
                setState(() {
                  _isLongDistance = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderTypeDropdown() {
    return DropdownButtonFormField<TaskOrderType>(
      initialValue: _selectedOrderType,
      decoration: InputDecoration(
        labelText: 'Loại đơn',
        labelStyle: TextStyle(
          color: ColorUtil.bangladeshGreen.withValues(alpha: 0.8),
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
        prefixIcon: const Icon(
          Icons.receipt_long_rounded,
          color: ColorUtil.bangladeshGreen,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: ColorUtil.bangladeshGreen,
            width: 1.5,
          ),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      isExpanded: true,
      icon: const Icon(
        Icons.arrow_drop_down_rounded,
        color: ColorUtil.spanishGray,
        size: 28,
      ),
      onChanged: (TaskOrderType? newValue) {
        if (newValue != null) {
          setState(() {
            _selectedOrderType = newValue;
            _listService = _selectedOrderType == TaskOrderType.rent
                ? HomeServiceModel.rentTaskServiceList
                : HomeServiceModel.taskServiceList;
            final exists = _listService.any(
              (e) => e.id.toString() == _currentSelectedValue,
            );
            if (!exists && _listService.isNotEmpty) {
              _currentSelectedValue = _listService.first.id.toString();
              _customServiceNameController.clear();
            }
            _resetSelectedProductIfHidden();
          });
        }
      },
      items: const [
        DropdownMenuItem<TaskOrderType>(
          value: TaskOrderType.service,
          child: Text(
            'Đơn Dịch Vụ',
            style: TextStyle(fontSize: 14, color: ColorUtil.raisinBlack),
          ),
        ),
        DropdownMenuItem<TaskOrderType>(
          value: TaskOrderType.rent,
          child: Text(
            'Đơn Thuê/ Đại lý',
            style: TextStyle(fontSize: 14, color: ColorUtil.raisinBlack),
          ),
        ),
      ],
    );
  }

  List<OrderModel> get _displayedProducts {
    final targetLabel =
        _selectedOrderType == TaskOrderType.rent ? 'thuê' : 'bán';
    return _listProducts
        .where(
          (item) =>
              item.id == 0 ||
              item.orderTypeLabel?.trim().toLowerCase() == targetLabel,
        )
        .toList();
  }

  String _productName(OrderModel item) {
    return item.product?.name ?? item.proad?.name ?? '';
  }

  void _resetSelectedProductIfHidden() {
    final hasSelectedProduct = _displayedProducts.any(
      (item) => item.id == _currentSelectedProductValue,
    );
    if (!hasSelectedProduct) {
      _currentSelectedProductValue = 0;
      addressSPRequestTxtController.clear();
    }
  }

  Widget _buildSearchCustomer() {
    if (_addNewCustomer) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  keyboardType: TextInputType.number,
                  controller: customerController,
                  style: const TextStyle(
                    color: ColorUtil.raisinBlack,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    labelText: 'SĐT Khách hàng',
                    labelStyle: TextStyle(
                      color: ColorUtil.bangladeshGreen.withValues(alpha: 0.8),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    prefixIcon: const Icon(
                      Icons.phone_outlined,
                      color: ColorUtil.bangladeshGreen,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.grey.shade200,
                        width: 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: ColorUtil.bangladeshGreen,
                        width: 1.5,
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: _addCustomer,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: ColorUtil.brightYellow,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: ColorUtil.brightYellow.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.person_add_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Không tìm thấy khách hàng. Nhấn + để thêm mới.',
            style: TextStyle(color: ColorUtil.brightYellow, fontSize: 12),
          ),
        ],
      );
    } else {
      return TextField(
        keyboardType: TextInputType.number,
        controller: customerController,
        style: const TextStyle(color: ColorUtil.raisinBlack, fontSize: 14),
        decoration: InputDecoration(
          labelText: 'SĐT Khách hàng',
          labelStyle: TextStyle(
            color: ColorUtil.bangladeshGreen.withValues(alpha: 0.8),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          filled: true,
          fillColor: Colors.grey.shade50,
          prefixIcon: const Icon(
            Icons.phone_outlined,
            color: ColorUtil.bangladeshGreen,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: ColorUtil.bangladeshGreen,
              width: 1.5,
            ),
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      );
    }
  }

  Widget _buildDropdownFieldPruducts() {
    final displayedProducts = _displayedProducts;
    final hasProduct = displayedProducts.any(
      (e) => e.id == _currentSelectedProductValue,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: hasProduct
              ? _currentSelectedProductValue.toString()
              : null,
          decoration: InputDecoration(
            labelText: 'Chọn máy / thiết bị',
            labelStyle: TextStyle(
              color: ColorUtil.bangladeshGreen.withValues(alpha: 0.8),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
            prefixIcon: const Icon(
              Icons.devices_other_rounded,
              color: ColorUtil.bangladeshGreen,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: ColorUtil.bangladeshGreen,
                width: 1.5,
              ),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          isExpanded: true,
          icon: const Icon(
            Icons.arrow_drop_down_rounded,
            color: ColorUtil.spanishGray,
            size: 28,
          ),
          onChanged: (String? newValue) {
            setState(() {
              _currentSelectedProductValue = int.parse(newValue ?? '0');
              final matched = displayedProducts.where(
                (item) =>
                    item.id.toString() ==
                    _currentSelectedProductValue.toString(),
              );
              if (matched.isNotEmpty) {
                addressSPRequestTxtController.text =
                    matched.first.address ?? '';
              }
            });
          },
          items: displayedProducts.map((OrderModel sv) {
            return DropdownMenuItem<String>(
              value: sv.id.toString(),
              child: Text(
                _productName(sv),
                style: const TextStyle(
                  fontSize: 14,
                  color: ColorUtil.raisinBlack,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: addressSPRequestTxtController,
          maxLines: 2,
          cursorColor: ColorUtil.bangladeshGreen,
          style: const TextStyle(fontSize: 14, color: ColorUtil.raisinBlack),
          decoration: InputDecoration(
            labelText: 'Vị trí lắp đặt chi tiết',
            labelStyle: TextStyle(
              color: ColorUtil.bangladeshGreen.withValues(alpha: 0.8),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
            prefixIcon: const Icon(
              Icons.location_on_outlined,
              color: ColorUtil.bangladeshGreen,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: ColorUtil.bangladeshGreen,
                width: 1.5,
              ),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            hintText: 'Nhập vị trí lắp đặt chi tiết...',
            hintStyle: const TextStyle(
              color: ColorUtil.silverChalice,
              fontSize: 13,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  // ─── card 2: lịch hẹn ──────────────────────────────────────────────────────

  Widget _buildCardScheduling() {
    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            '2. Thời gian hẹn lịch',
            Icons.calendar_month_rounded,
          ),
          Row(
            children: [
              Expanded(
                child: _buildPickerTile(
                  title: 'Ngày thực hiện',
                  value: _dateStart.isEmpty ? 'Chọn ngày' : _dateStart,
                  icon: Icons.calendar_today_rounded,
                  onTap: _onTapDateStart,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildPickerTile(
                  title: 'Giờ bắt đầu',
                  value: _timeStart.isEmpty ? 'Chọn giờ' : _timeStart,
                  icon: Icons.access_time_rounded,
                  onTap: _onTapTimeStart,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPickerTile({
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final hasValue =
        value != 'Chọn ngày' && value != 'Chọn giờ' && value.isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasValue
                ? ColorUtil.bangladeshGreen.withValues(alpha: 0.3)
                : Colors.grey.shade200,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: hasValue
                  ? ColorUtil.bangladeshGreen
                  : ColorUtil.spanishGray,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: ColorUtil.spanishGray,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      color: hasValue
                          ? ColorUtil.raisinBlack
                          : ColorUtil.silverChalice,
                      fontSize: 14,
                      fontWeight: hasValue
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── card 3: thợ ưa thích & mô tả ─────────────────────────────────────────

  Widget _buildCardStaffAndRequest() {
    final isSale = App.instance.userApp?.isUserSale() == true;
    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            '3. Kỹ thuật viên & Nội dung yêu cầu',
            Icons.person_pin_rounded,
          ),
          if (isSale) ...[
            _buildFavoriteStaffSelector(),
            const SizedBox(height: 12),
          ],
          if (_currentSelectedValue == '4') ...[
            _buildMachineSellerSelector(),
            const SizedBox(height: 16),
          ],
          _buildFormDescribe(
            'Nhập chi tiết mô tả yêu cầu công việc hoặc lưu ý đặc biệt tại đây...',
            describeRequestTxtController,
            Icons.edit_note_rounded,
            null,
          ),
        ],
      ),
    );
  }

  Widget _buildFavoriteStaffSelector() {
    if (_favouriteStaff == null) {
      return InkWell(
        onTap: _onChooseFavouriteStaff,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200, width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: ColorUtil.bangladeshGreen.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: ColorUtil.bangladeshGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kỹ thuật viên ưa thích',
                      style: TextStyle(
                        color: ColorUtil.raisinBlack,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Nhấn để chọn kỹ thuật viên yêu thích (Tùy chọn)',
                      style: TextStyle(
                        color: ColorUtil.spanishGray,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: ColorUtil.spanishGray,
                size: 16,
              ),
            ],
          ),
        ),
      );
    }

    final initial = _favouriteStaff?.username?.isNotEmpty == true
        ? _favouriteStaff!.username![0].toUpperCase()
        : 'S';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ColorUtil.bangladeshGreen, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: ColorUtil.bangladeshGreen.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: ColorUtil.bangladeshGreen,
            child: Text(
              initial,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _favouriteStaff?.username ?? '',
                  style: const TextStyle(
                    color: ColorUtil.raisinBlack,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Kỹ thuật viên yêu thích',
                  style: TextStyle(
                    color: ColorUtil.bangladeshGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.close_rounded,
              color: ColorUtil.spanishGray,
              size: 20,
            ),
            onPressed: () => setState(() => _favouriteStaff = null),
          ),
        ],
      ),
    );
  }

  Widget _buildMachineSellerSelector() {
    if (!_isCustomerMachineSeller && _machineSeller == null) {
      return InkWell(
        onTap: _onChooseMachineSeller,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200, width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: ColorUtil.bangladeshGreen.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: ColorUtil.bangladeshGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Người bán máy',
                      style: TextStyle(
                        color: ColorUtil.raisinBlack,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Nhấn để chọn người bán máy',
                      style: TextStyle(
                        color: ColorUtil.spanishGray,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: ColorUtil.spanishGray,
                size: 16,
              ),
            ],
          ),
        ),
      );
    }

    final displayName = _isCustomerMachineSeller
        ? 'Máy của khách hàng'
        : (_machineSeller?.username ?? '');
    final subtitleText = _isCustomerMachineSeller
        ? ((_bloc.customerInfor?.username?.isNotEmpty == true)
              ? 'Khách hàng: ${_bloc.customerInfor!.username}'
              : 'Sử dụng Tên của khách hàng được chọn')
        : 'Người bán máy';
    final initial = _isCustomerMachineSeller
        ? 'K'
        : (_machineSeller?.username?.isNotEmpty == true
              ? _machineSeller!.username![0].toUpperCase()
              : 'S');

    return InkWell(
      onTap: _onChooseMachineSeller,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ColorUtil.bangladeshGreen, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: ColorUtil.bangladeshGreen.withValues(alpha: 0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: ColorUtil.bangladeshGreen,
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    style: const TextStyle(
                      color: ColorUtil.raisinBlack,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitleText,
                    style: const TextStyle(
                      color: ColorUtil.bangladeshGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.close_rounded,
                color: ColorUtil.spanishGray,
                size: 20,
              ),
              onPressed: () => setState(() {
                _machineSeller = null;
                _isCustomerMachineSeller = false;
              }),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onChooseMachineSeller() async {
    if (_bloc.machineSellers.isEmpty && !_bloc.isLoadingMachineSellers) {
      _bloc.add(const StaffServiceScreenGetMachineSellersEvent());
    }

    String searchQuery = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return BlocBuilder<StaffServiceScreenBloc, StaffServiceScreenState>(
          bloc: _bloc,
          builder: (context, state) {
            return StatefulBuilder(
              builder: (context, setModalState) {
                final query = searchQuery.trim().toLowerCase();
                final showCustomerOption =
                    query.isEmpty ||
                    'máy của khách hàng'.contains(query) ||
                    'may cua khach hang'.contains(query);
                final filteredUsers = _bloc.machineSellers.where((user) {
                  if (query.isEmpty) return true;
                  final name = (user.username ?? '').toLowerCase();
                  final phone = (user.phone ?? '').toLowerCase();
                  return name.contains(query) || phone.contains(query);
                }).toList();

                final totalItems =
                    (showCustomerOption ? 1 : 0) + filteredUsers.length;

                return SafeArea(
                  child: SizedBox(
                    height: MediaQuery.of(context).size.height * 0.72,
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
                              const Expanded(
                                child: Text(
                                  'Chọn người bán máy',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: ColorUtil.raisinBlack,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: 'Tìm theo tên hoặc số điện thoại...',
                              prefixIcon: const Icon(Icons.search_rounded),
                              isDense: true,
                              filled: true,
                              fillColor: Colors.grey.shade100,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onChanged: (value) {
                              setModalState(() => searchQuery = value);
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Divider(height: 1),
                        Expanded(
                          child:
                              _bloc.isLoadingMachineSellers &&
                                  _bloc.machineSellers.isEmpty
                              ? const Center(child: CircularProgressIndicator())
                              : totalItems == 0
                              ? const Center(
                                  child: Text(
                                    'Không tìm thấy người bán máy phù hợp',
                                    style: TextStyle(
                                      color: ColorUtil.spanishGray,
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  itemCount: totalItems,
                                  separatorBuilder: (_, _) =>
                                      const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    if (showCustomerOption && index == 0) {
                                      return ListTile(
                                        leading: CircleAvatar(
                                          backgroundColor:
                                              _isCustomerMachineSeller
                                              ? ColorUtil.bangladeshGreen
                                              : ColorUtil.bangladeshGreen
                                                    .withValues(alpha: 0.12),
                                          child: Icon(
                                            Icons.person_outline_rounded,
                                            color: _isCustomerMachineSeller
                                                ? Colors.white
                                                : ColorUtil.bangladeshGreen,
                                          ),
                                        ),
                                        title: const Text(
                                          'Máy của khách hàng',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: ColorUtil.raisinBlack,
                                          ),
                                        ),
                                        subtitle:
                                            (_bloc
                                                    .customerInfor
                                                    ?.username
                                                    ?.isNotEmpty ==
                                                true)
                                            ? Text(
                                                '${_bloc.customerInfor!.username} (${_bloc.customerInfor?.phone ?? ''})',
                                                style: const TextStyle(
                                                  color: ColorUtil.spanishGray,
                                                ),
                                              )
                                            : const Text(
                                                'Lấy thông tin của khách hàng đã chọn',
                                                style: TextStyle(
                                                  color: ColorUtil.spanishGray,
                                                ),
                                              ),
                                        trailing: _isCustomerMachineSeller
                                            ? const Icon(
                                                Icons.check_circle_rounded,
                                                color:
                                                    ColorUtil.bangladeshGreen,
                                              )
                                            : null,
                                        onTap: () {
                                          setState(() {
                                            _isCustomerMachineSeller = true;
                                            _machineSeller = null;
                                          });
                                          Navigator.of(context).pop();
                                        },
                                      );
                                    }

                                    final userIndex = showCustomerOption
                                        ? index - 1
                                        : index;
                                    final user = filteredUsers[userIndex];
                                    final isPicked =
                                        !_isCustomerMachineSeller &&
                                        _machineSeller?.id == user.id;
                                    final userInitial =
                                        (user.username?.isNotEmpty == true)
                                        ? user.username![0].toUpperCase()
                                        : 'U';
                                    return ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: isPicked
                                            ? ColorUtil.bangladeshGreen
                                            : ColorUtil.bangladeshGreen
                                                  .withValues(alpha: 0.12),
                                        child: Text(
                                          userInitial,
                                          style: TextStyle(
                                            color: isPicked
                                                ? Colors.white
                                                : ColorUtil.bangladeshGreen,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      title: Text(
                                        user.username ?? '',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: ColorUtil.raisinBlack,
                                        ),
                                      ),
                                      subtitle: (user.phone ?? '').isNotEmpty
                                          ? Text(
                                              user.phone!,
                                              style: const TextStyle(
                                                color: ColorUtil.spanishGray,
                                              ),
                                            )
                                          : null,
                                      trailing: isPicked
                                          ? const Icon(
                                              Icons.check_circle_rounded,
                                              color: ColorUtil.bangladeshGreen,
                                            )
                                          : null,
                                      onTap: () {
                                        setState(() {
                                          _isCustomerMachineSeller = false;
                                          _machineSeller = user;
                                        });
                                        Navigator.of(context).pop();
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
      },
    );
  }

  Widget _buildFormDescribe(
    String placeHolder,
    TextEditingController controller,
    IconData iconPrefix,
    IconData? iconSuffix, {
    bool isReadOnly = false,
  }) {
    return TextFormField(
      readOnly: isReadOnly,
      keyboardType: TextInputType.multiline,
      controller: controller,
      maxLines: 4,
      cursorColor: ColorUtil.bangladeshGreen,
      style: const TextStyle(fontSize: 14, color: ColorUtil.raisinBlack),
      decoration: InputDecoration(
        labelText: 'Mô tả chi tiết yêu cầu',
        labelStyle: TextStyle(
          color: ColorUtil.bangladeshGreen.withValues(alpha: 0.8),
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        alignLabelWithHint: true,
        filled: true,
        fillColor: Colors.grey.shade50,
        prefixIcon: Padding(
          padding: const EdgeInsets.only(bottom: 50.0),
          child: Icon(iconPrefix, color: ColorUtil.bangladeshGreen),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: ColorUtil.bangladeshGreen,
            width: 1.5,
          ),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        hintText: placeHolder,
        hintStyle: const TextStyle(
          color: ColorUtil.silverChalice,
          fontSize: 13,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }

  // ─── card 4: hình ảnh ──────────────────────────────────────────────────────

  Widget _buildCardMedia() {
    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            '4. Hình ảnh minh họa',
            Icons.photo_library_rounded,
          ),
          const Text(
            'Tải lên tối đa 4 ảnh chụp thực tế vị trí hoặc thiết bị để kỹ thuật viên chuẩn bị chu đáo nhất.',
            style: TextStyle(
              color: ColorUtil.graniteGray,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 110,
            child: ListView.builder(
              itemCount: _listPath.length < 4 ? _listPath.length + 1 : 4,
              scrollDirection: Axis.horizontal,
              shrinkWrap: true,
              itemBuilder: (BuildContext context, int index) {
                if (index == _listPath.length && _listPath.length < 4) {
                  return _buildDefaultItemMedia();
                }
                return _buildItemMedia(_listPath[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDefaultItemMedia() {
    return GestureDetector(
      onTap: _showModalBottomSheetMedia,
      child: Container(
        width: 100,
        height: 100,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: ColorUtil.bangladeshGreen.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_a_photo_outlined,
              color: ColorUtil.bangladeshGreen,
              size: 24,
            ),
            SizedBox(height: 6),
            Text(
              'Tải ảnh lên',
              style: TextStyle(
                color: ColorUtil.bangladeshGreen,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemMedia(String path) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      width: 100,
      height: 100,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ImageUtil.loadNetWorkImage(
              url: "$protocol${AppConfig.instance.values.apiUrl}$path",
              width: 100,
              height: 100,
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: () => setState(() => _listPath.remove(path)),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── nút đặt lịch ──────────────────────────────────────────────────────────

  Widget _buildBookingButton() {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        color: ColorUtil.bangladeshGreen,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: ColorUtil.bangladeshGreen.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _onCreateTask(_notificationIndex ?? 0),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'ĐẶT LỊCH NGAY',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── business logic ────────────────────────────────────────────────────────

  Future _onCreateTask(int index) async {
    if (_currentSelectedValue == "") {
      context.showSnackBar("Vui lòng chọn loại dịch vụ!");
      return;
    }
    if (_dateStart.isEmpty || _timeStart.isEmpty) {
      context.showSnackBar("Vui lòng chọn ngày và giờ bắt đầu!");
      return;
    }
    String? serviceName;
    if (_isOtherServiceSelected) {
      final customName = _customServiceNameController.text.trim();
      if (customName.isEmpty) {
        context.showSnackBar("Vui lòng nhập tên dịch vụ khác!");
        return;
      }
      serviceName = customName;
    } else {
      for (var i in _listService) {
        if (i.id == int.parse(_currentSelectedValue ?? "1")) {
          serviceName = i.name;
        }
      }
    }
    var orderDetailId = _listProducts
        .where((element) => element.id == _currentSelectedProductValue)
        .first
        .id;
    _bloc.add(
      StaffServiceScreenCreateTaskEvent(
        CreateTaskRequest(
          type: 1,
          name: serviceName,
          des: describeRequestTxtController.text,
          status: _favouriteStaff?.id == null ? 1 : 5,
          priority: 1,
          serviceId: int.parse(_currentSelectedValue ?? "1"),
          timeStart: '$_dateStart $_timeStart',
          timeEnd: '',
          customerId: _bloc.customerInfor?.id ?? 0,
          staffId: _favouriteStaff?.id,
          machineSellerId: _currentSelectedValue == '4'
              ? (_isCustomerMachineSeller
                    ? _bloc.customerInfor?.id
                    : _machineSeller?.id)
              : null,
          video: '',
          productId: orderDetailId,
          address: addressSPRequestTxtController.text,
          images: _listPath,
          isLongDistance: _isLongDistance,
        ),
        false,
        createTaskEndpoint: _selectedOrderType == TaskOrderType.rent
            ? ApiEndpoints.rentTaskCreate
            : ApiEndpoints.taskCreate,
      ),
    );
    if (_bloc.listTaskModel.isEmpty) {
      return const Center(child: Text('no model'));
    }
    TaskModel orderModel = _bloc.listTaskModel[index];
    await service.showNotification(
      id: 0,
      title: "Bạn có đơn mới",
      body: "Mã đơn là:  ${orderModel.id}",
    );
  }

  void _onSearchCustomer() {
    if (customerController.text.isNotEmpty &&
        customerController.text.length == 10 &&
        customerController.text != _currentText &&
        isValidPhoneNumber(customerController.text)) {
      _currentText = customerController.text;
      _bloc.add(StaffServiceScreenCheckCustomerEvent(customerController.text));
    }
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
      for (var file in files) {
        img.Image? originalImage = img.decodeImage(await file.readAsBytes());
        img.Image filesImg = img.copyResize(originalImage!, width: 500);
        await File(file.path).writeAsBytes(img.encodePng(filesImg));
      }
      if (_listPath.length + files.length <= 4) {
        _bloc.add(StaffServiceScreenUploadImageEvent(files));
      } else {
        context.showSnackBar('Chỉ được chọn tối đa 4 ảnh!');
        return;
      }
    }
  }

  Future getImage(ImageSource imgSource) async {
    if (await Permission.camera.request().isGranted) {
      if (_listPath.length >= 4) {
        context.showSnackBar('Chỉ được chọn tối đa 4 ảnh!');
        return;
      } else {
        final picker = ImagePicker();
        File? galleryFile;
        final pickedFile = await picker.pickImage(
          source: imgSource,
          imageQuality: 30,
        );
        List<File>? files = [];
        if (pickedFile != null) {
          galleryFile = File(pickedFile.path);
          files.add(galleryFile);
          if (_listPath.length + files.length <= 4) {
            _bloc.add(StaffServiceScreenUploadImageEvent(files));
          } else {
            context.showSnackBar('Chỉ được chọn tối đa 4 ảnh!');
          }
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Nothing is selected')));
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

  void _onTapDateStart() => _selectDate();
  void _onTapTimeStart() => _selectTime();

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      locale: const Locale("vi", "VN"),
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2050),
    );
    if (picked != null && picked != selectedDate) {
      selectedDate = picked;
      setState(() {
        _dateStart = selectedDate!.toDateString(format: "dd/MM/yyyy");
      });
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null && picked != selectedTime) {
      selectedTime = picked;
      setState(() {
        final hour = picked.hour.toString().padLeft(2, "0");
        final minute = picked.minute.toString().padLeft(2, "0");
        _timeStart = "$hour:$minute";
      });
    }
  }

  // ─── dialog: thêm khách hàng mới ───────────────────────────────────────────

  Future<void> _addCustomer() async {
    return showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          scrollable: true,
          title: const Text('Thêm mới khách hàng', textAlign: TextAlign.center),
          content: Column(
            children: [
              _buildTextField(
                controller: _nameTextController,
                hintText: 'Họ và tên',
              ),
              _buildTextField(
                controller: _addressTextController,
                hintText: 'Địa chỉ',
              ),
              _buildTextField(
                controller: customerController,
                hintText: 'Số điện thoại',
                isPhoneNumber: true,
              ),
            ],
          ),
          actions: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildButtonDialog(
                  isPositive: false,
                  text: 'Hủy',
                  action: () => Navigator.pop(context),
                ),
                const SizedBox(width: 16),
                _buildButtonDialog(
                  isPositive: true,
                  text: 'Gửi',
                  action: () {
                    _bloc.add(
                      UserAddressScreenCreateUserAddressEvent(
                        UserAddressRequest(
                          name: _nameTextController.text.trim(),
                          address: _addressTextController.text.trim(),
                          phone: customerController.text.trim(),
                          pass: customerController.text.trim(),
                          cityCode: "AGG",
                          stateCode: "dt",
                        ),
                      ),
                    );
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildButtonDialog({isPositive, action, text}) {
    return Expanded(child: _button(isPositive, action, text));
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    bool isPhoneNumber = false,
  }) {
    return GestureDetector(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: TextFieldDefault(
          enabled: !isPhoneNumber,
          controller: controller,
          onChanged: (String text) => setState(() {}),
          keyboardType: isPhoneNumber
              ? TextInputType.phone
              : TextInputType.text,
          maxLength: isPhoneNumber ? 10 : null,
          hintText: hintText,
          label: Text(hintText),
        ),
      ),
    );
  }

  StatelessWidget _button(isPositive, action, text) {
    return ButtonWidget(
      color: isPositive ? ColorUtil.bangladeshGreen : Colors.grey,
      borderRadius: BorderRadius.circular(30),
      padding: const EdgeInsets.symmetric(vertical: 10),
      onTap: () {
        if (action == null) {
          Navigator.pop(context);
        } else {
          action();
        }
      },
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, color: Colors.white),
      ),
    );
  }

  void _onChooseFavouriteStaff() {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (context) => TechniqueScreen(
              initialTabIndex: 1,
              favoriteStaff: _favouriteStaff,
            ),
          ),
        )
        .then((value) {
          Map<String, dynamic>? result = {};
          result = value as Map<String, dynamic>?;
          if (result != null) {
            setState(() {
              _favouriteStaff = result!['favouriteStaff'];
            });
          }
        });
  }

  bool isValidPhoneNumber(String string) {
    if (string.isEmpty) return false;
    const pattern = r'^[+]*[(]{0,1}[0-9]{1,4}[)]{0,1}[-\s\./0-9]*$';
    final regExp = RegExp(pattern);
    if (!regExp.hasMatch(string)) return false;
    return true;
  }

  void listenToNotification() {
    service.onNotificationClick.stream.listen(onNotificationListener);
  }

  void onNotificationListener(String? payload) {
    if (payload != null && payload.isNotEmpty) {
      print('payload $payload');
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const MyTaskTab()),
      );
    }
  }
}
