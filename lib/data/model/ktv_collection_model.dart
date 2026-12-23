import 'package:socbay/data/model/wallet_model.dart';

int _parseIntSafe(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is double) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

int? _parseNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is double) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

double _parseDoubleSafe(dynamic value, {double fallback = 0.0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? fallback;
  return fallback;
}

bool _parseBoolSafe(dynamic value, {bool fallback = false}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.trim().toLowerCase();
    if (lower == 'true' || lower == '1') return true;
    if (lower == 'false' || lower == '0') return false;
  }
  return fallback;
}

String _parseStringSafe(dynamic value) {
  if (value == null) return '';
  return value.toString();
}

List<String> _parseStringList(dynamic value) {
  if (value is List) {
    return value
        .map((e) => e?.toString().trim() ?? '')
        .where((e) => e.isNotEmpty)
        .toList();
  }
  return const [];
}

class KtvCollectionSummary {
  final int pendingCount;
  final double pendingAmount;
  final int waitingApproveCount;
  final int completedCount;

  const KtvCollectionSummary({
    this.pendingCount = 0,
    this.pendingAmount = 0.0,
    this.waitingApproveCount = 0,
    this.completedCount = 0,
  });

  factory KtvCollectionSummary.fromJson(Map<String, dynamic> json) {
    return KtvCollectionSummary(
      pendingCount: _parseIntSafe(json['pending_count']),
      pendingAmount: _parseDoubleSafe(json['pending_amount']),
      waitingApproveCount: _parseIntSafe(json['waiting_approve_count']),
      completedCount: _parseIntSafe(json['completed_count']),
    );
  }
}

class KtvCollectionMeta {
  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  const KtvCollectionMeta({
    this.currentPage = 1,
    this.perPage = 20,
    this.total = 0,
    this.lastPage = 1,
  });

  bool get hasMore => currentPage < lastPage;

  factory KtvCollectionMeta.fromJson(Map<String, dynamic> json) {
    return KtvCollectionMeta(
      currentPage: _parseIntSafe(json['current_page'], fallback: 1),
      perPage: _parseIntSafe(json['per_page'], fallback: 20),
      total: _parseIntSafe(json['total']),
      lastPage: _parseIntSafe(json['last_page'], fallback: 1),
    );
  }
}

class KtvCollectionCustomer {
  final int? id;
  final String name;
  final String phone;
  final String address;

  const KtvCollectionCustomer({
    this.id,
    this.name = '',
    this.phone = '',
    this.address = '',
  });

  factory KtvCollectionCustomer.fromJson(Map<String, dynamic> json) {
    return KtvCollectionCustomer(
      id: _parseNullableInt(json['id']),
      name: _parseStringSafe(json['name']),
      phone: _parseStringSafe(json['phone']),
      address: _parseStringSafe(json['address']),
    );
  }
}

class KtvCollectionBillItem {
  final String billType; // "batch" | "payment"
  final int id;
  final String code;
  final String title;
  final bool isDeposit;
  final int? orderId;
  final KtvCollectionCustomer? customer;
  final double totalAmount;
  final double collectAmount;
  final int paymentCount;
  final int? status;
  final String appStatus;
  final String appStatusLabel;
  final int? ktvCollectionMethod;
  final String? ktvCollectedAt;
  final bool isWalletCredited;
  final String? createdAt;

  const KtvCollectionBillItem({
    required this.billType,
    required this.id,
    this.code = '',
    this.title = '',
    this.isDeposit = false,
    this.orderId,
    this.customer,
    this.totalAmount = 0.0,
    this.collectAmount = 0.0,
    this.paymentCount = 1,
    this.status,
    this.appStatus = '',
    this.appStatusLabel = '',
    this.ktvCollectionMethod,
    this.ktvCollectedAt,
    this.isWalletCredited = false,
    this.createdAt,
  });

  bool get isBatch => billType == 'batch';

