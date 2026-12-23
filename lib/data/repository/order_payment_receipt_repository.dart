import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path_manager;
import 'package:socbay/config/app_config.dart';
import 'package:socbay/data/data_provider/api_endpoints.dart';
import 'package:socbay/data/model/receipt_model.dart';
import 'package:socbay/utils/auth_http.dart' as http;

class OrderPaymentReceiptRepository {
  const OrderPaymentReceiptRepository();

  Future<ReceiptListResponse> fetchReceipts({
    int? customerId,
    String status = 'all',
    String billType = 'all',
    String? search,
    String? startDate,
    String? endDate,
    int page = 1,
    int perPage = 20,
  }) async {
    final queryParams = <String, String>{
      'status': status,
      'bill_type': billType,
      'page': page.toString(),
      'per_page': perPage.toString(),
    };

    if (customerId != null) {
      queryParams['customer_id'] = customerId.toString();
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (startDate != null && startDate.trim().isNotEmpty) {
      queryParams['start_date'] = startDate.trim();
    }
    if (endDate != null && endDate.trim().isNotEmpty) {
      queryParams['end_date'] = endDate.trim();
    }

    final url = AppConfig.instance.apiUri(
      ApiEndpoints.orderPaymentReceipts,
      queryParams,
    );
    final response = await http.get(url);

    if (response.statusCode != HttpStatus.ok) {
      throw Exception(
        _extractErrorMessage(
          response.body,
          fallback:
              'Không thể tải danh sách phiếu thu (HTTP ${response.statusCode})',
        ),
      );
    }

    final body = json.decode(response.body);
    if (body is Map &&
        (body['code'] == 200 || body['success'] == true) &&
        body['data'] is Map) {
      return ReceiptListResponse.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
    }

    throw Exception(
      _extractErrorMessage(
        response.body,
        fallback: 'Không thể tải danh sách phiếu thu',
      ),
    );
  }

  Future<ReceiptDetail> fetchReceiptDetail({
    required String billType,
    required int id,
  }) async {
    final url = AppConfig.instance.apiUri(
      ApiEndpoints.orderPaymentReceiptDetail(billType, id),
    );
    final response = await http.get(url);

    if (response.statusCode != HttpStatus.ok) {
      throw Exception(
        _extractErrorMessage(
          response.body,
          fallback:
              'Không thể tải chi tiết phiếu thu (HTTP ${response.statusCode})',
        ),
      );
    }

    final body = json.decode(response.body);
    if (body is Map &&
        (body['code'] == 200 || body['success'] == true) &&
        body['data'] is Map) {
      return ReceiptDetail.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
    }

    throw Exception(
      _extractErrorMessage(
        response.body,
        fallback: 'Không thể tải chi tiết phiếu thu',
      ),
    );
  }

  Future<String> uploadPaymentProof({
    required int orderPaymentId,
    required List<File> files,
    String notes = '',
    int? paymentStatus,
  }) async {
    final uri = Uri.parse(
      AppConfig.instance.apiUrl(ApiEndpoints.uploadPaymentProof),
    );
    final request = http.MultipartRequest('POST', uri);
    request.fields['order_payment_id'] = orderPaymentId.toString();
    request.fields['notes'] = notes;
    if (paymentStatus != null) {
      request.fields['payment_status'] = paymentStatus.toString();
    }

    for (final file in files) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'payment_image_bill[]',
          await file.readAsBytes(),
          filename: path_manager.basename(file.path),
        ),
      );
    }

    final resStream = await request.send();
    final response = await http.Response.fromStream(resStream);

    if (response.statusCode != HttpStatus.ok) {
      throw Exception(
        _extractErrorMessage(
          response.body,
          fallback: 'Upload ảnh minh chứng lỗi (HTTP ${response.statusCode})',
        ),
      );
    }

    final body = json.decode(response.body);
    if (body is Map &&
        (body['code'] == 200 || body['code'] == 1 || body['success'] == true)) {
      return body['message']?.toString() ?? 'Tải ảnh minh chứng thành công';
    }

    throw Exception(
      _extractErrorMessage(
        response.body,
        fallback: 'Upload ảnh minh chứng thất bại',
      ),
    );
  }

  String _extractErrorMessage(String rawBody, {required String fallback}) {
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
