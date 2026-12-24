double _debtParseDouble(dynamic value, {double fallback = 0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim()) ?? fallback;
}

int _debtParseInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim()) ?? fallback;
}

int? _debtParseNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

bool _debtParseBool(dynamic value, {bool fallback = false}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is num) return value != 0;
  final s = value.toString().trim().toLowerCase();
  if (s == 'true' || s == '1') return true;
  if (s == 'false' || s == '0') return false;
  return fallback;
}

String? _debtParseNullableString(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}

List<String> _debtParseStringList(dynamic value) {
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

class DebtPermissions {
  final bool canApprove;
  final bool canSupplementPayment;
  final bool canAssignCollector;

  const DebtPermissions({
    this.canApprove = false,
    this.canSupplementPayment = false,
    this.canAssignCollector = false,
  });

  factory DebtPermissions.fromJson(Map<String, dynamic> json) {
    return DebtPermissions(
      canApprove: _debtParseBool(json['can_approve']),
      canSupplementPayment: _debtParseBool(json['can_supplement_payment']),
      canAssignCollector: _debtParseBool(json['can_assign_collector']),
    );
  }
}

class DebtSummary {
  final int totalCount;
  final double totalOutstandingAmount;
  final double totalUnpaidAmount;
  final double totalPendingAmount;
  final int unpaidCount;
  final int partialCount;
  final int pendingCount;
  final int batchCount;
  final int paymentCount;

  const DebtSummary({
    this.totalCount = 0,
    this.totalOutstandingAmount = 0,
    this.totalUnpaidAmount = 0,
    this.totalPendingAmount = 0,
    this.unpaidCount = 0,
    this.partialCount = 0,
    this.pendingCount = 0,
    this.batchCount = 0,
    this.paymentCount = 0,
  });

  int get unpaidAndPartialCount => unpaidCount + partialCount;

  factory DebtSummary.fromJson(Map<String, dynamic> json) {
    return DebtSummary(
      totalCount: _debtParseInt(json['total_count']),
      totalOutstandingAmount: _debtParseDouble(
        json['total_outstanding_amount'],
      ),
      totalUnpaidAmount: _debtParseDouble(json['total_unpaid_amount']),
      totalPendingAmount: _debtParseDouble(json['total_pending_amount']),
      unpaidCount: _debtParseInt(json['unpaid_count']),
      partialCount: _debtParseInt(json['partial_count']),
      pendingCount: _debtParseInt(json['pending_count']),
      batchCount: _debtParseInt(json['batch_count']),
      paymentCount: _debtParseInt(json['payment_count']),
    );
  }
}

class DebtPaginationMeta {
  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  const DebtPaginationMeta({
    this.currentPage = 1,
    this.perPage = 20,
    this.total = 0,
    this.lastPage = 1,
  });

  bool get hasMore => currentPage < lastPage;

  factory DebtPaginationMeta.fromJson(Map<String, dynamic> json) {
    return DebtPaginationMeta(
      currentPage: _debtParseInt(json['current_page'], fallback: 1),
      perPage: _debtParseInt(json['per_page'], fallback: 20),
      total: _debtParseInt(json['total']),
      lastPage: _debtParseInt(json['last_page'], fallback: 1),
    );
  }
}

class DebtPerson {
  final int? id;
  final String? name;
  final String? phone;
  final String? address;

  const DebtPerson({this.id, this.name, this.phone, this.address});

  factory DebtPerson.fromJson(Map<String, dynamic> json) {
    return DebtPerson(
      id: _debtParseNullableInt(json['id']),
      name: _debtParseNullableString(json['name'] ?? json['username']),
      phone: _debtParseNullableString(json['phone']),
      address: _debtParseNullableString(json['address']),
    );
  }
}

class DebtSubItem {
  final int? orderPaymentId;
  final int? orderId;
  final int? orderType;
  final String? orderCategory;
  final String? orderCategoryLabel;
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

  const DebtSubItem({
    this.orderPaymentId,
    this.orderId,
    this.orderType,
    this.orderCategory,
    this.orderCategoryLabel,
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

  bool get isServiceOrder => orderCategory == 'service';

  bool get shouldShowBillingPeriod =>
      !isServiceOrder &&
      (billingCycle != null ||
          (periodStart ?? '').isNotEmpty ||
          (periodEnd ?? '').isNotEmpty);

  factory DebtSubItem.fromJson(Map<String, dynamic> json) {
    return DebtSubItem(
      orderPaymentId: _debtParseNullableInt(json['order_payment_id']),
      orderId: _debtParseNullableInt(json['order_id']),
      orderType: _debtParseNullableInt(json['order_type']),
      orderCategory: _debtParseNullableString(json['order_category']),
      orderCategoryLabel: _debtParseNullableString(
        json['order_category_label'],
      ),
      invoiceCode: _debtParseNullableString(json['invoice_code']),
      isRentPayment: _debtParseBool(json['is_rent_payment']),
      isDeposit: _debtParseBool(json['is_deposit']),
      billingCycle: _debtParseNullableInt(json['billing_cycle']),
      periodStart: _debtParseNullableString(json['period_start']),
      periodEnd: _debtParseNullableString(json['period_end']),
      amount: _debtParseDouble(json['amount']),
      allocatedAmount: _debtParseDouble(json['allocated_amount']),
      paidAmount: _debtParseDouble(json['paid_amount']),
      paymentStatus: _debtParseNullableInt(json['payment_status']),
      statusKey: _debtParseNullableString(json['status_key']) ?? 'unpaid',
      statusLabel: _debtParseNullableString(json['status_label']) ?? '',
    );
  }
}

class DebtBatchInfo {
  final int? id;
  final String? batchCode;
  final dynamic status;
  final double totalAmount;

  const DebtBatchInfo({
    this.id,
    this.batchCode,
    this.status,
    this.totalAmount = 0,
  });

  factory DebtBatchInfo.fromJson(Map<String, dynamic> json) {
    return DebtBatchInfo(
      id: _debtParseNullableInt(json['id']),
      batchCode: _debtParseNullableString(json['batch_code']),
      status: json['status'],
      totalAmount: _debtParseDouble(json['total_amount']),
    );
  }
}

class DebtOrderProduct {
  final int? orderDetailId;
  final int? productId;
  final String productName;
  final int quantity;
  final double price;

  const DebtOrderProduct({
    this.orderDetailId,
    this.productId,
    required this.productName,
    this.quantity = 1,
    this.price = 0,
  });

  factory DebtOrderProduct.fromJson(Map<String, dynamic> json) {
    return DebtOrderProduct(
      orderDetailId: _debtParseNullableInt(json['order_detail_id']),
      productId: _debtParseNullableInt(json['product_id']),
      productName: _debtParseNullableString(json['product_name']) ?? 'Sản phẩm',
      quantity: _debtParseInt(json['quantity'], fallback: 1),
      price: _debtParseDouble(json['price']),
    );
  }
}

class DebtOrderInfo {
  final int? id;
  final String? type;
  final String? status;
  final double price;
  final String? createdAt;
  final List<DebtOrderProduct> products;

  const DebtOrderInfo({
    this.id,
    this.type,
    this.status,
    this.price = 0,
    this.createdAt,
    this.products = const [],
  });

  factory DebtOrderInfo.fromJson(Map<String, dynamic> json) {
    final productsRaw = json['products'];
    final products = productsRaw is List
        ? productsRaw
            .whereType<Map>()
            .map(
              (e) => DebtOrderProduct.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList()
        : <DebtOrderProduct>[];

    return DebtOrderInfo(
      id: _debtParseNullableInt(json['id']),
      type: _debtParseNullableString(json['type']),
      status: _debtParseNullableString(json['status']),
      price: _debtParseDouble(json['price']),
      createdAt: _debtParseNullableString(json['created_at']),
      products: products,
    );
  }
}

class DebtBankAccount {
  final String? bankName;
  final String? accountNumber;
  final String? accountName;
  final String? branch;
  final String? rawText;

  const DebtBankAccount({
    this.bankName,
    this.accountNumber,
    this.accountName,
    this.branch,
    this.rawText,
  });

  bool get hasAnyInfo =>
      (bankName ?? '').isNotEmpty ||
      (accountNumber ?? '').isNotEmpty ||
      (accountName ?? '').isNotEmpty ||
      (rawText ?? '').isNotEmpty;

  static DebtBankAccount? tryParse(dynamic raw) {
    if (raw == null) return null;
    if (raw is String) {
      final s = raw.trim();
      return s.isEmpty ? null : DebtBankAccount(rawText: s);
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final parsed = DebtBankAccount(
        bankName: _debtParseNullableString(
          map['bank_name'] ?? map['bank'] ?? map['name'],
        ),
        accountNumber: _debtParseNullableString(
          map['account_number'] ?? map['account_no'] ?? map['number'],
        ),
        accountName: _debtParseNullableString(
          map['account_name'] ?? map['account_holder'] ?? map['owner'],
        ),
        branch: _debtParseNullableString(map['branch']),
      );
      return parsed.hasAnyInfo ? parsed : null;
    }
    return null;
  }
}

class DebtItem {
  final String billType;
  final int id;
  final String code;
  final String title;
  final String? scope;
  final int? orderId;
  final int? orderType;
  final String? orderCategory;
  final String? orderCategoryLabel;
  final bool isRentPayment;
  final bool isDeposit;
  final DebtPerson? customer;
  final DebtPerson? sale;
  final DebtPerson? collectorKtv;
  final dynamic ktvCollectionMethod;
  final String? ktvCollectedAt;
  final int? method;
  final String? methodLabel;
  final double amount;
  final double paidAmount;
  final double remainingAmount;
  final int paymentCount;
  final int? status;
  final String statusKey;
  final String statusLabel;
  final bool canApprove;
  final bool canSupplementPayment;
  final bool canAssignCollector;
  final int? billingCycle;
  final String? periodStart;
  final String? periodEnd;
  final String? transferContent;
  final String? qrUrl;
  final String? notes;
  final List<String> proofImages;
  final String? verifiedAt;
  final String? createdAt;

  const DebtItem({
    required this.billType,
    required this.id,
    required this.code,
    required this.title,
    this.scope,
    this.orderId,
    this.orderType,
    this.orderCategory,
    this.orderCategoryLabel,
    this.isRentPayment = false,
    this.isDeposit = false,
    this.customer,
    this.sale,
    this.collectorKtv,
    this.ktvCollectionMethod,
    this.ktvCollectedAt,
    this.method,
    this.methodLabel,
    this.amount = 0,
    this.paidAmount = 0,
    this.remainingAmount = 0,
    this.paymentCount = 1,
    this.status,
    this.statusKey = 'unpaid',
    this.statusLabel = '',
    this.canApprove = false,
    this.canSupplementPayment = false,
    this.canAssignCollector = false,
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
  bool get isServiceOrder => orderCategory == 'service';
  bool get isRentOrder => orderCategory == 'rent';
  bool get hasCollectorKtv =>
      collectorKtv != null &&
      ((collectorKtv!.id ?? 0) > 0 || (collectorKtv!.name ?? '').isNotEmpty);
  bool get canShowAssignCollector =>
      canAssignCollector && (statusKey == 'unpaid' || statusKey == 'partial');
  bool get shouldShowBillingPeriod =>
      !isServiceOrder &&
      (billingCycle != null ||
          (periodStart ?? '').isNotEmpty ||
          (periodEnd ?? '').isNotEmpty);
  bool get isDepositReceipt =>
      isDeposit || code.trim().toUpperCase().startsWith('COC');

  String get ktvCollectionMethodLabel {
    final raw = ktvCollectionMethod?.toString().trim();
    if (raw == null || raw.isEmpty) return '';
    if (raw == '0') return 'Tiền mặt';
    if (raw == '1') return 'Chuyển khoản';
    return raw;
  }

  factory DebtItem.fromJson(Map<String, dynamic> json) {
    final customerRaw = json['customer'];
    final saleRaw = json['sale'];
    final collectorRaw = json['collector_ktv'];

    return DebtItem(
      billType: _debtParseNullableString(json['bill_type']) ?? 'payment',
      id: _debtParseInt(json['id']),
      code:
          _debtParseNullableString(json['code']) ?? '#${_debtParseInt(json['id'])}',
      title: _debtParseNullableString(json['title']) ?? 'Phiếu công nợ',
      scope: _debtParseNullableString(json['scope']),
      orderId: _debtParseNullableInt(json['order_id']),
      orderType: _debtParseNullableInt(json['order_type']),
      orderCategory: _debtParseNullableString(json['order_category']),
      orderCategoryLabel: _debtParseNullableString(
        json['order_category_label'],
      ),
      isRentPayment: _debtParseBool(json['is_rent_payment']),
      isDeposit: _debtParseBool(json['is_deposit']),
      customer: customerRaw is Map
          ? DebtPerson.fromJson(Map<String, dynamic>.from(customerRaw))
          : null,
      sale: saleRaw is Map
          ? DebtPerson.fromJson(Map<String, dynamic>.from(saleRaw))
          : null,
      collectorKtv: collectorRaw is Map
          ? DebtPerson.fromJson(Map<String, dynamic>.from(collectorRaw))
          : null,
      ktvCollectionMethod: json['ktv_collection_method'],
      ktvCollectedAt: _debtParseNullableString(json['ktv_collected_at']),
      method: _debtParseNullableInt(json['method']),
      methodLabel: _debtParseNullableString(json['method_label']),
      amount: _debtParseDouble(json['amount']),
      paidAmount: _debtParseDouble(json['paid_amount']),
      remainingAmount: _debtParseDouble(json['remaining_amount']),
      paymentCount: _debtParseInt(json['payment_count'], fallback: 1),
      status: _debtParseNullableInt(json['status']),
      statusKey: _debtParseNullableString(json['status_key']) ?? 'unpaid',
      statusLabel: _debtParseNullableString(json['status_label']) ?? '',
      canApprove: _debtParseBool(json['can_approve']),
      canSupplementPayment: _debtParseBool(json['can_supplement_payment']),
      canAssignCollector: _debtParseBool(json['can_assign_collector']),
      billingCycle: _debtParseNullableInt(json['billing_cycle']),
      periodStart: _debtParseNullableString(json['period_start']),
      periodEnd: _debtParseNullableString(json['period_end']),
      transferContent: _debtParseNullableString(json['transfer_content']),
      qrUrl: _debtParseNullableString(json['qr_url']),
      notes: _debtParseNullableString(json['notes']),
      proofImages: _debtParseStringList(json['proof_images']),
      verifiedAt: _debtParseNullableString(json['verified_at']),
      createdAt: _debtParseNullableString(json['created_at']),
    );
  }
}

class DebtDetail extends DebtItem {
  final List<DebtSubItem> items;
  final DebtBankAccount? bankAccount;
  final DebtPerson? verifiedBy;
  final bool isLockedInBatch;
  final int? batchId;
  final DebtBatchInfo? batch;
  final DebtOrderInfo? order;

  const DebtDetail({
    required super.billType,
    required super.id,
    required super.code,
    required super.title,
    super.scope,
    super.orderId,
    super.orderType,
    super.orderCategory,
    super.orderCategoryLabel,
    super.isRentPayment,
    super.isDeposit,
    super.customer,
    super.sale,
    super.collectorKtv,
    super.ktvCollectionMethod,
    super.ktvCollectedAt,
    super.method,
    super.methodLabel,
    super.amount,
    super.paidAmount,
    super.remainingAmount,
    super.paymentCount,
    super.status,
    super.statusKey,
    super.statusLabel,
    super.canApprove,
    super.canSupplementPayment,
    super.canAssignCollector,
    super.billingCycle,
    super.periodStart,
    super.periodEnd,
    super.transferContent,
    super.qrUrl,
    super.notes,
    super.proofImages,
    super.verifiedAt,
    super.createdAt,
    this.items = const [],
    this.bankAccount,
    this.verifiedBy,
    this.isLockedInBatch = false,
    this.batchId,
    this.batch,
    this.order,
  });

  factory DebtDetail.fromJson(Map<String, dynamic> json) {
    final base = DebtItem.fromJson(json);
    final rawItems = json['items'];
    final subItems = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map((e) => DebtSubItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <DebtSubItem>[];

    final verifiedByRaw = json['verified_by'];
    final batchRaw = json['batch'];
    final orderRaw = json['order'];

    return DebtDetail(
      billType: base.billType,
      id: base.id,
      code: base.code,
      title: base.title,
      scope: base.scope,
      orderId: base.orderId,
      orderType: base.orderType,
      orderCategory: base.orderCategory,
      orderCategoryLabel: base.orderCategoryLabel,
      isRentPayment: base.isRentPayment,
      isDeposit: base.isDeposit,
      customer: base.customer,
      sale: base.sale,
      collectorKtv: base.collectorKtv,
      ktvCollectionMethod: base.ktvCollectionMethod,
      ktvCollectedAt: base.ktvCollectedAt,
      method: base.method,
      methodLabel: base.methodLabel,
      amount: base.amount,
      paidAmount: base.paidAmount,
      remainingAmount: base.remainingAmount,
      paymentCount: base.paymentCount,
      status: base.status,
      statusKey: base.statusKey,
      statusLabel: base.statusLabel,
      canApprove: base.canApprove,
      canSupplementPayment: base.canSupplementPayment,
      canAssignCollector: base.canAssignCollector,
      billingCycle: base.billingCycle,
      periodStart: base.periodStart,
      periodEnd: base.periodEnd,
      transferContent: base.transferContent,
      qrUrl: base.qrUrl,
      notes: base.notes,
      proofImages: base.proofImages,
      verifiedAt: base.verifiedAt,
      createdAt: base.createdAt,
      items: subItems,
      bankAccount: DebtBankAccount.tryParse(json['bank_account']),
      verifiedBy: verifiedByRaw is Map
          ? DebtPerson.fromJson(Map<String, dynamic>.from(verifiedByRaw))
          : null,
      isLockedInBatch: _debtParseBool(json['is_locked_in_batch']),
      batchId: _debtParseNullableInt(json['batch_id']),
      batch: batchRaw is Map
          ? DebtBatchInfo.fromJson(Map<String, dynamic>.from(batchRaw))
          : null,
      order: orderRaw is Map
          ? DebtOrderInfo.fromJson(Map<String, dynamic>.from(orderRaw))
          : null,
    );
  }
}

class DebtListResponse {
  final DebtPermissions permissions;
  final DebtSummary summary;
  final List<DebtItem> items;
  final DebtPaginationMeta meta;

  const DebtListResponse({
    required this.permissions,
    required this.summary,
    required this.items,
    required this.meta,
  });

  factory DebtListResponse.fromJson(Map<String, dynamic> data) {
    final permsRaw = data['permissions'];
    final summaryRaw = data['summary'];
    final itemsRaw = data['items'];
    final metaRaw = data['meta'];

    final permissions = permsRaw is Map
        ? DebtPermissions.fromJson(Map<String, dynamic>.from(permsRaw))
        : const DebtPermissions();

    final summary = summaryRaw is Map
        ? DebtSummary.fromJson(Map<String, dynamic>.from(summaryRaw))
        : const DebtSummary();

    final items = itemsRaw is List
        ? itemsRaw
            .whereType<Map>()
            .map((e) => DebtItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <DebtItem>[];

    final meta = metaRaw is Map
        ? DebtPaginationMeta.fromJson(Map<String, dynamic>.from(metaRaw))
        : const DebtPaginationMeta();

    return DebtListResponse(
      permissions: permissions,
      summary: summary,
      items: items,
      meta: meta,
    );
  }
}
