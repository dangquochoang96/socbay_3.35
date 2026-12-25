import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_format_money_vietnam/flutter_format_money_vietnam.dart';
import 'package:intl/intl.dart';
import 'package:socbay/blocs/staff/debt/debt_detail_bloc.dart';
import 'package:socbay/config/app_config.dart';
import 'package:socbay/data/model/debt_model.dart';
import 'package:socbay/screens/staff/debt/debt_action_sheets.dart';
import 'package:socbay/utils/color_util.dart';
import 'package:socbay/widgets/my_app_bar.dart';
import 'package:url_launcher/url_launcher.dart';

class DebtDetailScreen extends StatefulWidget {
  final String billType;
  final int id;
  final String? code;

  const DebtDetailScreen({
    super.key,
    required this.billType,
    required this.id,
    this.code,
  });

  @override
  State<DebtDetailScreen> createState() => _DebtDetailScreenState();
}

class _DebtDetailScreenState extends State<DebtDetailScreen> {
  late DebtDetailBloc _bloc;

  @override
  void initState() {
    super.initState();
    _bloc = BlocProvider.of<DebtDetailBloc>(context);
    _bloc.add(DebtDetailLoadEvent(billType: widget.billType, id: widget.id));
  }

  void _copyText(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép $label'),
        backgroundColor: ColorUtil.bangladeshGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _callPhone(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'\s+'), '');
    if (cleaned.isEmpty) return;
    try {
      await launchUrl(Uri.parse('tel:$cleaned'));
    } catch (_) {}
  }

  void _openFullScreenImages(List<String> images, int initialIndex) {
    final resolved = images.map(_resolveImageUrl).toList();
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (dialogContext) {
        final pageController = PageController(initialPage: initialIndex);
        int currentIndex = initialIndex;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(dialogContext),
                ),
                title: Text(
                  '${currentIndex + 1} / ${resolved.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                ),
                centerTitle: true,
              ),
              body: PageView.builder(
                controller: pageController,
                itemCount: resolved.length,
                onPageChanged: (index) =>
                    setDialogState(() => currentIndex = index),
                itemBuilder: (context, index) {
                  return Center(
                    child: InteractiveViewer(
                      minScale: 0.8,
                      maxScale: 4.0,
                      child: Image.network(
                        resolved[index],
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          );
                        },
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white54,
                          size: 64,
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.code ?? '').isNotEmpty
        ? 'Công nợ ${widget.code}'
        : 'Chi tiết công nợ';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: MyAppBar(title: title),
      body: BlocConsumer<DebtDetailBloc, DebtDetailState>(
        listener: (context, state) {
          if (state is DebtDetailLoaded) {
            if (state.successMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.successMessage!),
                  backgroundColor: ColorUtil.bangladeshGreen,
                ),
              );
            } else if (state.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.errorMessage!),
                  backgroundColor: ColorUtil.red,
                ),
              );
            }
          }
        },
        builder: (context, state) {
          if (state is DebtDetailLoading || state is DebtDetailInitial) {
            return const Center(
              child: CircularProgressIndicator(
                color: ColorUtil.bangladeshGreen,
              ),
            );
          }

          if (state is DebtDetailError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: ColorUtil.red,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: ColorUtil.raisinBlack,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        _bloc.add(
                          DebtDetailLoadEvent(
                            billType: widget.billType,
                            id: widget.id,
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorUtil.bangladeshGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Thử lại',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is DebtDetailLoaded) {
            final detail = state.detail;
            return Stack(
              children: [
                RefreshIndicator(
                  color: ColorUtil.bangladeshGreen,
                  onRefresh: () async {
                    _bloc.add(
                      DebtDetailLoadEvent(
                        billType: widget.billType,
                        id: widget.id,
                        silent: true,
                      ),
                    );
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeaderCard(detail),
                        const SizedBox(height: 12),
                        if (_hasTransferInfo(detail)) ...[
                          _buildTransferAndQrCard(detail),
                          const SizedBox(height: 12),
                        ],
                        if (detail.customer != null ||
                            detail.sale != null ||
                            detail.collectorKtv != null ||
                            detail.canShowAssignCollector ||
                            detail.batch != null) ...[
                          _buildPeopleCard(detail),
                          const SizedBox(height: 12),
                        ],
                        if (detail.items.isNotEmpty) ...[
                          _buildSubItemsCard(detail),
                          const SizedBox(height: 12),
                        ],
                        if (detail.isPayment && detail.order != null) ...[
                          _buildOrderInfoCard(detail.order!),
                          const SizedBox(height: 12),
                        ],
                        if (detail.proofImages.isNotEmpty) ...[
                          _buildProofImagesCard(detail.proofImages),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ),
                if (state.isSubmitting)
                  Container(
                    color: Colors.black.withValues(alpha: 0.35),
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
              ],
            );
          }

          return const SizedBox.shrink();
        },
      ),
      bottomNavigationBar: BlocBuilder<DebtDetailBloc, DebtDetailState>(
        builder: (context, state) {
          if (state is! DebtDetailLoaded) return const SizedBox.shrink();
          final detail = state.detail;
          if (!detail.canApprove && !detail.canSupplementPayment) {
            return const SizedBox.shrink();
          }
          final amountForAction = detail.remainingAmount > 0
              ? detail.remainingAmount
              : detail.amount;

          return SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                children: [
                  if (detail.canSupplementPayment)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: state.isSubmitting
                            ? null
                            : () {
                                showSupplementPaymentSheet(
                                  context,
                                  code: detail.code,
                                  remainingAmount: amountForAction,
                                  onConfirm:
                                      (
                                        amount,
                                        method,
                                        approveNow,
                                        notes,
                                        files,
                                      ) {
                                        _bloc.add(
                                          DebtDetailSupplementPaymentEvent(
                                            amount: amount,
                                            method: method,
                                            approveImmediately: approveNow,
                                            notes: notes,
                                            proofImages: files,
                                          ),
                                        );
                                      },
                                );
                              },
                        icon: const Icon(Icons.add_card_rounded, size: 18),
                        label: const Text(
                          'Bổ sung thanh toán',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF2563EB),
                          side: const BorderSide(color: Color(0xFF2563EB)),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  if (detail.canSupplementPayment && detail.canApprove)
                    const SizedBox(width: 10),
                  if (detail.canApprove)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: state.isSubmitting
                            ? null
                            : () {
                                showApproveDebtSheet(
                                  context,
                                  code: detail.code,
                                  remainingAmount: amountForAction,
                                  existingProofImages: detail.proofImages,
                                  onConfirm: (notes) {
                                    _bloc.add(
                                      DebtDetailApproveEvent(notes: notes),
                                    );
                                  },
                                );
                              },
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        label: const Text(
                          'Duyệt công nợ',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ColorUtil.bangladeshGreen,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  bool _hasTransferInfo(DebtDetail detail) {
    return (detail.qrUrl ?? '').isNotEmpty ||
        (detail.transferContent ?? '').isNotEmpty ||
        (detail.bankAccount?.hasAnyInfo ?? false);
  }

  Widget _buildHeaderCard(DebtDetail detail) {
    final periodText = _formatPeriod(detail.periodStart, detail.periodEnd);

    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  detail.code,
                  style: const TextStyle(
                    color: ColorUtil.raisinBlack,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(detail.statusKey, detail.statusLabel),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (detail.isBatch)
                _buildTag(
                  'Phiếu tổng (${detail.paymentCount} phiếu)',
                  const Color(0xFF6D28D9),
                  const Color(0xFFF5F3FF),
                )
              else
                _buildTag(
                  'Phiếu lẻ',
                  const Color(0xFF0369A1),
                  const Color(0xFFF0F9FF),
                ),
              if ((detail.orderCategoryLabel ?? '').isNotEmpty)
                _buildTag(
                  detail.orderCategoryLabel!,
                  detail.isRentOrder
                      ? const Color(0xFF0F766E)
                      : const Color(0xFF1D4ED8),
                  detail.isRentOrder
                      ? const Color(0xFFF0FDFA)
                      : const Color(0xFFEFF6FF),
                ),
              if (detail.isDepositReceipt)
                _buildTag(
                  'Đặt cọc',
                  const Color(0xFFB45309),
                  const Color(0xFFFEF3C7),
                ),
              if (detail.isRentPayment &&
                  (detail.orderCategoryLabel ?? '').isEmpty)
                _buildTag(
                  'Tiền thuê máy',
                  const Color(0xFF0F766E),
                  const Color(0xFFF0FDFA),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            detail.title,
            style: const TextStyle(
              color: Color(0xFF334155),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (detail.isLockedInBatch) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F3FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFDDD6FE)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: Color(0xFF6D28D9),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Phiếu này đang nằm trong phiếu tổng (batch), vui lòng thao tác trên phiếu tổng.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF5B21B6)),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildAmountCol('Tổng tiền', _formatMoney(detail.amount)),
                _buildAmountCol(
                  'Đã trả',
                  _formatMoney(detail.paidAmount),
                  color: const Color(0xFF16A34A),
                ),
                _buildAmountCol(
                  'Còn lại',
                  _formatMoney(detail.remainingAmount),
                  color: detail.remainingAmount > 0
                      ? const Color(0xFFDC2626)
                      : Colors.grey,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if ((detail.methodLabel ?? '').isNotEmpty)
            _buildInfoRow('Phương thức', detail.methodLabel!),
          if (detail.orderId != null)
            _buildInfoRow('Mã đơn hàng', '#${detail.orderId}'),
          if (detail.shouldShowBillingPeriod && periodText.isNotEmpty)
            _buildInfoRow(
              'Kỳ thanh toán',
              detail.billingCycle != null
                  ? '$periodText (${detail.billingCycle} tháng)'
                  : periodText,
            ),
          if ((detail.createdAt ?? '').isNotEmpty)
            _buildInfoRow('Ngày tạo', _formatDateTime(detail.createdAt)),
          if ((detail.verifiedAt ?? '').isNotEmpty)
            _buildInfoRow(
              'Ngày xác nhận',
              detail.verifiedBy?.name != null
                  ? '${_formatDateTime(detail.verifiedAt)} (${detail.verifiedBy!.name})'
                  : _formatDateTime(detail.verifiedAt),
            ),
          if ((detail.notes ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Text(
                'Ghi chú: ${detail.notes}',
                style: const TextStyle(
                  color: Color(0xFF92400E),
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTransferAndQrCard(DebtDetail detail) {
    final bank = detail.bankAccount;
    final hasQr = (detail.qrUrl ?? '').isNotEmpty;

    return _buildSectionCard(
      title: 'Thông tin chuyển khoản & VietQR',
      icon: Icons.qr_code_2_rounded,
      iconColor: const Color(0xFF2563EB),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasQr) ...[
            Center(
              child: GestureDetector(
                onTap: () => _openFullScreenImages([detail.qrUrl!], 0),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Image.network(
                    _resolveImageUrl(detail.qrUrl!),
                    height: 210,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox(
                      height: 100,
                      child: Center(
                        child: Text(
                          'Không tải được ảnh mã QR',
                          style: TextStyle(color: ColorUtil.spanishGray),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (bank != null && bank.hasAnyInfo) ...[
            if ((bank.rawText ?? '').isNotEmpty)
              _buildCopyableRow('Tài khoản nhận', bank.rawText!),
            if ((bank.bankName ?? '').isNotEmpty)
              _buildInfoRow('Ngân hàng', bank.bankName!),
            if ((bank.accountNumber ?? '').isNotEmpty)
              _buildCopyableRow('Số tài khoản', bank.accountNumber!),
            if ((bank.accountName ?? '').isNotEmpty)
              _buildInfoRow('Chủ tài khoản', bank.accountName!),
            if ((bank.branch ?? '').isNotEmpty)
              _buildInfoRow('Chi nhánh', bank.branch!),
          ],
          if ((detail.transferContent ?? '').isNotEmpty)
            _buildCopyableRow('Nội dung CK', detail.transferContent!),
        ],
      ),
    );
  }

  Widget _buildPeopleCard(DebtDetail detail) {
    return _buildSectionCard(
      title: 'Khách hàng, Sale & KTV thu hộ',
      icon: Icons.people_outline_rounded,
      iconColor: ColorUtil.bangladeshGreen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (detail.customer != null) ...[
            if ((detail.customer!.name ?? '').isNotEmpty)
              _buildInfoRow('Khách hàng', detail.customer!.name!),
            if ((detail.customer!.phone ?? '').isNotEmpty)
              _buildPhoneRow('SĐT khách', detail.customer!.phone!),
            if ((detail.customer!.address ?? '').isNotEmpty)
              _buildInfoRow('Địa chỉ', detail.customer!.address!),
          ],
          if (detail.sale != null) ...[
            if (detail.customer != null)
              const Divider(color: Color(0xFFF1F5F9), height: 18),
            if ((detail.sale!.name ?? '').isNotEmpty)
              _buildInfoRow('Sale phụ trách', detail.sale!.name!),
            if ((detail.sale!.phone ?? '').isNotEmpty)
              _buildPhoneRow('SĐT Sale', detail.sale!.phone!),
          ],
          if (detail.customer != null || detail.sale != null)
            const Divider(color: Color(0xFFF1F5F9), height: 18),
          if (detail.hasCollectorKtv) ...[
            if ((detail.collectorKtv!.name ?? '').isNotEmpty)
              _buildInfoRow('KTV thu hộ', detail.collectorKtv!.name!),
            if ((detail.collectorKtv!.phone ?? '').isNotEmpty)
              _buildPhoneRow('SĐT KTV', detail.collectorKtv!.phone!),
            if (detail.ktvCollectionMethodLabel.isNotEmpty)
              _buildInfoRow(
                'Hình thức KTV thu',
                detail.ktvCollectionMethodLabel,
              ),
            if ((detail.ktvCollectedAt ?? '').isNotEmpty)
              _buildInfoRow(
                'Thời gian KTV thu',
                _formatDateTime(detail.ktvCollectedAt),
              ),
          ] else
            _buildInfoRow('KTV thu hộ', 'Chưa gán KTV thu hộ'),
          if (detail.canShowAssignCollector) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  showAssignCollectorSheet(
                    context,
                    code: detail.code,
                    currentCollector: detail.collectorKtv,
                    onConfirm: (ktvId, notes) {
                      _bloc.add(
                        DebtDetailAssignCollectorEvent(
                          collectorKtvId: ktvId,
                          notes: notes,
                        ),
                      );
                    },
                  );
                },
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 17),
                label: Text(
                  detail.hasCollectorKtv
                      ? 'Đổi / Gỡ KTV thu hộ'
                      : 'Gán KTV thu hộ',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0369A1),
                  side: const BorderSide(color: Color(0xFF0369A1)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
          if (detail.batch != null) ...[
            const Divider(color: Color(0xFFF1F5F9), height: 18),
            _buildInfoRow(
              'Thuộc phiếu tổng',
              detail.batch!.batchCode ?? '#${detail.batch!.id ?? ''}',
            ),
            if (detail.batch!.totalAmount > 0)
              _buildInfoRow(
                'Tổng tiền phiếu tổng',
                _formatMoney(detail.batch!.totalAmount),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildSubItemsCard(DebtDetail detail) {
    final title = detail.isBatch
        ? 'Danh sách phiếu thu con (${detail.items.length})'
        : 'Chi tiết kỳ thu (${detail.items.length})';

    return _buildSectionCard(
      title: title,
      icon: Icons.list_alt_rounded,
      iconColor: const Color(0xFF7C3AED),
      child: Column(
        children: [
          for (int i = 0; i < detail.items.length; i++) ...[
            if (i > 0) const Divider(color: Color(0xFFF1F5F9), height: 20),
            _buildSubItemRow(detail.items[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildSubItemRow(DebtSubItem sub) {
    final periodText = _formatPeriod(sub.periodStart, sub.periodEnd);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                (sub.invoiceCode ?? '').isNotEmpty
                    ? sub.invoiceCode!
                    : 'Phiếu #${sub.orderPaymentId ?? '-'}',
                style: const TextStyle(
                  color: ColorUtil.raisinBlack,
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            _buildStatusBadge(sub.statusKey, sub.statusLabel),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            if (sub.orderId != null)
              _buildTag(
                'Đơn #${sub.orderId}',
                const Color(0xFF475569),
                const Color(0xFFF1F5F9),
              ),
            if ((sub.orderCategoryLabel ?? '').isNotEmpty)
              _buildTag(
                sub.orderCategoryLabel!,
                sub.orderCategory == 'rent'
                    ? const Color(0xFF0F766E)
                    : const Color(0xFF1D4ED8),
                sub.orderCategory == 'rent'
                    ? const Color(0xFFF0FDFA)
                    : const Color(0xFFEFF6FF),
              ),
            if (sub.isDeposit)
              _buildTag(
                'Đặt cọc',
                const Color(0xFFB45309),
                const Color(0xFFFEF3C7),
              ),
            if (sub.isRentPayment && sub.shouldShowBillingPeriod)
              _buildTag(
                sub.billingCycle != null
                    ? 'Thuê ${sub.billingCycle} tháng'
                    : 'Tiền thuê',
                const Color(0xFF0F766E),
                const Color(0xFFF0FDFA),
              ),
          ],
        ),
        if (sub.shouldShowBillingPeriod && periodText.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Kỳ: $periodText',
            style: const TextStyle(color: ColorUtil.graniteGray, fontSize: 12),
          ),
        ],
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildAmountCol('Số tiền', _formatMoney(sub.amount), small: true),
            if (sub.allocatedAmount > 0)
              _buildAmountCol(
                'Phân bổ',
                _formatMoney(sub.allocatedAmount),
                color: const Color(0xFF2563EB),
                small: true,
              ),
            _buildAmountCol(
              'Đã trả',
              _formatMoney(sub.paidAmount),
              color: const Color(0xFF16A34A),
              small: true,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOrderInfoCard(DebtOrderInfo order) {
    return _buildSectionCard(
      title: 'Thông tin đơn hàng${order.id != null ? ' #${order.id}' : ''}',
      icon: Icons.shopping_bag_outlined,
      iconColor: const Color(0xFFD97706),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (order.price > 0)
            _buildInfoRow('Giá trị đơn hàng', _formatMoney(order.price)),
          if ((order.createdAt ?? '').isNotEmpty)
            _buildInfoRow('Ngày tạo đơn', _formatDateTime(order.createdAt)),
          if (order.products.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Sản phẩm / Dịch vụ',
              style: TextStyle(
                color: ColorUtil.raisinBlack,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < order.products.length; i++) ...[
              if (i > 0) const Divider(color: Color(0xFFF1F5F9), height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.products[i].productName,
                          style: const TextStyle(
                            color: ColorUtil.raisinBlack,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Số lượng: ${order.products[i].quantity}',
                          style: const TextStyle(
                            color: ColorUtil.spanishGray,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatMoney(order.products[i].price),
                    style: const TextStyle(
                      color: ColorUtil.raisinBlack,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildProofImagesCard(List<String> images) {
    return _buildSectionCard(
      title: 'Ảnh chứng từ (${images.length})',
      icon: Icons.image_outlined,
      iconColor: const Color(0xFF0284C7),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: images.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1,
        ),
        itemBuilder: (context, index) {
          final url = _resolveImageUrl(images[index]);
          return GestureDetector(
            onTap: () => _openFullScreenImages(images, index),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: const Color(0xFFF1F5F9),
                  child: const Icon(
                    Icons.broken_image_outlined,
                    color: ColorUtil.spanishGray,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionCard({
    String? title,
    IconData? icon,
    Color? iconColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 18,
                    color: iconColor ?? ColorUtil.bangladeshGreen,
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: ColorUtil.raisinBlack,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(color: Color(0xFFF1F5F9), height: 1),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 124,
            child: Text(
              label,
              style: const TextStyle(
                color: ColorUtil.spanishGray,
                fontSize: 12.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: ColorUtil.raisinBlack,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneRow(String label, String phone) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 124,
            child: Text(
              label,
              style: const TextStyle(
                color: ColorUtil.spanishGray,
                fontSize: 12.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              phone,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: ColorUtil.raisinBlack,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: () => _callPhone(phone),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.call_rounded,
                size: 15,
                color: Color(0xFF16A34A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCopyableRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 124,
            child: Text(
              label,
              style: const TextStyle(
                color: ColorUtil.spanishGray,
                fontSize: 12.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: ColorUtil.raisinBlack,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: () => _copyText(label.toLowerCase(), value),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.copy_rounded,
                size: 15,
                color: Color(0xFF2563EB),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountCol(
    String label,
    String value, {
    Color? color,
    bool small = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: ColorUtil.spanishGray, fontSize: 11),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: color ?? ColorUtil.raisinBlack,
            fontSize: small ? 12.5 : 13.5,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildTag(String label, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String statusKey, String statusLabel) {
    final colors = _statusColors(statusKey);
    final label = statusLabel.isNotEmpty
        ? statusLabel
        : _fallbackStatusLabel(statusKey);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.$2,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colors.$1,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  (Color, Color) _statusColors(String statusKey) {
    switch (statusKey) {
      case 'paid':
        return (const Color(0xFF15803D), const Color(0xFFDCFCE7));
      case 'pending':
        return (const Color(0xFFB45309), const Color(0xFFFEF3C7));
      case 'partial':
        return (const Color(0xFF1D4ED8), const Color(0xFFDBEAFE));
      case 'cancelled':
        return (const Color(0xFF475569), const Color(0xFFE2E8F0));
      case 'unpaid':
      default:
        return (const Color(0xFFB91C1C), const Color(0xFFFEE2E2));
    }
  }

  String _fallbackStatusLabel(String statusKey) {
    switch (statusKey) {
      case 'paid':
        return 'Đã thanh toán';
      case 'pending':
        return 'Chờ xác nhận';
      case 'partial':
        return 'Thanh toán một phần';
      case 'cancelled':
        return 'Đã hủy';
      case 'unpaid':
      default:
        return 'Chưa thanh toán';
    }
  }

  String _resolveImageUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final cleaned = trimmed.replaceFirst(RegExp(r'^/+'), '');
    return '$protocol${AppConfig.instance.apiHost}/$cleaned';
  }

  String _formatMoney(double value) => value.round().toVND();

  String _formatDateOnly(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return DateFormat('dd/MM/yyyy').format(parsed);
  }

  String _formatDateTime(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return DateFormat('dd/MM/yyyy HH:mm').format(parsed);
  }

  String _formatPeriod(String? start, String? end) {
    final s = _formatDateOnly(start);
    final e = _formatDateOnly(end);
    if (s.isNotEmpty && e.isNotEmpty) return '$s → $e';
    if (s.isNotEmpty) return s;
    if (e.isNotEmpty) return e;
    return '';
  }
}
