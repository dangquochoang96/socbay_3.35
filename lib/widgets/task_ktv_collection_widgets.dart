import 'package:flutter/material.dart';
import 'package:flutter_format_money_vietnam/flutter_format_money_vietnam.dart';
import 'package:intl/intl.dart';
import 'package:socbay/data/model/task_model.dart';
import 'package:socbay/routes.dart';
import 'package:socbay/utils/color_util.dart';

String _formatVnd(double amount) => amount.round().toVND();

String _formatShortDate(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  return DateFormat('dd/MM/yyyy').format(parsed);
}

String _formatPeriodText(TaskKtvCollectionItem item) {
  final start = _formatShortDate(item.periodStart);
  final end = _formatShortDate(item.periodEnd);
  if (start.isNotEmpty && end.isNotEmpty) {
    return '$start → $end';
  }
  if (item.billingCycle != null && item.billingCycle! > 0) {
    return 'Kỳ ${item.billingCycle} tháng';
  }
  return '';
}

/// Mở luồng thu tiền hộ:
/// - Nếu chỉ có 1 phiếu cần thu -> mở thẳng KtvCollectionDetailScreen.
/// - Nếu có nhiều phiếu -> mở BottomSheet chọn phiếu của khách hàng đó.
Future<void> openTaskKtvCollectionFlow(
  BuildContext context,
  TaskKtvCollections collections, {
  bool onlyPending = true,
  VoidCallback? onReturned,
}) async {
  final targetItems = onlyPending && collections.pendingItems.isNotEmpty
      ? collections.pendingItems
      : collections.items;

  if (targetItems.isEmpty) {
    await Navigator.pushNamed(context, Routes.ktvCollectionListScreen);
    onReturned?.call();
    return;
  }

  if (targetItems.length == 1) {
    final item = targetItems.first;
    await Navigator.pushNamed(
      context,
      Routes.ktvCollectionDetailScreen,
      arguments: {'billType': item.billType, 'id': item.id, 'code': item.code},
    );
    onReturned?.call();
    return;
  }

  final selected = await showModalBottomSheet<TaskKtvCollectionItem>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            ),
            const Text(
              'Chọn phiếu thu hộ',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: ColorUtil.raisinBlack,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Có ${targetItems.length} phiếu thu hộ của khách hàng này',
              style: const TextStyle(
                fontSize: 13,
                color: ColorUtil.spanishGray,
              ),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(sheetContext).size.height * 0.55,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: targetItems.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = targetItems[index];
                  final period = _formatPeriodText(item);
                  final isPending = item.isPending;

                  return InkWell(
                    onTap: () => Navigator.pop(sheetContext, item),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isPending
                            ? const Color(0xFFFFFBEB)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isPending
                              ? const Color(0xFFFDE68A)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      item.code,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: ColorUtil.raisinBlack,
                                      ),
                                    ),
                                    if (item.isBatch)
                                      _miniBadge(
                                        'Phiếu tổng (${item.paymentCount})',
                                        const Color(0xFF6D28D9),
                                        const Color(0xFFF5F3FF),
                                      ),
                                    if (item.isSameOrder)
                                      _miniBadge(
                                        'Cùng đơn này',
                                        const Color(0xFF0F766E),
                                        const Color(0xFFF0FDFA),
                                      ),
                                  ],
                                ),
                                if ((item.title ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    item.title!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                ],
                                if (period.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    period,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: ColorUtil.spanishGray,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _formatVnd(item.displayAmount),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: isPending
                                      ? const Color(0xFFB45309)
                                      : const Color(0xFF15803D),
                                ),
                              ),
                              const SizedBox(height: 4),
                              _miniBadge(
                                item.statusLabel.isNotEmpty
                                    ? item.statusLabel
                                    : (isPending ? 'Cần thu' : 'Chờ duyệt'),
                                isPending
                                    ? const Color(0xFFB45309)
                                    : const Color(0xFF15803D),
                                isPending
                                    ? const Color(0xFFFEF3C7)
                                    : const Color(0xFFDCFCE7),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );

  if (selected != null && context.mounted) {
    await Navigator.pushNamed(
      context,
      Routes.ktvCollectionDetailScreen,
      arguments: {
        'billType': selected.billType,
        'id': selected.id,
        'code': selected.code,
      },
    );
    onReturned?.call();
  }
}

/// Điểm chạm 1: Badge nổi bật trên danh sách công việc thuê
class TaskKtvCollectionBadge extends StatelessWidget {
  final TaskKtvCollections? collections;

  const TaskKtvCollectionBadge({super.key, required this.collections});

  @override
  Widget build(BuildContext context) {
    final data = collections;
    if (data == null || !data.hasPending) {
      return const SizedBox.shrink();
    }

    final countPrefix = data.pendingCount > 1
        ? '${data.pendingCount} phiếu • '
        : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFDBA74)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.payments_rounded,
            size: 16,
            color: Color(0xFFEA580C),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Thu hộ: $countPrefix${_formatVnd(data.pendingAmount)}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFFC2410C),
              ),
            ),
          ),
          const Icon(
            Icons.arrow_forward_ios_rounded,
            size: 12,
            color: Color(0xFFEA580C),
          ),
        ],
      ),
    );
  }
}

