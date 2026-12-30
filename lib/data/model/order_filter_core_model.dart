import 'package:intl/intl.dart';

class OrderFilterCoreModel {
  final int? id;
  final String? orderDetailId;
  final String? orderId;
  String? name;
  final String? price;
  final String? firstId;
  final String? replaceDate;
  late String? replaceDatePromise;
  final String? createdAt;
  final String? updatedAt;
  final String? product;
  final int? quantity;
  final String? coreNumber;
  final String? replacementTime;
  final int? coreProductId;

  String createdDateConvert() {
    if (createdAt == null) {
      return "";
    }
    DateTime date = DateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z").parse(createdAt!);
    return DateFormat("dd/MM/yyyy").format(date);
  }

  OrderFilterCoreModel({
    this.id,
    this.orderDetailId,
    this.orderId,
    this.name,
    this.price,
    this.firstId,
    this.replaceDate,
    this.createdAt,
    this.updatedAt,
    this.replaceDatePromise,
    this.product,
    this.quantity,
    this.coreNumber,
    this.replacementTime,
    this.coreProductId,
  });

  factory OrderFilterCoreModel.fromJson(Map<String, dynamic> json) =>
      OrderFilterCoreModel(
        id: json['id'] is int
            ? json['id'] as int
            : int.tryParse(json['id']?.toString() ?? ''),
        orderDetailId: json['order_detail_id']?.toString(),
        orderId: json['order_id']?.toString(),
        name: json['name']?.toString(),
        price: json['price']?.toString(),
        firstId: json['first_id']?.toString(),
        replaceDate:
            json['replace_date'] == null ||
                json['replace_date'].toString().contains("-0001") ||
                json['replace_date'].toString().trim().isEmpty
            ? ""
            : DateFormat("dd/MM/yyyy")
                  .format(DateTime.parse(json['replace_date'].toString()))
                  .toString(),
        createdAt: json['created_at']?.toString(),
        updatedAt: json['updated_at']?.toString(),
        replaceDatePromise:
            json['replace_date_promise'] == null ||
                json['replace_date_promise'].toString().contains("-0001") ||
                json['replace_date_promise'].toString().trim().isEmpty
            ? ""
            : DateFormat("dd/MM/yyyy")
                  .format(
                    DateTime.parse(json['replace_date_promise'].toString()),
                  )
                  .toString(),
        product: json['product']?.toString(),
        quantity: json['quantity'] != null
            ? int.tryParse(json['quantity'].toString())
            : (json['quantities'] != null
                  ? int.tryParse(json['quantities'].toString())
                  : null),
        coreNumber:
            json['core_number']?.toString() ?? json['coreNumbers']?.toString(),
        replacementTime: json['replacement_time']?.toString(),
        coreProductId: json['core_product_id'] is int
            ? json['core_product_id'] as int
            : int.tryParse(json['core_product_id']?.toString() ?? ''),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'order_detail_id': orderDetailId,
    'order_id': orderId,
    'name': name,
    'price': price,
    'first_id': firstId,
    'replace_date': replaceDate,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'replace_date_promise': replaceDatePromise,
    'product': product,
    'quantity': quantity,
    'core_number': coreNumber,
    'replacement_time': replacementTime,
    'core_product_id': coreProductId,
  };
}