  factory KtvCollectionBillItem.fromJson(Map<String, dynamic> json) {
    final customerJson = json['customer'];
    return KtvCollectionBillItem(
      billType: _parseStringSafe(json['bill_type']).isEmpty
          ? 'payment'
          : _parseStringSafe(json['bill_type']),
      id: _parseIntSafe(json['id']),
      code: _parseStringSafe(json['code']),
      title: _parseStringSafe(json['title']),
      isDeposit: _parseBoolSafe(json['is_deposit']),
      orderId: _parseNullableInt(json['order_id']),
      customer: customerJson is Map
          ? KtvCollectionCustomer.fromJson(
              Map<String, dynamic>.from(customerJson),
            )
          : null,
      totalAmount: _parseDoubleSafe(json['total_amount']),
      collectAmount: _parseDoubleSafe(json['collect_amount']),
      paymentCount: _parseIntSafe(json['payment_count'], fallback: 1),
      status: _parseNullableInt(json['status']),
      appStatus: _parseStringSafe(json['app_status']),
      appStatusLabel: _parseStringSafe(json['app_status_label']),
      ktvCollectionMethod: _parseNullableInt(json['ktv_collection_method']),
      ktvCollectedAt: json['ktv_collected_at']?.toString(),
      isWalletCredited: _parseBoolSafe(json['is_wallet_credited']),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class KtvCollectionListResponse {
  final KtvCollectionSummary summary;
  final List<KtvCollectionBillItem> items;
  final KtvCollectionMeta meta;

  const KtvCollectionListResponse({
    this.summary = const KtvCollectionSummary(),
    this.items = const [],
    this.meta = const KtvCollectionMeta(),
  });

  factory KtvCollectionListResponse.fromJson(Map<String, dynamic> json) {
    final rawSummary = json['summary'];
    final rawData = json['data'];
    final rawMeta = json['meta'];

    return KtvCollectionListResponse(
      summary: rawSummary is Map
          ? KtvCollectionSummary.fromJson(Map<String, dynamic>.from(rawSummary))
          : const KtvCollectionSummary(),
      items: rawData is List
          ? rawData
                .whereType<Map>()
                .map(
                  (e) => KtvCollectionBillItem.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
      meta: rawMeta is Map
          ? KtvCollectionMeta.fromJson(Map<String, dynamic>.from(rawMeta))
          : const KtvCollectionMeta(),
    );
  }
}

class KtvCollectionLineItem {
  final int? orderPaymentId;
  final int? orderId;
  final String invoiceCode;
  final bool isDeposit;
  final String billingCycle;
  final String? periodStart;
  final String? periodEnd;
  final double amount;
  final double allocatedAmount;

  const KtvCollectionLineItem({
    this.orderPaymentId,
    this.orderId,
    this.invoiceCode = '',
    this.isDeposit = false,
    this.billingCycle = '',
    this.periodStart,
    this.periodEnd,
    this.amount = 0.0,
    this.allocatedAmount = 0.0,
  });

  factory KtvCollectionLineItem.fromJson(Map<String, dynamic> json) {
    return KtvCollectionLineItem(
      orderPaymentId: _parseNullableInt(json['order_payment_id']),
      orderId: _parseNullableInt(json['order_id']),
      invoiceCode: _parseStringSafe(json['invoice_code']),
      isDeposit: _parseBoolSafe(json['is_deposit']),
      billingCycle: _parseStringSafe(json['billing_cycle']),
      periodStart: json['period_start']?.toString(),
      periodEnd: json['period_end']?.toString(),
      amount: _parseDoubleSafe(json['amount']),
      allocatedAmount: _parseDoubleSafe(json['allocated_amount']),
    );
  }
}

class KtvCollectionDetail {
  final String billType;
  final int id;
  final String code;
  final String title;
  final bool isDeposit;
  final int? orderId;
  final KtvCollectionCustomer? customer;
  final double totalAmount;
  final double paidAmount;
  final double collectAmount;
  final int paymentCount;
  final String transferContent;
  final String qrUrl;
  final int? status;
  final String appStatus;
  final String appStatusLabel;
  final bool canConfirm;
  final int? ktvCollectionMethod;
  final String? ktvCollectedAt;
  final bool isWalletCredited;
  final String notes;
  final List<String> proofImages;
  final List<KtvCollectionLineItem> items;
  final String? createdAt;

  const KtvCollectionDetail({
    required this.billType,
    required this.id,
    this.code = '',
    this.title = '',
    this.isDeposit = false,
    this.orderId,
    this.customer,
    this.totalAmount = 0.0,
    this.paidAmount = 0.0,
    this.collectAmount = 0.0,
    this.paymentCount = 1,
    this.transferContent = '',
    this.qrUrl = '',
    this.status,
    this.appStatus = '',
    this.appStatusLabel = '',
    this.canConfirm = false,
    this.ktvCollectionMethod,
    this.ktvCollectedAt,
    this.isWalletCredited = false,
    this.notes = '',
    this.proofImages = const [],
    this.items = const [],
    this.createdAt,
  });

  bool get isBatch => billType == 'batch';

  String get collectionMethodLabel {
    if (ktvCollectionMethod == 0) return 'Tiền mặt';
    if (ktvCollectionMethod == 1) return 'Khách ck vào tài khoản công ty';
    return '';
  }

  factory KtvCollectionDetail.fromJson(Map<String, dynamic> json) {
    final customerJson = json['customer'];
    final rawItems = json['items'];
    final parsedItems = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (e) => KtvCollectionLineItem.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
        : const <KtvCollectionLineItem>[];

    return KtvCollectionDetail(
      billType: _parseStringSafe(json['bill_type']).isEmpty
          ? 'payment'
          : _parseStringSafe(json['bill_type']),
      id: _parseIntSafe(json['id']),
      code: _parseStringSafe(json['code']),
      title: _parseStringSafe(json['title']),
      isDeposit: _parseBoolSafe(json['is_deposit']),
      orderId: _parseNullableInt(json['order_id']),
      customer: customerJson is Map
          ? KtvCollectionCustomer.fromJson(
              Map<String, dynamic>.from(customerJson),
            )
          : null,
      totalAmount: _parseDoubleSafe(json['total_amount']),
      paidAmount: _parseDoubleSafe(json['paid_amount']),
      collectAmount: _parseDoubleSafe(json['collect_amount']),
      paymentCount: _parseIntSafe(
        json['payment_count'],
        fallback: parsedItems.isNotEmpty ? parsedItems.length : 1,
      ),
      transferContent: _parseStringSafe(json['transfer_content']),
      qrUrl: _parseStringSafe(json['qr_url']),
      status: _parseNullableInt(json['status']),
      appStatus: _parseStringSafe(json['app_status']),
      appStatusLabel: _parseStringSafe(json['app_status_label']),
      canConfirm: _parseBoolSafe(json['can_confirm']),
      ktvCollectionMethod: _parseNullableInt(json['ktv_collection_method']),
      ktvCollectedAt: json['ktv_collected_at']?.toString(),
      isWalletCredited: _parseBoolSafe(json['is_wallet_credited']),
      notes: _parseStringSafe(json['notes']),
      proofImages: _parseStringList(json['proof_images']),
      items: parsedItems,
      createdAt: json['created_at']?.toString(),
    );
  }
}

class KtvCollectionConfirmResult {
  final String billType;
  final int id;
  final int? status;
  final String appStatus;
  final int? ktvCollectionMethod;
  final String? ktvCollectedAt;
  final bool isWalletCredited;
  final int? ktvWalletTransactionId;
  final List<String> proofImages;

  const KtvCollectionConfirmResult({
    required this.billType,
    required this.id,
    this.status,
    this.appStatus = '',
    this.ktvCollectionMethod,
    this.ktvCollectedAt,
    this.isWalletCredited = false,
    this.ktvWalletTransactionId,
    this.proofImages = const [],
  });

  factory KtvCollectionConfirmResult.fromJson(Map<String, dynamic> json) {
    return KtvCollectionConfirmResult(
      billType: _parseStringSafe(json['bill_type']),
      id: _parseIntSafe(json['id']),
      status: _parseNullableInt(json['status']),
      appStatus: _parseStringSafe(json['app_status']),
      ktvCollectionMethod: _parseNullableInt(json['ktv_collection_method']),
      ktvCollectedAt: json['ktv_collected_at']?.toString(),
      isWalletCredited: _parseBoolSafe(json['is_wallet_credited']),
      ktvWalletTransactionId: _parseNullableInt(
        json['ktv_wallet_transaction_id'],
      ),
      proofImages: _parseStringList(json['proof_images']),
    );
  }
}

class KtvWalletOverview {
  final double balance;
  final double pendingCashCollectAmount;
  final List<WalletTransactionModel> transactions;
  final KtvCollectionMeta meta;

  const KtvWalletOverview({
    this.balance = 0.0,
    this.pendingCashCollectAmount = 0.0,
    this.transactions = const [],
    this.meta = const KtvCollectionMeta(),
  });

  factory KtvWalletOverview.fromJson(Map<String, dynamic> json) {
    final walletJson = json['wallet'] is Map
        ? Map<String, dynamic>.from(json['wallet'])
        : const <String, dynamic>{};
    final rawTransactions = json['transactions'];
    final rawMeta = json['meta'];

    return KtvWalletOverview(
      balance: _parseDoubleSafe(walletJson['balance']),
      pendingCashCollectAmount: _parseDoubleSafe(
        walletJson['pending_cash_collect_amount'],
      ),
      transactions: rawTransactions is List
          ? rawTransactions
                .whereType<Map>()
                .map(
                  (e) => WalletTransactionModel.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
      meta: rawMeta is Map
          ? KtvCollectionMeta.fromJson(Map<String, dynamic>.from(rawMeta))
          : const KtvCollectionMeta(),
    );
  }
}
