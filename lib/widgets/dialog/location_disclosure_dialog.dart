import 'package:flutter/material.dart';
import 'package:socbay/utils/color_util.dart';

enum LocationDisclosurePurpose {
  technicianShift,
  updateOrderAddress,
  findNearbyTechnician,
  pickAddressOnMap,
}

/// Hộp thoại Thông báo nổi bật (Prominent Disclosure) theo chính sách dữ liệu người dùng của Google Play.
/// Luôn hiển thị trước khi gọi hộp thoại xin quyền vị trí của hệ điều hành và chỉ tiếp tục khi người dùng chọn "Đồng ý".
class LocationDisclosureDialog {
  static Future<bool> showForPurpose(
    BuildContext context, {
    required LocationDisclosurePurpose purpose,
  }) async {
    switch (purpose) {
      case LocationDisclosurePurpose.technicianShift:
        return show(
          context,
          title: 'Cho phép Socbay truy cập vị trí ca làm việc',
          description:
              'Socbay thu thập dữ liệu vị trí của bạn để ghi nhận hành trình di chuyển và tính toán quãng đường trong ca làm việc của kỹ thuật viên.',
          details: const [
            'Dữ liệu vị trí chỉ được thu thập khi bạn chủ động bật công tắc "Bắt đầu ca làm việc".',
            'Trong suốt ca làm việc, ứng dụng duy trì thông báo đang hoạt động trên thanh trạng thái để tiếp tục ghi nhận hành trình ngay cả khi bạn thu nhỏ ứng dụng hoặc tắt màn hình.',
            'Việc thu thập vị trí dừng ngay lập tức khi bạn tắt ca làm việc.',
          ],
        );
      case LocationDisclosurePurpose.updateOrderAddress:
        return show(
          context,
          title: 'Cho phép Socbay truy cập vị trí',
          description:
              'Socbay thu thập dữ liệu vị trí hiện tại của bạn để cập nhật tọa độ địa chỉ cho đơn dịch vụ, giúp kỹ thuật viên xác định đúng vị trí hỗ trợ.',
          details: const [
            'Vị trí chỉ được lấy một lần khi bạn nhấn "Cập nhật địa chỉ hiện tại".',
            'Ứng dụng không tự động theo dõi vị trí của bạn sau khi hoàn tất cập nhật.',
          ],
        );
      case LocationDisclosurePurpose.findNearbyTechnician:
        return show(
          context,
          title: 'Cho phép Socbay truy cập vị trí',
          description:
              'Socbay thu thập dữ liệu vị trí hiện tại của bạn để tính khoảng cách và gợi ý các kỹ thuật viên gần bạn nhất.',
          details: const [
            'Vị trí chỉ được sử dụng trong lúc bạn dùng tính năng tìm kỹ thuật viên gần bạn.',
            'Bạn có thể tắt hoặc thu hồi quyền vị trí bất kỳ lúc nào trong phần Cài đặt thiết bị.',
          ],
        );
      case LocationDisclosurePurpose.pickAddressOnMap:
        return show(
          context,
          title: 'Cho phép Socbay truy cập vị trí',
          description:
              'Socbay thu thập dữ liệu vị trí hiện tại của bạn để định vị trên bản đồ và hỗ trợ bạn chọn địa chỉ đặt dịch vụ nhanh chóng, chính xác hơn.',
          details: const [
            'Vị trí chỉ được sử dụng khi bạn đang mở màn hình chọn địa chỉ trên bản đồ.',
            'Bạn có thể tắt hoặc thu hồi quyền vị trí bất kỳ lúc nào trong phần Cài đặt thiết bị.',
          ],
        );
    }
  }

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String description,
    List<String> details = const [],
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            title: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ColorUtil.bangladeshGreen.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    color: ColorUtil.bangladeshGreen,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: Colors.black87,
                    ),
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ...details.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 5),
                              child: Icon(
                                Icons.check_circle_outline,
                                size: 15,
                                color: ColorUtil.bangladeshGreen,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: Colors.grey.shade800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.grey.shade700,
                        side: BorderSide(color: Colors.grey.shade400),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text(
                        'Từ chối',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorUtil.bangladeshGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text(
                        'Đồng ý',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    return result == true;
  }
}

