import 'package:socbay/data/model/machine_model.dart';
import 'package:socbay/data/model/order_filter_core_model.dart';
import 'package:socbay/data/model/product_model.dart';
import 'package:socbay/data/model/order_rent_model.dart';

int? _asInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '');
}

Map<String, dynamic>? _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

List<dynamic>? _asList(dynamic value) {
  if (value is List<dynamic>) return value;
  if (value is List) return List<dynamic>.from(value);
  return null;
}

class OrderModel {
  final int? id;
  final String? orderId;
  final String? createdAt;
  final String? ngaymua;
  final String? updatedAt;
  final String? productId;
  final String? price;
  final String? count;
  final String? filterCoreLevel;
  final String? address;
  final String? productDetailCode;
  final String? orderTypeLabel;
  final String? nextReplaceDate;
  final MachineModel? product;
  final List<OrderFilterCoreModel>? orderFilterCoresModel;
  final OrderRent? orderRent;
  final ProductModel? proad;
  final List<ProductFilterCoresModel>? productFilterCoresModel;

  OrderModel({
    this.id,
    this.orderId,
    this.createdAt,
    this.ngaymua,
    this.updatedAt,
    this.productId,
    this.price,
    this.count,
    this.filterCoreLevel,
    this.product,
    this.orderRent,
    this.proad,
    this.address,
    this.productDetailCode,
    this.orderTypeLabel,
    this.nextReplaceDate,
    this.orderFilterCoresModel,
    this.productFilterCoresModel,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final productJson = _asMap(json['product']);
    final orderFilterCoresJson = _asList(json['order_filter_cores']);
    final productFilterCoresJson = _asList(json['product_filter_cores']);
    final proadJson = _asMap(json['proad']);

    OrderRent? parsedOrderRent;
    final dynamic rawOrderRent = json['orderRent'] ?? json['order_rent'];
    if (rawOrderRent is Map) {
      parsedOrderRent = OrderRent.fromJson(
        Map<String, dynamic>.from(rawOrderRent),
      );
    } else if (rawOrderRent is List) {
      final rents = rawOrderRent
          .map(_asMap)
          .whereType<Map<String, dynamic>>()
          .map(OrderRent.fromJson)
          .toList();
      if (rents.isNotEmpty) {
        parsedOrderRent = rents.firstWhere(
          (r) => r.rentStatus?.trim() == '1',
          orElse: () => rents.last,
        );
      }
    }

    final rawNextReplaceDate =
        (json['next_replace_date'] ??
                json['replace_date_promise'] ??
                json['last_replace_date'])
            ?.toString()
            .trim();
    final String? parsedNextReplaceDate =
        (rawNextReplaceDate == null ||
            rawNextReplaceDate.isEmpty ||
            rawNextReplaceDate.contains('-0001'))
        ? null
        : rawNextReplaceDate;

    return OrderModel(
      id: _asInt(json['id']),
      orderId: json['order_id']?.toString(),
      createdAt: json['created_at']?.toString(),
      ngaymua: json['ngaymua']?.toString(),
      updatedAt: json['updated_at']?.toString(),
      productId: json['product_id']?.toString(),
      price: json['price']?.toString(),
      count: json['count']?.toString(),
      filterCoreLevel: json['filter_core_level']?.toString(),
      address: json['address']?.toString(),
      productDetailCode: json['product_detail_code']?.toString(),
      orderTypeLabel: json['order_type_label']?.toString(),
      nextReplaceDate: parsedNextReplaceDate,
      product: productJson != null ? MachineModel.fromJson(productJson) : null,
      orderFilterCoresModel: orderFilterCoresJson
          ?.map(_asMap)
          .whereType<Map<String, dynamic>>()
          .map((e) => OrderFilterCoreModel.fromJson(e))
          .toList(),
      orderRent: parsedOrderRent,
      proad: proadJson != null ? ProductModel.fromJson(proadJson) : null,
      productFilterCoresModel: productFilterCoresJson
          ?.map(_asMap)
          .whereType<Map<String, dynamic>>()
          .map((e) => ProductFilterCoresModel.fromJson(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'order_id': orderId,
    'created_at': createdAt,
    'ngaymua': ngaymua,
    'updated_at': updatedAt,
    'product_id': productId,
    'price': price,
    'count': count,
    'filter_core_level': filterCoreLevel,
    'product': product,
    'proad': proad,
    'address': address,
    'product_detail_code': productDetailCode,
    'order_type_label': orderTypeLabel,
    'next_replace_date': nextReplaceDate,
    'order_filter_core': orderFilterCoresModel,
    'order_rent': orderRent,
    'product_filter_cores': productFilterCoresModel,
  };
}

class ProductFilterCoresModel {
  final int? id;
  final String? filterProductId;
  final String? name;
  final String? image;
  final String? startTime;
  final String? endTime;
  final String? replacementTime;

  ProductFilterCoresModel({
    this.id,
    this.filterProductId,
    this.name,
    this.image,
    this.startTime,
    this.endTime,
    this.replacementTime,
  });

  factory ProductFilterCoresModel.fromJson(Map<String, dynamic> json) {
    return ProductFilterCoresModel(
      id: _asInt(json['id']),
      filterProductId: json['filter_product_id'] as String?,
      name: json['name'] as String?,
      image: json['image'] as String?,
      startTime: json['start_time'] as String?,
      endTime: json['end_time'] as String?,
      replacementTime: json['replacement_time'] as String?,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'filter_product_id': filterProductId,
    'name': name,
    'image': image,
    'start_time': startTime,
    'end_time': endTime,
    'replacement_time': replacementTime,
  };
}
