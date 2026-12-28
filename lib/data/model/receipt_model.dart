double _parseDouble(dynamic value, {double fallback = 0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim()) ?? fallback;
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim()) ?? fallback;
}

int? _parseNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

bool _parseBool(dynamic value, {bool fallback = false}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is num) return value != 0;
  final s = value.toString().trim().toLowerCase();
  if (s == 'true' || s == '1') return true;
  if (s == 'false' || s == '0') return false;
  return fallback;
}

String? _parseNullableString(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}

List<String> _parseStringList(dynamic value) {
  if (value is! List) return const [];
  final result = <String>[];
  for (final item in value) {
    if (item == null) continue;
    if (item is String && item.trim().isNotEmpty) {
      result.add(item.trim());
    } else if (item is Map) {
      final url = item['url'] ?? item['image_link'] ?? item['path'];
      if (url != null && url.toString().trim().isNotEmpty) {
        result.add(url.toString().trim());
      }
    } else {
      final s = item.toString().trim();
      if (s.isNotEmpty) result.add(s);
    }
  }
  return result;
}

class ReceiptSummary {
  final int totalReceipts;
  final double totalAmount;
  final double totalPaidAmount;
  final double receiptPaidAmount;
  final double legacyCompletedPaidAmount;
  final int legacyCompletedOrdersCount;
  final double totalPendingAmount;
  final double totalUnpaidAmount;
  final int paidCount;
  final int pendingCount;
  final int unpaidCount;
  final int partialCount;
  final int totalReplacementMaintenanceCount;

  const ReceiptSummary({
    this.totalReceipts = 0,
    this.totalAmount = 0,
    this.totalPaidAmount = 0,
    this.receiptPaidAmount = 0,
    this.legacyCompletedPaidAmount = 0,
    this.legacyCompletedOrdersCount = 0,
    this.totalPendingAmount = 0,
    this.totalUnpaidAmount = 0,
    this.paidCount = 0,
    this.pendingCount = 0,
    this.unpaidCount = 0,
    this.partialCount = 0,
    this.totalReplacementMaintenanceCount = 0,
  });

  factory ReceiptSummary.fromJson(Map<String, dynamic> json) {
    return ReceiptSummary(
      totalReceipts: _parseInt(json['total_receipts']),
      totalAmount: _parseDouble(json['total_amount']),
      totalPaidAmount: _parseDouble(json['total_paid_amount']),
      receiptPaidAmount: _parseDouble(json['receipt_paid_amount']),
      legacyCompletedPaidAmount: _parseDouble(
        json['legacy_completed_paid_amount'],
      ),
      legacyCompletedOrdersCount: _parseInt(
        json['legacy_completed_orders_count'],
      ),
      totalPendingAmount: _parseDouble(json['total_pending_amount']),
      totalUnpaidAmount: _parseDouble(json['total_unpaid_amount']),
      paidCount: _parseInt(json['paid_count']),
      pendingCount: _parseInt(json['pending_count']),
      unpaidCount: _parseInt(json['unpaid_count']),
      partialCount: _parseInt(json['partial_count']),
      totalReplacementMaintenanceCount: _parseInt(
        json['total_replacement_maintenance_count'],
      ),
    );
  }
}

class ReceiptPaginationMeta {
  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  const ReceiptPaginationMeta({
    this.currentPage = 1,
    this.perPage = 20,
    this.total = 0,
    this.lastPage = 1,
  });

  bool get hasMore => currentPage < lastPage;

  factory ReceiptPaginationMeta.fromJson(Map<String, dynamic> json) {
    return ReceiptPaginationMeta(
      currentPage: _parseInt(json['current_page'], fallback: 1),
      perPage: _parseInt(json['per_page'], fallback: 20),
      total: _parseInt(json['total']),
      lastPage: _parseInt(json['last_page'], fallback: 1),
    );
  }
}

class ReceiptItem {
  final String billType;
  final int id;
  final String code;
  final String title;
  final String? scope;
  final int? orderId;
  final bool isRentPayment;
  final bool isDeposit;
  final int? method;
  final String? methodLabel;
  final double amount;
  final double paidAmount;
  final double remainingAmount;
  final int paymentCount;
  final int? status;
  final String statusKey;
  final String statusLabel;
  final int? billingCycle;
  final String? periodStart;
  final String? periodEnd;
  final String? transferContent;
  final String? qrUrl;
  final String? notes;
  final List<String> proofImages;
  final String? verifiedAt;
  final String? createdAt;