/// Điểm chạm 2: Card thu tiền hộ trong Chi tiết công việc thuê
class TaskKtvCollectionDetailCard extends StatelessWidget {
  final TaskKtvCollections? collections;
  final VoidCallback? onReload;

  const TaskKtvCollectionDetailCard({
    super.key,
    required this.collections,
    this.onReload,
  });

  @override
  Widget build(BuildContext context) {
    final data = collections;
    if (data == null || !data.hasAny) {
      return const SizedBox.shrink();
    }

    if (data.hasPending) {
      final firstItem = data.pendingItems.isNotEmpty
          ? data.pendingItems.first
          : (data.items.isNotEmpty ? data.items.first : null);
      final singleSubText = data.pendingCount == 1 && firstItem != null
          ? [
              firstItem.code,
              if (_formatPeriodText(firstItem).isNotEmpty)
                _formatPeriodText(firstItem),
            ].join(' • ')
          : '${data.pendingCount} phiếu thu hộ cần thu của khách hàng này';

      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFB923C), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFEA580C).withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEDD5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Color(0xFFEA580C),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cần thu tiền hộ',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF9A3412),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        singleSubText,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFC2410C),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _formatVnd(data.pendingAmount),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFDC2626),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => openTaskKtvCollectionFlow(
                  context,
                  data,
                  onlyPending: true,
                  onReturned: onReload,
                ),
                icon: const Icon(
                  Icons.payments_outlined,
                  size: 18,
                  color: Colors.white,
                ),
                label: Text(
                  data.pendingCount > 1
                      ? 'Chọn & Thu tiền ngay (${data.pendingCount} phiếu)'
                      : 'Thu tiền ngay',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEA580C),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Đã thu hộ (chờ duyệt hoặc hoàn thành)
    final statusTitle = data.hasWaitingApprove
        ? 'Đã thu hộ • Chờ kế toán duyệt (${data.waitingApproveCount} phiếu)'
        : 'Đã thu hộ hoàn thành';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF86EFAC)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: Color(0xFF16A34A),
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              statusTitle,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF166534),
              ),
            ),
          ),
          if (data.items.isNotEmpty)
            TextButton(
              onPressed: () => openTaskKtvCollectionFlow(
                context,
                data,
                onlyPending: false,
                onReturned: onReload,
              ),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF15803D),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text(
                'Xem phiếu',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
              ),
            ),
        ],
      ),
    );
  }
}

/// Điểm chạm 3: Banner nhắc nhẹ trong màn hình Tạo hóa đơn thuê
class TaskKtvCollectionReminderBanner extends StatelessWidget {
  final TaskKtvCollections? collections;

  const TaskKtvCollectionReminderBanner({
    super.key,
    required this.collections,
  });

  @override
  Widget build(BuildContext context) {
    final data = collections;
    if (data == null || !data.hasPending) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.notifications_active_outlined,
            color: Color(0xFFD97706),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF92400E),
                  height: 1.35,
                ),
                children: [
                  const TextSpan(text: 'Khách hàng có '),
                  TextSpan(
                    text:
                        '${data.pendingCount} phiếu thu hộ (${_formatVnd(data.pendingAmount)})',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const TextSpan(
                    text:
                        '. Sau khi bấm HOÀN THÀNH VSBD, hệ thống sẽ nhắc bạn thu tiền.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Điểm chạm 4: BottomSheet nhắc thu tiền ngay sau khi hoàn thành hóa đơn VSBD
Future<bool> showPostCompleteKtvCollectionPrompt(
  BuildContext context, {
  required String customerName,
  required TaskKtvCollections collections,
}) async {
  final displayCustomer = customerName.trim().isNotEmpty
      ? customerName.trim()
      : 'khách hàng này';

  final shouldCollect = await showModalBottomSheet<bool>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF16A34A),
                size: 36,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Đã hoàn thành công việc!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: ColorUtil.raisinBlack,
              ),
            ),
            const SizedBox(height: 8),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF475569),
                  height: 1.4,
                ),
                children: [
                  TextSpan(text: 'Khách hàng '),
                  TextSpan(
                    text: displayCustomer,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: ColorUtil.raisinBlack,
                    ),
                  ),
                  TextSpan(
                    text:
                        ' còn ${collections.pendingCount} phiếu thu hộ cần thu với tổng số tiền ',
                  ),
                  TextSpan(
                    text: _formatVnd(collections.pendingAmount),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(sheetContext, true),
                icon: const Icon(
                  Icons.payments_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                label: const Text(
                  'Thu tiền hộ ngay',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEA580C),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(sheetContext, false),
                style: TextButton.styleFrom(
                  foregroundColor: ColorUtil.graniteGray,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                child: const Text(
                  'Để sau',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  return shouldCollect == true;
}

Widget _miniBadge(String label, Color textColor, Color bgColor) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
    ),
  );
}
