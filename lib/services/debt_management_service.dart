import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path_manager;
import 'package:socbay/config/app_config.dart';
import 'package:socbay/data/data_provider/api_endpoints.dart';
import 'package:socbay/data/model/debt_model.dart';
import 'package:socbay/utils/auth_http.dart' as http;

class DebtManagementService {
  static List<DebtPerson>? _cachedKtvList;

  const DebtManagementService();

  Future<DebtListResponse> fetchDebts({
    String status = 'all',
    String billType = 'all',
    String orderCategory = 'all',
    String? search,
    String? startDate,
    String? endDate,
    int? saleId,
    int? customerId,
    int? orderId,
    int? collectorKtvId,
    int page = 1,
    int perPage = 20,
  }) async {
    final queryParams = <String, String>{
      'status': status,
      'bill_type': billType,
      'order_category': orderCategory,
      'page': page.toString(),
      'per_page': perPage.toString(),
    };

    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (startDate != null && startDate.trim().isNotEmpty) {
      queryParams['start_date'] = startDate.trim();
    }
    if (endDate != null && endDate.trim().isNotEmpty) {
      queryParams['end_date'] = endDate.trim();
    }
    if (saleId != null) {
      queryParams['sale_id'] = saleId.toString();
    }
    if (customerId != null) {
      queryParams['customer_id'] = customerId.toString();
    }
    if (orderId != null) {
      queryParams['order_id'] = orderId.toString();
    }
    if (collectorKtvId != null) {
      queryParams['collector_ktv_id'] = collectorKtvId.toString();
    }

    final url = AppConfig.instance.apiUri(ApiEndpoints.debts, queryParams);
    final response = await http.get(url);

    if (response.statusCode != HttpStatus.ok) {
      throw Exception(
        _extractMessage(
          response.body,
          fallback:
              'Không thể tải danh sách công nợ (HTTP ${response.statusCode})',
        ),
      );
    }

    final body = json.decode(response.body);
    if (body is Map &&
        (body['code'] == 200 || body['success'] == true) &&
        body['data'] is Map) {
      return DebtListResponse.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
    }

    throw Exception(
      _extractMessage(
        response.body,
        fallback: 'Không thể tải danh sách công nợ',
      ),
    );
  }

  Future<DebtDetail> fetchDebtDetail({
    required String billType,
    required int id,
  }) async {
    final url = AppConfig.instance.apiUri(
      ApiEndpoints.debtDetail(billType, id),
    );
    final response = await http.get(url);

    if (response.statusCode != HttpStatus.ok) {
      throw Exception(
        _extractMessage(
          response.body,
          fallback:
              'Không thể tải chi tiết công nợ (HTTP ${response.statusCode})',
        ),
      );
    }

    final body = json.decode(response.body);
    if (body is Map &&
        (body['code'] == 200 || body['success'] == true) &&
        body['data'] is Map) {
      return DebtDetail.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
    }

    throw Exception(
      _extractMessage(
        response.body,
        fallback: 'Không thể tải chi tiết công nợ',
      ),
    );
  }

  Future<String> approveDebt({
    required String billType,
    required int id,
    String? notes,
    List<File> proofImages = const [],
  }) async {
    final uri = Uri.parse(
      AppConfig.instance.apiUrl(ApiEndpoints.debtApprove(billType, id)),
    );

    if (proofImages.isEmpty) {
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: {if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim()},
      );
      return _handleActionResponse(
        response.statusCode,
        response.body,
        defaultSuccess: 'Duyệt công nợ thành công',
        defaultError: 'Duyệt công nợ thất bại',
      );
    }