  const ReceiptItem({
    required this.billType,
    required this.id,
    required this.code,
    required this.title,
    this.scope,
    this.orderId,
    this.isRentPayment = false,
    this.isDeposit = false,
    this.method,
    this.methodLabel,
    this.amount = 0,
    this.paidAmount = 0,
    this.remainingAmount = 0,
    this.paymentCount = 1,
    this.status,
    this.statusKey = 'unpaid',
    this.statusLabel = '',
    this.billingCycle,
    this.periodStart,
    this.periodEnd,
    this.transferContent,
    this.qrUrl,
    this.notes,
    this.proofImages = const [],
    this.verifiedAt,
    this.createdAt,
  });

  bool get isBatch => billType == 'batch';
  bool get isPayment => billType == 'payment';

  factory ReceiptItem.fromJson(Map<String, dynamic> json) {
    return ReceiptItem(
      billType: _parseNullableString(json['bill_type']) ?? 'payment',
      id: _parseInt(json['id']),
      code: _parseNullableString(json['code']) ?? '#${_parseInt(json['id'])}',
      title: _parseNullableString(json['title']) ?? 'Phiếu thu',
      scope: _parseNullableString(json['scope']),
      orderId: _parseNullableInt(json['order_id']),
      isRentPayment: _parseBool(json['is_rent_payment']),
      isDeposit: _parseBool(json['is_deposit']),
      method: _parseNullableInt(json['method']),
      methodLabel: _parseNullableString(json['method_label']),
      amount: _parseDouble(json['amount']),
      paidAmount: _parseDouble(json['paid_amount']),
      remainingAmount: _parseDouble(json['remaining_amount']),
      paymentCount: _parseInt(json['payment_count'], fallback: 1),
      status: _parseNullableInt(json['status']),
      statusKey: _parseNullableString(json['status_key']) ?? 'unpaid',
      statusLabel: _parseNullableString(json['status_label']) ?? '',
      billingCycle: _parseNullableInt(json['billing_cycle']),
      periodStart: _parseNullableString(json['period_start']),
      periodEnd: _parseNullableString(json['period_end']),
      transferContent: _parseNullableString(json['transfer_content']),
      qrUrl: _parseNullableString(json['qr_url']),
      notes: _parseNullableString(json['notes']),
      proofImages: _parseStringList(json['proof_images']),
      verifiedAt: _parseNullableString(json['verified_at']),
      createdAt: _parseNullableString(json['created_at']),
    );
  }
}

class ReceiptListResponse {
  final ReceiptSummary summary;
  final List<ReceiptItem> items;
  final ReceiptPaginationMeta meta;

  const ReceiptListResponse({
    required this.summary,
    required this.items,
    required this.meta,
  });

  factory ReceiptListResponse.fromJson(Map<String, dynamic> data) {
    final summaryRaw = data['summary'];
    final itemsRaw = data['items'];
    final metaRaw = data['meta'];

    final summary = summaryRaw is Map
        ? ReceiptSummary.fromJson(Map<String, dynamic>.from(summaryRaw))
        : const ReceiptSummary();

    final items = itemsRaw is List
        ? itemsRaw
            .whereType<Map>()
            .map((e) => ReceiptItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <ReceiptItem>[];

    final meta = metaRaw is Map
        ? ReceiptPaginationMeta.fromJson(Map<String, dynamic>.from(metaRaw))
        : const ReceiptPaginationMeta();

    return ReceiptListResponse(summary: summary, items: items, meta: meta);
  }
}

class ReceiptSubItem {
  final int? orderPaymentId;
  final int? orderId;
  final String? invoiceCode;
  final bool isRentPayment;
  final bool isDeposit;
  final int? billingCycle;
  final String? periodStart;
  final String? periodEnd;
  final double amount;
  final double allocatedAmount;
  final double paidAmount;
  final int? paymentStatus;
  final String statusKey;
  final String statusLabel;

  const ReceiptSubItem({
    this.orderPaymentId,
    this.orderId,
    this.invoiceCode,
    this.isRentPayment = false,
    this.isDeposit = false,
    this.billingCycle,
    this.periodStart,
    this.periodEnd,
    this.amount = 0,
    this.allocatedAmount = 0,
    this.paidAmount = 0,
    this.paymentStatus,
    this.statusKey = 'unpaid',
    this.statusLabel = '',
  });

  factory ReceiptSubItem.fromJson(Map<String, dynamic> json) {
    return ReceiptSubItem(
      orderPaymentId: _parseNullableInt(json['order_payment_id']),
      orderId: _parseNullableInt(json['order_id']),
      invoiceCode: _parseNullableString(json['invoice_code']),
      isRentPayment: _parseBool(json['is_rent_payment']),
      isDeposit: _parseBool(json['is_deposit']),
      billingCycle: _parseNullableInt(json['billing_cycle']),
      periodStart: _parseNullableString(json['period_start']),
      periodEnd: _parseNullableString(json['period_end']),
      amount: _parseDouble(json['amount']),
      allocatedAmount: _parseDouble(json['allocated_amount']),
      paidAmount: _parseDouble(json['paid_amount']),
      paymentStatus: _parseNullableInt(json['payment_status']),
      statusKey: _parseNullableString(json['status_key']) ?? 'unpaid',
      statusLabel: _parseNullableString(json['status_label']) ?? '',
    );
  }
}

class ReceiptCustomer {
  final int? id;
  final String? name;
  final String? phone;
  final String? address;

