import 'dart:convert';

OrderRent orderRentFromJson(String str) => OrderRent.fromJson(json.decode(str));

String orderRentToJson(OrderRent data) => json.encode(data.toJson());

class OrderRent {
  int? id;
  String? orderId;
  String? orderDetailId;
  String? isAgentOrder;
  String? monthlyRent;
  String? rentalPeriod;
  String? deposits;
  String? amountPaid;
  String? dept;
  String? rentStatus;
  String? hasVat;
  String? vat;
  String? maintenanceCycleMonths;
  String? billingCycleMonths;
  String? nextBillingDate;
  String? paymentDate;
  String? autoGeneratePayment;
  String? rentalDate;
  String? rentalEndDate;

  OrderRent({
    this.id,
    this.orderId,
    this.orderDetailId,
    this.isAgentOrder,
    this.monthlyRent,
    this.rentalPeriod,
    this.deposits,
    this.amountPaid,
    this.dept,
    this.rentStatus,
    this.hasVat,
    this.vat,
    this.maintenanceCycleMonths,
    this.billingCycleMonths,
    this.nextBillingDate,
    this.paymentDate,
    this.autoGeneratePayment,
    this.rentalDate,
    this.rentalEndDate,
  });

  factory OrderRent.fromJson(Map<String, dynamic> json) => OrderRent(
    id: json["id"] is int
        ? json["id"] as int
        : int.tryParse(json["id"]?.toString() ?? ''),
    orderId: json["order_id"]?.toString(),
    orderDetailId: json["order_detail_id"]?.toString(),
    isAgentOrder: json["is_agent_order"]?.toString(),
    monthlyRent: json["monthly_rent"]?.toString(),
    rentalPeriod: json["rental_period"]?.toString(),
    deposits: json["deposits"]?.toString(),
    amountPaid: json["amount_paid"]?.toString(),
    dept: json["dept"]?.toString(),
    rentStatus: json["rent_status"]?.toString(),
    hasVat: json["hasVAT"]?.toString(),
    vat: json["vat"]?.toString(),
    maintenanceCycleMonths: json["maintenance_cycle_months"]?.toString(),
    billingCycleMonths: json["billing_cycle_months"]?.toString(),
    nextBillingDate: json["next_billing_date"]?.toString(),
    paymentDate: json["payment_date"]?.toString(),
    autoGeneratePayment: json["auto_generate_payment"]?.toString(),
    rentalDate: json["rental_date"]?.toString(),
    rentalEndDate: json["rental_end_date"]?.toString(),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "order_id": orderId,
    "order_detail_id": orderDetailId,
    "is_agent_order": isAgentOrder,
    "monthly_rent": monthlyRent,
    "rental_period": rentalPeriod,
    "deposits": deposits,
    "amount_paid": amountPaid,
    "dept": dept,
    "rent_status": rentStatus,
    "hasVAT": hasVat,
    "vat": vat,
    "maintenance_cycle_months": maintenanceCycleMonths,
    "billing_cycle_months": billingCycleMonths,
    "next_billing_date": nextBillingDate,
    "payment_date": paymentDate,
    "auto_generate_payment": autoGeneratePayment,
    "rental_date": rentalDate,
    "rental_end_date": rentalEndDate,
  };
}