    final request = http.MultipartRequest('POST', uri);
    if (notes != null && notes.trim().isNotEmpty) {
      request.fields['notes'] = notes.trim();
    }
    for (final file in proofImages.take(5)) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'proof_images[]',
          await file.readAsBytes(),
          filename: path_manager.basename(file.path),
        ),
      );
    }
    final resStream = await request.send();
    final response = await http.Response.fromStream(resStream);
    return _handleActionResponse(
      response.statusCode,
      response.body,
      defaultSuccess: 'Duyệt công nợ thành công',
      defaultError: 'Duyệt công nợ thất bại',
    );
  }

  Future<String> supplementPayment({
    required String billType,
    required int id,
    double? amount,
    required int method,
    bool approveImmediately = true,
    String? notes,
    List<File> proofImages = const [],
  }) async {
    final uri = Uri.parse(
      AppConfig.instance.apiUrl(
        ApiEndpoints.debtSupplementPayment(billType, id),
      ),
    );

    if (proofImages.isEmpty) {
      final payload = <String, dynamic>{
        'method': method,
        'approve_immediately': approveImmediately,
        if (amount != null && amount > 0) 'amount': amount,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      };
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: payload,
      );
      return _handleActionResponse(
        response.statusCode,
        response.body,
        defaultSuccess: 'Bổ sung thanh toán thành công',
        defaultError: 'Bổ sung thanh toán thất bại',
      );
    }

    final request = http.MultipartRequest('POST', uri);
    request.fields['method'] = method.toString();
    request.fields['approve_immediately'] = approveImmediately ? '1' : '0';
    if (amount != null && amount > 0) {
      request.fields['amount'] = amount.round().toString();
    }
    if (notes != null && notes.trim().isNotEmpty) {
      request.fields['notes'] = notes.trim();
    }
    for (final file in proofImages.take(5)) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'proof_images[]',
          await file.readAsBytes(),
          filename: path_manager.basename(file.path),
        ),
      );
    }

    final resStream = await request.send();
    final response = await http.Response.fromStream(resStream);
    return _handleActionResponse(
      response.statusCode,
      response.body,
      defaultSuccess: 'Bổ sung thanh toán thành công',
      defaultError: 'Bổ sung thanh toán thất bại',
    );
  }

  Future<({String message, DebtItem? item})> assignCollector({
    required String billType,
    required int id,
    int? collectorKtvId,
    String? notes,
  }) async {
    final uri = Uri.parse(
      AppConfig.instance.apiUrl(
        ApiEndpoints.debtAssignCollector(billType, id),
      ),
    );
    final payload = <String, dynamic>{
      'collector_ktv_id': collectorKtvId,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    };
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: payload,
    );

    final isUnassign = collectorKtvId == null || collectorKtvId <= 0;
    final defaultSuccess = isUnassign
        ? 'Đã gỡ KTV thu hộ thành công'
        : 'Đã gán KTV thu hộ thành công';
    final defaultError = isUnassign
        ? 'Gỡ KTV thu hộ thất bại'
        : 'Gán KTV thu hộ thất bại';

    final msg = _handleActionResponse(
      response.statusCode,
      response.body,
      defaultSuccess: defaultSuccess,
      defaultError: defaultError,
    );

    DebtItem? updatedItem;
    try {
      final decoded = json.decode(response.body);
      if (decoded is Map && decoded['data'] is Map) {
        updatedItem = DebtItem.fromJson(
          Map<String, dynamic>.from(decoded['data'] as Map),
        );
      }
    } catch (_) {}

    return (message: msg, item: updatedItem);
  }

  Future<List<DebtPerson>> fetchKtvList({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedKtvList != null && _cachedKtvList!.isNotEmpty) {
      return _cachedKtvList!;
    }

    final url = AppConfig.instance.apiUri(ApiEndpoints.userListAllKtv);
    final response = await http.get(url);

    if (response.statusCode != HttpStatus.ok) {
      throw Exception(
        _extractMessage(
          response.body,
          fallback:
              'Không thể tải danh sách KTV (HTTP ${response.statusCode})',
        ),
      );
    }

    final decoded = json.decode(response.body);
    List<dynamic> rawList = const [];
    if (decoded is List) {
      rawList = decoded;
    } else if (decoded is Map) {
      final data = decoded['data'];
      if (data is List) {
        rawList = data;
      } else if (data is Map) {
        for (final key in ['listStaff', 'ktvs', 'users', 'items', 'data']) {
          if (data[key] is List) {
            rawList = data[key] as List;
            break;
          }
        }
      }
    }

    final ktvs = rawList
        .whereType<Map>()
        .map((e) => DebtPerson.fromJson(Map<String, dynamic>.from(e)))
        .where((p) => (p.id ?? 0) > 0 && (p.name ?? '').isNotEmpty)
        .toList();

    _cachedKtvList = ktvs;
    return ktvs;
  }

  String _handleActionResponse(
    int statusCode,
    String rawBody, {
    required String defaultSuccess,
    required String defaultError,
  }) {
    if (statusCode != HttpStatus.ok && statusCode != HttpStatus.created) {
      throw Exception(
        _extractMessage(
          rawBody,
          fallback: '$defaultError (HTTP $statusCode)',
        ),
      );
    }
    try {
      final body = json.decode(rawBody);
      if (body is Map &&
          (body['code'] == 200 ||
              body['code'] == 1 ||
              body['success'] == true)) {
        return body['message']?.toString().trim().isNotEmpty == true
            ? body['message'].toString().trim()
            : defaultSuccess;
      }
    } catch (_) {}
    throw Exception(_extractMessage(rawBody, fallback: defaultError));
  }

  String _extractMessage(String rawBody, {required String fallback}) {
    try {
      final decoded = json.decode(rawBody);
      if (decoded is Map && decoded['message'] != null) {
        final msg = decoded['message'].toString().trim();
        if (msg.isNotEmpty) return msg;
      }
    } catch (_) {}
    return fallback;
  }
}