  const ReceiptCustomer({this.id, this.name, this.phone, this.address});

  factory ReceiptCustomer.fromJson(Map<String, dynamic> json) {
    return ReceiptCustomer(
      id: _parseNullableInt(json['id']),
      name: _parseNullableString(json['name']),
      phone: _parseNullableString(json['phone']),
      address: _parseNullableString(json['address']),
    );
  }
}

class ReceiptCollectorKtv {
  final int? id;
  final String? name;
  final String? phone;

  const ReceiptCollectorKtv({this.id, this.name, this.phone});

  factory ReceiptCollectorKtv.fromJson(Map<String, dynamic> json) {
    return ReceiptCollectorKtv(
      id: _parseNullableInt(json['id']),
      name: _parseNullableString(json['name']),
      phone: _parseNullableString(json['phone']),
    );
  }
}

class ReceiptVerifier {
  final int? id;
  final String? name;

  const ReceiptVerifier({this.id, this.name});

  factory ReceiptVerifier.fromJson(Map<String, dynamic> json) {
    return ReceiptVerifier(
      id: _parseNullableInt(json['id']),
      name: _parseNullableString(json['name']),
    );
  }
}

class ReceiptBatchInfo {
  final int? id;
  final String? batchCode;
  final dynamic status;
  final double totalAmount;

  const ReceiptBatchInfo({
    this.id,
    this.batchCode,
    this.status,
    this.totalAmount = 0,
  });

  factory ReceiptBatchInfo.fromJson(Map<String, dynamic> json) {
    return ReceiptBatchInfo(
      id: _parseNullableInt(json['id']),
      batchCode: _parseNullableString(json['batch_code']),
      status: json['status'],
      totalAmount: _parseDouble(json['total_amount']),
    );
  }
}

class ReceiptOrderProduct {
  final int? orderDetailId;
  final int? productId;
  final String productName;
  final int quantity;
  final double price;

  const ReceiptOrderProduct({
    this.orderDetailId,
    this.productId,
    required this.productName,
    this.quantity = 1,
    this.price = 0,
  });

  factory ReceiptOrderProduct.fromJson(Map<String, dynamic> json) {
    return ReceiptOrderProduct(
      orderDetailId: _parseNullableInt(json['order_detail_id']),
      productId: _parseNullableInt(json['product_id']),
      productName: _parseNullableString(json['product_name']) ?? 'Sản phẩm',
      quantity: _parseInt(json['quantity'], fallback: 1),
      price: _parseDouble(json['price']),
    );
  }
}

class ReceiptOrderInfo {
  final int? id;
  final String? type;
  final String? status;
  final double price;
  final String? createdAt;
  final List<ReceiptOrderProduct> products;

  const ReceiptOrderInfo({
    this.id,
    this.type,
    this.status,
    this.price = 0,
    this.createdAt,
    this.products = const [],
  });

  factory ReceiptOrderInfo.fromJson(Map<String, dynamic> json) {
    final productsRaw = json['products'];
    final products = productsRaw is List
        ? productsRaw
            .whereType<Map>()
            .map(
              (e) => ReceiptOrderProduct.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList()
        : <ReceiptOrderProduct>[];

    return ReceiptOrderInfo(
      id: _parseNullableInt(json['id']),
      type: _parseNullableString(json['type']),
      status: _parseNullableString(json['status']),
      price: _parseDouble(json['price']),
      createdAt: _parseNullableString(json['created_at']),
      products: products,
    );
  }
}

class ReceiptBankAccount {
  final String? bankName;
  final String? bankCode;
  final String? accountNumber;
  final String? accountName;
  final String? branch;
  final String? rawText;

  const ReceiptBankAccount({
    this.bankName,
    this.bankCode,
    this.accountNumber,
    this.accountName,
    this.branch,
    this.rawText,
  });

  bool get hasAnyInfo =>
      (bankName ?? '').isNotEmpty ||
      (bankCode ?? '').isNotEmpty ||
      (accountNumber ?? '').isNotEmpty ||
      (accountName ?? '').isNotEmpty ||
      (rawText ?? '').isNotEmpty;

