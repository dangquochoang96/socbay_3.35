import 'package:socbay/data/model/product_model.dart';
import 'package:socbay/data/model/user_model.dart';
import 'package:socbay/utils/logger_util.dart';
import 'package:socbay/utils/parse_util.dart';

class TaskModel {
  final int? id;
  final String? type;
  final String? isLongDistance;
  final String? name;
  final String? createdAt;
  final String? updatedAt;
  final String? status;
  final String? des;
  final String? noti;
  final String? priority;
  final String? timeStart;
  final String? timeEnd;
  final String? machineSellerId;
  final String? userId;
  final String? saleId;
  final String? userCreate;
  final String? userCustomer;
  final String? origin;
  final String? productId;
  final String? orderId;
  final ProductModel? productInfo;
  final UserModel? staff;
  final UserModel? customer;
  final UserModel? sale;
  final List<String>? images;
  final String? currentAddress;
  final String? taskType;
  final String? taskTypeText;
  final bool? isRent;
  final TaskKtvCollections? ktvCollections;

  TaskModel({
    this.id,
    this.type,
    this.isLongDistance,
    this.name,
    this.createdAt,
    this.updatedAt,
    this.status,
    this.des,
    this.noti,
    this.priority,
    this.timeStart,
    this.timeEnd,
    this.machineSellerId,
    this.userId,
    this.saleId,
    this.userCreate,
    this.userCustomer,
    this.origin,
    this.productId,
    this.orderId,
    this.productInfo,
    this.staff,
    this.customer,
    this.sale,
    this.images,
    this.currentAddress,
    this.taskType,
    this.taskTypeText,
    this.isRent,
    this.ktvCollections,
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) => TaskModel(
    id: Parse.toIntValue(json["id"]),
    type: json["type"]?.toString(),
    isLongDistance: json["is_long_distance"]?.toString(),
    name: json["name"]?.toString(),
    createdAt: json["created_at"]?.toString(),
    updatedAt: json["updated_at"]?.toString(),
    status: json["status"]?.toString(),
    des: json["des"]?.toString(),
    noti: json["noti"]?.toString(),
    priority: json["priority"]?.toString(),
    timeStart: json["time_start"]?.toString(),
    timeEnd: json["time_end"]?.toString(),
    machineSellerId: json["machine_seller_id"]?.toString(),
    saleId: json["sale_id"]?.toString(),
    userId: json["user_id"]?.toString(),
    userCreate: json["user_create"]?.toString(),
    userCustomer: json["user_customer"]?.toString(),
    origin: json["origin"]?.toString(),
    productId: json["product_id"]?.toString(),
    orderId: json["order_id"]?.toString(),
    currentAddress: json["current_address"]?.toString(),
    taskType: json["task_type"]?.toString(),
    taskTypeText: json["task_type_text"]?.toString(),
    isRent:
        json["is_rent"] == true ||
        json["is_rent"] == 1 ||
        json["is_rent"] == '1' ||
        json["is_rent"] == 'true',
    ktvCollections: json["ktv_collections"] is Map
        ? TaskKtvCollections.fromJson(
            Map<String, dynamic>.from(json["ktv_collections"] as Map),
          )
        : null,
    productInfo: json["product_info"] != null
        ? ProductModel.fromJson(json["product_info"])
        : null,
    staff: json["staff"] != null
        ? UserModel.fromJson(json["staff"] as Map<String, dynamic>)
        : null,
    customer: json["customer"] != null
        ? UserModel.fromJson(json["customer"] as Map<String, dynamic>)
        : null,
    sale: json["sale"] != null
        ? UserModel.fromJson(json["sale"] as Map<String, dynamic>)
        : null,
    images: getImages(json["images"] as List<dynamic>?),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "type": type,
    "is_long_distance": isLongDistance,
    "name": name,
    "status": status,
    "des": des,
    "noti": noti,
    "time_start": timeStart,
    "time_end": timeEnd,
    "machine_seller_id": machineSellerId,
    "staff": staff,
    "sale_id": saleId,
    "user_create": userCreate,
    "user_customer": userCustomer,
    "origin": origin,
    "order_id": orderId,
    "current_address": currentAddress,
    "created_at": createdAt,
    "task_type": taskType,
    "task_type_text": taskTypeText,
    "is_rent": isRent,
  };

  String getStatus() {
    switch (status) {
      case "1":
        return "Chưa giao cho ai";
      case "2":
        return "Đã liên hệ";
      case "3":
        return "Hoàn thành";
      case "4":
        return "Hủy";
      case "5":
        return "Đã giao";
    }
    return "";
  }

  bool get isLongDistanceTask =>
      isLongDistance == '1' || isLongDistance?.toLowerCase() == 'true';

  static List<String> getImages(List<dynamic>? images) {
    List<String> imgs = [];
    if (images == null) {
      return imgs;
    }
    try {
      for (var e in images) {
        if (e is String) {
          imgs.add(e);
        } else if (e is Map) {
          if (e["image_link"] != null) {
            imgs.add(e["image_link"].toString());
          } else if (e["image"] != null) {
            imgs.add(e["image"].toString());
          }
        }
      }
    } catch (exception) {
      LoggerUtil.log(exception.toString());
    }
    return imgs;
  }

  TaskModel? firstWhere(
    bool Function(dynamic task) param0, {
    required Null Function() orElse,
  }) {
    return null;
  }
}

double _parseTaskDouble(dynamic value, {double fallback = 0.0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim()) ?? fallback;
}

int _parseTaskInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim()) ?? fallback;
}

