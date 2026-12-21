import 'dart:convert';

OrderRent orderRentFromJson(String str) => OrderRent.fromJson(json.decode(str));

String orderRentToJson(OrderRent data) => json.encode(data.toJson());

class OrderRent {
  int? id;
  String? orderId;
  String? orderDetailId;
  String? monthlyRent;
  String? rentalPeriod;
  String? deposits;
  String? amountPaid;
  String? dept;
  String? rentStatus;
  String? rentalDate;
  String? rentalEndDate;

  OrderRent({
    this.id,
    this.orderId,
    this.orderDetailId,
    this.monthlyRent,
    this.rentalPeriod,
    this.deposits,
    this.amountPaid,
    this.dept,
    this.rentStatus,
    this.rentalDate,
    this.rentalEndDate,
  });

  factory OrderRent.fromJson(Map<String, dynamic> json) => OrderRent(
    id: json["id"] is int
        ? json["id"] as int
        : int.tryParse(json["id"]?.toString() ?? ''),
    orderId: json["order_id"]?.toString(),
    orderDetailId: json["order_detail_id"]?.toString(),
    monthlyRent: json["monthly_rent"]?.toString(),
    rentalPeriod: json["rental_period"]?.toString(),
    deposits: json["deposits"]?.toString(),
    amountPaid: json["amount_paid"]?.toString(),
    dept: json["dept"]?.toString(),
    rentStatus: json["rent_status"]?.toString(),
    rentalDate: json["rental_date"]?.toString(),
    rentalEndDate: json["rental_end_date"]?.toString(),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "order_id": orderId,
    "order_detail_id": orderDetailId,
    "monthly_rent": monthlyRent,
    "rental_period": rentalPeriod,
    "deposits": deposits,
    "amount_paid": amountPaid,
    "dept": dept,
    "rent_status": rentStatus,
    "rental_date": rentalDate,
    "rental_end_date": rentalEndDate,
  };
}