  static ReceiptBankAccount? tryParse(dynamic raw) {
    if (raw == null) return null;
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return null;
      return ReceiptBankAccount(rawText: trimmed);
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final parsed = ReceiptBankAccount(
        bankName: _parseNullableString(
          map['bank_name'] ?? map['bank'] ?? map['name'],
        ),
        bankCode: _parseNullableString(map['bank_code'] ?? map['code']),
        accountNumber: _parseNullableString(
          map['account_number'] ?? map['account_no'] ?? map['number'],
        ),
        accountName: _parseNullableString(
          map['account_name'] ?? map['account_holder'] ?? map['owner'],
        ),
        branch: _parseNullableString(map['branch']),
      );
      return parsed.hasAnyInfo ? parsed : null;
    }
    return null;
  }
}

class ReceiptDetail extends ReceiptItem {
  final ReceiptCustomer? customer;
  final ReceiptCollectorKtv? collectorKtv;
  final String? ktvCollectionMethod;
  final String? ktvCollectedAt;
  final List<ReceiptSubItem> items;
  final ReceiptBankAccount? bankAccount;
  final ReceiptVerifier? verifiedBy;
  final int? batchId;
  final ReceiptBatchInfo? batch;
  final ReceiptOrderInfo? order;

  const ReceiptDetail({
    required super.billType,
    required super.id,
    required super.code,
    required super.title,
    super.scope,
    super.orderId,
    super.isRentPayment,
    super.isDeposit,
    super.method,
    super.methodLabel,
    super.amount,
    super.paidAmount,
    super.remainingAmount,
    super.paymentCount,
    super.status,
    super.statusKey,
    super.statusLabel,
    super.billingCycle,
    super.periodStart,
    super.periodEnd,
    super.transferContent,
    super.qrUrl,
    super.notes,
    super.proofImages,
    super.verifiedAt,
    super.createdAt,
    this.customer,
    this.collectorKtv,
    this.ktvCollectionMethod,
    this.ktvCollectedAt,
    this.items = const [],
    this.bankAccount,
    this.verifiedBy,
    this.batchId,
    this.batch,
    this.order,
  });

  bool get isUnpaidOrPartial =>
      statusKey == 'unpaid' ||
      statusKey == 'partial' ||
      (statusKey != 'paid' && statusKey != 'cancelled' && remainingAmount > 0);

  bool get canUploadProof =>
      isPayment && statusKey != 'paid' && statusKey != 'cancelled';

  factory ReceiptDetail.fromJson(Map<String, dynamic> json) {
    final base = ReceiptItem.fromJson(json);

    final customerRaw = json['customer'];
    final collectorRaw = json['collector_ktv'];
    final verifiedByRaw = json['verified_by'];
    final batchRaw = json['batch'];
    final orderRaw = json['order'];
    final itemsRaw = json['items'];

    final subItems = itemsRaw is List
        ? itemsRaw
            .whereType<Map>()
            .map((e) => ReceiptSubItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <ReceiptSubItem>[];

    return ReceiptDetail(
      billType: base.billType,
      id: base.id,
      code: base.code,
      title: base.title,
      scope: base.scope,
      orderId: base.orderId,
      isRentPayment: base.isRentPayment,
      isDeposit: base.isDeposit,
      method: base.method,
      methodLabel: base.methodLabel,
      amount: base.amount,
      paidAmount: base.paidAmount,
      remainingAmount: base.remainingAmount,
      paymentCount: base.paymentCount,
      status: base.status,
      statusKey: base.statusKey,
      statusLabel: base.statusLabel,
      billingCycle: base.billingCycle,
      periodStart: base.periodStart,
      periodEnd: base.periodEnd,
      transferContent: base.transferContent,
      qrUrl: base.qrUrl,
      notes: base.notes,
      proofImages: base.proofImages,
      verifiedAt: base.verifiedAt,
      createdAt: base.createdAt,
      customer: customerRaw is Map
          ? ReceiptCustomer.fromJson(Map<String, dynamic>.from(customerRaw))
          : null,
      collectorKtv: collectorRaw is Map
          ? ReceiptCollectorKtv.fromJson(
              Map<String, dynamic>.from(collectorRaw),
            )
          : null,
      ktvCollectionMethod: _parseNullableString(json['ktv_collection_method']),
      ktvCollectedAt: _parseNullableString(json['ktv_collected_at']),
      items: subItems,
      bankAccount: ReceiptBankAccount.tryParse(json['bank_account']),
      verifiedBy: verifiedByRaw is Map
          ? ReceiptVerifier.fromJson(Map<String, dynamic>.from(verifiedByRaw))
          : null,
      batchId: _parseNullableInt(json['batch_id']),
      batch: batchRaw is Map
          ? ReceiptBatchInfo.fromJson(Map<String, dynamic>.from(batchRaw))
          : null,
      order: orderRaw is Map
          ? ReceiptOrderInfo.fromJson(Map<String, dynamic>.from(orderRaw))
          : null,
    );
  }
}