int? _parseTaskNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

bool _parseTaskBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  final s = value?.toString().trim().toLowerCase();
  return s == 'true' || s == '1';
}

class TaskKtvCollections {
  final int pendingCount;
  final double pendingAmount;
  final int waitingApproveCount;
  final List<TaskKtvCollectionItem> items;

  const TaskKtvCollections({
    this.pendingCount = 0,
    this.pendingAmount = 0,
    this.waitingApproveCount = 0,
    this.items = const [],
  });

  bool get hasPending => pendingCount > 0;
  bool get hasWaitingApprove => waitingApproveCount > 0;
  bool get hasAny => hasPending || hasWaitingApprove || items.isNotEmpty;

  List<TaskKtvCollectionItem> get pendingItems =>
      items.where((e) => e.appStatus == 'pending_collect').toList();

  factory TaskKtvCollections.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final parsedItems = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map(
              (e) => TaskKtvCollectionItem.fromJson(
                Map<String, dynamic>.from(e),
              ),
            )
            .toList()
        : <TaskKtvCollectionItem>[];

    return TaskKtvCollections(
      pendingCount: _parseTaskInt(json['pending_count']),
      pendingAmount: _parseTaskDouble(json['pending_amount']),
      waitingApproveCount: _parseTaskInt(json['waiting_approve_count']),
      items: parsedItems,
    );
  }
}

class TaskKtvCollectionItem {
  final String billType;
  final int id;
  final String code;
  final String? title;
  final int? orderId;
  final bool isSameOrder;
  final double amount;
  final double paidAmount;
  final double remainingAmount;
  final int paymentCount;
  final String appStatus;
  final String statusLabel;
  final int? billingCycle;
  final String? periodStart;
  final String? periodEnd;

  const TaskKtvCollectionItem({
    required this.billType,
    required this.id,
    required this.code,
    this.title,
    this.orderId,
    this.isSameOrder = false,
    this.amount = 0,
    this.paidAmount = 0,
    this.remainingAmount = 0,
    this.paymentCount = 1,
    this.appStatus = 'pending_collect',
    this.statusLabel = '',
    this.billingCycle,
    this.periodStart,
    this.periodEnd,
  });

  bool get isBatch => billType == 'batch';
  bool get isPending => appStatus == 'pending_collect';
  double get displayAmount => remainingAmount > 0 ? remainingAmount : amount;

  factory TaskKtvCollectionItem.fromJson(Map<String, dynamic> json) {
    return TaskKtvCollectionItem(
      billType: json['bill_type']?.toString().trim().isNotEmpty == true
          ? json['bill_type'].toString().trim()
          : 'payment',
      id: _parseTaskInt(json['id']),
      code: json['code']?.toString().trim().isNotEmpty == true
          ? json['code'].toString().trim()
          : '#${_parseTaskInt(json['id'])}',
      title: json['title']?.toString().trim(),
      orderId: _parseTaskNullableInt(json['order_id']),
      isSameOrder: _parseTaskBool(json['is_same_order']),
      amount: _parseTaskDouble(json['amount']),
      paidAmount: _parseTaskDouble(json['paid_amount']),
      remainingAmount: _parseTaskDouble(json['remaining_amount']),
      paymentCount: _parseTaskInt(json['payment_count'], fallback: 1),
      appStatus: json['app_status']?.toString().trim().isNotEmpty == true
          ? json['app_status'].toString().trim()
          : 'pending_collect',
      statusLabel: json['status_label']?.toString().trim() ?? '',
      billingCycle: _parseTaskNullableInt(json['billing_cycle']),
      periodStart: json['period_start']?.toString().trim(),
      periodEnd: json['period_end']?.toString().trim(),
    );
  }
}
