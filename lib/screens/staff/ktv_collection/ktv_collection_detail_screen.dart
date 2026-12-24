import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:full_screen_image_null_safe/full_screen_image_null_safe.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:socbay/blocs/staff/ktv_collection/ktv_collection_detail_bloc.dart';
import 'package:socbay/blocs/staff/ktv_collection/ktv_collection_detail_event.dart';
import 'package:socbay/blocs/staff/ktv_collection/ktv_collection_detail_state.dart';
import 'package:socbay/data/model/ktv_collection_model.dart';
import 'package:socbay/routes.dart';
import 'package:socbay/utils/color_util.dart';
import 'package:socbay/utils/image_util.dart';
import 'package:socbay/utils/number_format_utils.dart';
import 'package:socbay/widgets/my_app_bar.dart';
import 'package:url_launcher/url_launcher.dart';

class KtvCollectionDetailScreen extends StatefulWidget {
  final String? initialCode;

  const KtvCollectionDetailScreen({super.key, this.initialCode});

  @override
  State<KtvCollectionDetailScreen> createState() =>
      _KtvCollectionDetailScreenState();
}

class _KtvCollectionDetailScreenState extends State<KtvCollectionDetailScreen> {
  late KtvCollectionDetailBloc _bloc;
  bool _hasConfirmed = false;
  String? _confirmedAppStatus;

  @override
  void initState() {
    super.initState();
    _bloc = BlocProvider.of<KtvCollectionDetailBloc>(context);
    _bloc.add(KtvCollectionDetailStartedEvent());
  }

  void _popWithResult() {
    if (_hasConfirmed) {
      Navigator.of(
        context,
      ).pop({'confirmed': true, 'app_status': _confirmedAppStatus});
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _callCustomer(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'\s+'), '');
    if (cleaned.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: cleaned);
    try {
      await launchUrl(uri);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể mở ứng dụng gọi điện.'),
            backgroundColor: ColorUtil.red,
          ),
        );
      }
    }
  }

  void _openWallet() {
    Navigator.pushNamed(context, Routes.ktvWalletScreen);
  }

  void _showQrModal(KtvCollectionDetail detail) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => _KtvQrPaymentDialog(detail: detail),
    );
  }

  void _showConfirmBottomSheet(KtvCollectionDetail detail) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: _bloc,
        child: _KtvCollectionConfirmBottomSheet(detail: detail),
      ),
    );
  }

  String _formatDateTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    try {
      final dt = DateTime.parse(raw).toLocal();
      return DateFormat('dd/MM/yyyy HH:mm').format(dt);
    } catch (_) {
      return raw;
    }
  }

  String _formatDateOnly(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    try {
      final dt = DateTime.parse(raw).toLocal();
      return DateFormat('dd/MM/yyyy').format(dt);
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _popWithResult();
      },
      child: BlocConsumer<KtvCollectionDetailBloc, KtvCollectionDetailState>(
        listener: (context, state) {
          if (state is KtvCollectionConfirmSuccessState) {
            _hasConfirmed = true;
            _confirmedAppStatus = state.result?.appStatus;
            final messenger = ScaffoldMessenger.of(context);
            messenger.clearSnackBars();
            final controller = messenger.showSnackBar(
              SnackBar(
                content: Text(
                  state.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: Colors.white),
                ),
                backgroundColor: ColorUtil.bangladeshGreen,
                behavior: SnackBarBehavior.floating,
                margin: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                duration: const Duration(seconds: 2),
              ),
            );
            Future.delayed(const Duration(seconds: 2), () {
              if (mounted) {
                controller.close();
              }
            });
          }
        },
        builder: (context, state) {
          final detail = _bloc.detail;
          final title = (detail?.code.isNotEmpty ?? false)
              ? detail!.code
              : (widget.initialCode?.isNotEmpty ?? false)
              ? widget.initialCode!
              : 'Chi tiết phiếu thu';

          return Scaffold(
            backgroundColor: const Color(0xFFF6F8FB),
            appBar: MyAppBar(
              title: title,
              centerTitle: true,
              isBackNavigation: true,
              onBack: _popWithResult,
              actionWidgets: [
                IconButton(
                  tooltip: 'Ví KTV',
                  onPressed: _openWallet,
                  icon: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            body: _buildBody(state, detail),
            bottomNavigationBar: (detail != null && detail.canConfirm)
                ? _buildBottomConfirmBar(detail)
                : null,
          );
        },
      ),
    );
  }

  Widget _buildBody(
    KtvCollectionDetailState state,
    KtvCollectionDetail? detail,
  ) {
    if (state is KtvCollectionDetailLoadingState && detail == null) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(ColorUtil.bangladeshGreen),
        ),
      );
    }

    if (state is KtvCollectionDetailFailureState && detail == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                state.statusCode == 403
                    ? Icons.lock_outline
                    : Icons.error_outline,
                size: 56,
                color: ColorUtil.red,
              ),
              const SizedBox(height: 14),
              Text(
                state.message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: ColorUtil.raisinBlack,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  _bloc.add(KtvCollectionDetailRefreshEvent());
                },
                icon: const Icon(Icons.refresh, color: Colors.white, size: 18),
                label: const Text(
                  'Thử lại',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColorUtil.bangladeshGreen,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (detail == null) {
      return const SizedBox.shrink();
    }

    return RefreshIndicator(
      onRefresh: () async {
        _bloc.add(KtvCollectionDetailRefreshEvent());
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeaderCard(detail),
            if (detail.qrUrl.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildQrButtonCard(detail),
            ],
            if (detail.customer != null) ...[
              const SizedBox(height: 12),
              _buildCustomerCard(detail.customer!),
            ],
            if (detail.items.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildItemsCard(detail.items),
            ],
            if (detail.ktvCollectionMethod != null ||
                detail.isWalletCredited) ...[
              const SizedBox(height: 12),
              _buildCollectionResultCard(detail),
            ],
            if (detail.notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildNotesCard(detail.notes),
            ],
            if (detail.proofImages.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildProofImagesCard(detail.proofImages),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(KtvCollectionDetail detail) {
    final statusStyle = _resolveStatusStyle(detail.appStatus);
    final createdText = _formatDateTime(detail.createdAt);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildBillTypeBadge(detail),
              if (!detail.isBatch && detail.isDeposit) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.purple.shade50,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Đặt cọc',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple.shade700,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusStyle.bgColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  detail.appStatusLabel.isNotEmpty
                      ? detail.appStatusLabel
                      : statusStyle.fallbackLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: statusStyle.textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (detail.code.isNotEmpty)
            Text(
              detail.code,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: ColorUtil.primary,
              ),
            ),
          if (detail.title.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              detail.title,
              style: const TextStyle(
                fontSize: 14,
                color: ColorUtil.graniteGray,
              ),
            ),
          ],
          if (createdText.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Ngày tạo: $createdText',
              style: const TextStyle(
                fontSize: 12,
                color: ColorUtil.spanishGray,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ColorUtil.bangladeshGreen.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: ColorUtil.bangladeshGreen.withValues(alpha: 0.25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SỐ TIỀN CẦN THU',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: ColorUtil.bangladeshGreen,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  NumberFormatUtil.parseToVND(detail.collectAmount),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: ColorUtil.bangladeshGreen,
                  ),
                ),
                if (detail.totalAmount != detail.collectAmount ||
                    detail.paidAmount > 0) ...[
                  const SizedBox(height: 8),
                  Divider(
                    color: ColorUtil.bangladeshGreen.withValues(alpha: 0.2),
                    height: 1,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Tổng bill',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: ColorUtil.spanishGray,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                NumberFormatUtil.parseToVND(detail.totalAmount),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: ColorUtil.raisinBlack,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        color: ColorUtil.bangladeshGreen.withValues(alpha: 0.2),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'Đã thanh toán',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: ColorUtil.spanishGray,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                NumberFormatUtil.parseToVND(detail.paidAmount),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: ColorUtil.bangladeshGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillTypeBadge(KtvCollectionDetail detail) {
    if (detail.isBatch) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.indigo.shade50,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.layers_outlined,
              size: 13,
              color: Colors.indigo.shade700,
            ),
            const SizedBox(width: 4),
            Text(
              'Bill tổng (${detail.paymentCount} phiếu)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.indigo.shade700,
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.teal.shade50,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 13,
            color: Colors.teal.shade700,
          ),
          const SizedBox(width: 4),
          Text(
            'Bill lẻ',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.teal.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrButtonCard(KtvCollectionDetail detail) {
    return ElevatedButton.icon(
      onPressed: () => _showQrModal(detail),
      icon: const Icon(Icons.qr_code_2_rounded, color: Colors.white, size: 22),
      label: const Text(
        'Hiện mã QR thanh toán',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF1D4ED8),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
      ),
    );
  }

  Widget _buildCustomerCard(KtvCollectionCustomer customer) {
    return _buildSectionCard(
      title: 'Thông tin khách hàng',
      icon: Icons.person_outline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (customer.name.isNotEmpty)
            Text(
              customer.name,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: ColorUtil.primary,
              ),
            ),
          if (customer.phone.isNotEmpty) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _callCustomer(customer.phone),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.green.shade100),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.phone_in_talk,
                      size: 16,
                      color: ColorUtil.bangladeshGreen,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      customer.phone,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: ColorUtil.bangladeshGreen,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      '(Bấm để gọi)',
                      style: TextStyle(
                        fontSize: 11,
                        color: ColorUtil.graniteGray,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (customer.address.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: ColorUtil.graniteGray,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    customer.address,
                    style: const TextStyle(
                      fontSize: 13,
                      color: ColorUtil.raisinBlack,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemsCard(List<KtvCollectionLineItem> items) {
    return _buildSectionCard(
      title: 'Danh sách kỳ / phiếu (${items.length})',
      icon: Icons.list_alt_outlined,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, _) =>
            Divider(color: Colors.grey.shade200, height: 18),
        itemBuilder: (context, index) {
          final item = items[index];
          final periodStart = _formatDateOnly(item.periodStart);
          final periodEnd = _formatDateOnly(item.periodEnd);
          final periodText = (periodStart.isNotEmpty || periodEnd.isNotEmpty)
              ? '$periodStart - $periodEnd'
              : '';

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.invoiceCode.isNotEmpty
                              ? item.invoiceCode
                              : 'Phiếu #${item.orderPaymentId ?? index + 1}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: ColorUtil.primary,
                          ),
                        ),
                        if (item.isDeposit)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.purple.shade50,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Đặt cọc',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.purple.shade700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    NumberFormatUtil.parseToVND(item.amount),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: ColorUtil.bangladeshGreen,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 12,
                runSpacing: 2,
                children: [
                  if (item.orderId != null)
                    Text(
                      'Mã đơn: #${item.orderId}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: ColorUtil.graniteGray,
                      ),
                    ),
                  if (item.billingCycle.isNotEmpty)
                    Text(
                      'Chu kỳ: ${item.billingCycle}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: ColorUtil.graniteGray,
                      ),
                    ),
                ],
              ),
              if (periodText.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  'Kỳ thanh toán: $periodText',
                  style: const TextStyle(
                    fontSize: 12,
                    color: ColorUtil.spanishGray,
                  ),
                ),
              ],
              if (item.allocatedAmount > 0 &&
                  item.allocatedAmount != item.amount) ...[
                const SizedBox(height: 3),
                Text(
                  'Phân bổ thu: ${NumberFormatUtil.parseToVND(item.allocatedAmount)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ColorUtil.bangladeshGreen,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildCollectionResultCard(KtvCollectionDetail detail) {
    final collectedAtText = _formatDateTime(detail.ktvCollectedAt);

    return _buildSectionCard(
      title: 'Thông tin thu tiền',
      icon: Icons.verified_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (detail.collectionMethodLabel.isNotEmpty)
            _buildKeyValueRow('Phương thức thu', detail.collectionMethodLabel),
          if (collectedAtText.isNotEmpty) ...[
            const SizedBox(height: 6),
            _buildKeyValueRow('Thời gian thu', collectedAtText),
          ],
          if (detail.isWalletCredited) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.shade100),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.account_balance_wallet,
                    size: 18,
                    color: ColorUtil.bangladeshGreen,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Đã cộng tiền trực tiếp vào Ví KTV',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ColorUtil.bangladeshGreen,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _openWallet,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Xem ví',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: ColorUtil.bangladeshGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNotesCard(String notes) {
    return _buildSectionCard(
      title: 'Ghi chú',
      icon: Icons.notes_outlined,
      child: Text(
        notes,
        style: const TextStyle(
          fontSize: 14,
          color: ColorUtil.raisinBlack,
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildProofImagesCard(List<String> proofImages) {
    return _buildSectionCard(
      title: 'Ảnh chứng từ (${proofImages.length})',
      icon: Icons.photo_library_outlined,
      child: SizedBox(
        height: 92,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: proofImages.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (context, index) {
            final imgUrl = ImageUtil.getUrlFromStoragePath(proofImages[index]);
            return Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: FullScreenWidget(
                  disposeLevel: DisposeLevel.Medium,
                  child: Hero(
                    tag:
                        'collection_proof_${_bloc.billType}_${_bloc.billId}_$index',
                    child: ImageUtil.loadNetWorkImage(
                      url: imgUrl,
                      width: 92,
                      height: 92,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: ColorUtil.bangladeshGreen),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: ColorUtil.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildKeyValueRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: ColorUtil.graniteGray),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: ColorUtil.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomConfirmBar(KtvCollectionDetail detail) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          onPressed: () => _showConfirmBottomSheet(detail),
          icon: const Icon(
            Icons.check_circle_outline,
            color: Colors.white,
            size: 20,
          ),
          label: const Text(
            'Xác nhận đã thu tiền',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: ColorUtil.bangladeshGreen,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }

  _DetailStatusStyle _resolveStatusStyle(String appStatus) {
    switch (appStatus) {
      case 'pending_collect':
        return _DetailStatusStyle(
          bgColor: Colors.orange.shade50,
          textColor: Colors.orange.shade800,
          fallbackLabel: 'Cần thu',
        );
      case 'waiting_approve':
        return _DetailStatusStyle(
          bgColor: Colors.blue.shade50,
          textColor: Colors.blue.shade800,
          fallbackLabel: 'Chờ duyệt',
        );
      case 'completed':
        return _DetailStatusStyle(
          bgColor: Colors.green.shade50,
          textColor: ColorUtil.bangladeshGreen,
          fallbackLabel: 'Hoàn tất',
        );
      default:
        return _DetailStatusStyle(
          bgColor: Colors.grey.shade100,
          textColor: ColorUtil.graniteGray,
          fallbackLabel: appStatus,
        );
    }
  }
}

class _DetailStatusStyle {
  final Color bgColor;
  final Color textColor;
  final String fallbackLabel;

  const _DetailStatusStyle({
    required this.bgColor,
    required this.textColor,
    required this.fallbackLabel,
  });
}

class _KtvQrPaymentDialog extends StatelessWidget {
  final KtvCollectionDetail detail;

  const _KtvQrPaymentDialog({required this.detail});

  void _copyText(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép $label'),
        backgroundColor: ColorUtil.bangladeshGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final amountNumeric = detail.collectAmount.round().toString();
    final formattedAmount = NumberFormatUtil.parseToVND(detail.collectAmount);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.qr_code_2_rounded,
                  color: Color(0xFF1D4ED8),
                  size: 24,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Mã QR thanh toán VietQR',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: ColorUtil.primary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            if (detail.code.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                detail.code,
                style: const TextStyle(
                  fontSize: 13,
                  color: ColorUtil.graniteGray,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Image.network(
                detail.qrUrl,
                height: 280,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const SizedBox(
                    height: 240,
                    child: Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          ColorUtil.bangladeshGreen,
                        ),
                      ),
                    ),
                  );
                },
                errorBuilder: (_, _, _) => const SizedBox(
                  height: 200,
                  child: Center(
                    child: Text(
                      'Không tải được ảnh mã QR.\nVui lòng kiểm tra kết nối mạng.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: ColorUtil.graniteGray),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildCopyTile(
              context: context,
              label: 'Số tiền cần thu',
              displayValue: formattedAmount,
              copyValue: amountNumeric,
              valueColor: ColorUtil.bangladeshGreen,
            ),
            if (detail.transferContent.isNotEmpty) ...[
              const SizedBox(height: 10),
              _buildCopyTile(
                context: context,
                label: 'Nội dung chuyển khoản',
                displayValue: detail.transferContent,
                copyValue: detail.transferContent,
                valueColor: ColorUtil.primary,
              ),
            ],
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorUtil.bangladeshGreen,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Đóng',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCopyTile({
    required BuildContext context,
    required String label,
    required String displayValue,
    required String copyValue,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F8FB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: ColorUtil.graniteGray,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  displayValue,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: valueColor,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Sao chép',
            onPressed: () => _copyText(context, label.toLowerCase(), copyValue),
            icon: const Icon(
              Icons.copy_rounded,
              size: 20,
              color: ColorUtil.bangladeshGreen,
            ),
          ),
        ],
      ),
    );
  }
}

class _KtvCollectionConfirmBottomSheet extends StatefulWidget {
  final KtvCollectionDetail detail;

  const _KtvCollectionConfirmBottomSheet({required this.detail});

  @override
  State<_KtvCollectionConfirmBottomSheet> createState() =>
      _KtvCollectionConfirmBottomSheetState();
}

class _KtvCollectionConfirmBottomSheetState
    extends State<_KtvCollectionConfirmBottomSheet> {
  static const int _maxImages = 5;
  static const int _maxFileSizeBytes = 10 * 1024 * 1024; // 10MB

  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _notesController = TextEditingController();
  final List<File> _selectedImages = [];

  int _selectedMethod = 0; // 0 = Tiền mặt, 1 = Chuyển khoản
  String? _validationError;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _showPickImageOptions() {
    if (_selectedImages.length >= _maxImages) {
      setState(() {
        _validationError = 'Tối đa chỉ được tải lên $_maxImages ảnh chứng từ.';
      });
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Chọn nguồn ảnh chứng từ',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: ColorUtil.primary,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt,
                    color: ColorUtil.bangladeshGreen,
                  ),
                  title: const Text('Chụp ảnh bằng máy ảnh'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickFromCamera();
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library,
                    color: ColorUtil.bangladeshGreen,
                  ),
                  title: const Text('Chọn từ thư viện ảnh'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickFromGallery();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickFromCamera() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (picked == null) return;
      await _addValidatedFiles([File(picked.path)]);
    } catch (e) {
      if (mounted) {
        setState(() {
          _validationError = 'Không thể chụp ảnh: $e';
        });
      }
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final remaining = _maxImages - _selectedImages.length;
      if (remaining <= 0) return;

      if (remaining == 1) {
        final picked = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 85,
        );
        if (picked != null) {
          await _addValidatedFiles([File(picked.path)]);
        }
      } else {
        final pickedList = await _imagePicker.pickMultiImage(imageQuality: 85);
        if (pickedList.isEmpty) return;
        final limited = pickedList
            .take(remaining)
            .map((e) => File(e.path))
            .toList();
        await _addValidatedFiles(limited);
        if (pickedList.length > remaining && mounted) {
          setState(() {
            _validationError = 'Chỉ giữ lại tối đa $_maxImages ảnh chứng từ.';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _validationError = 'Không thể chọn ảnh: $e';
        });
      }
    }
  }

  Future<void> _addValidatedFiles(List<File> files) async {
    final List<File> validFiles = [];
    String? sizeError;
    for (final file in files) {
      final size = await file.length();
      if (size > _maxFileSizeBytes) {
        sizeError = 'Có ảnh vượt quá dung lượng tối đa 10MB và đã bị bỏ qua.';
      } else {
        validFiles.add(file);
      }
    }

    if (!mounted) return;
    setState(() {
      _selectedImages.addAll(validFiles);
      _validationError = sizeError;
    });
  }

  void _submit() {
    if (_selectedImages.isEmpty) {
      setState(() {
        _validationError =
            'Vui lòng chụp hoặc chọn ít nhất 1 ảnh chứng từ (bắt buộc cho cả Tiền mặt và Chuyển khoản).';
      });
      return;
    }

    setState(() {
      _validationError = null;
    });

    context.read<KtvCollectionDetailBloc>().add(
      KtvCollectionDetailConfirmEvent(
        ktvCollectionMethod: _selectedMethod,
        proofImages: List<File>.from(_selectedImages),
        notes: _notesController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

    return BlocConsumer<KtvCollectionDetailBloc, KtvCollectionDetailState>(
      listener: (context, state) {
        if (state is KtvCollectionConfirmSuccessState) {
          Navigator.of(context).pop();
        } else if (state is KtvCollectionConfirmFailureState) {
          setState(() {
            _validationError = state.message;
          });
        }
      },
      builder: (context, state) {
        final isSubmitting = state is KtvCollectionConfirmSubmittingState;

        return PopScope(
          canPop: !isSubmitting,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + keyboardHeight),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Xác nhận đã thu tiền',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: ColorUtil.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${widget.detail.code} • ${NumberFormatUtil.parseToVND(widget.detail.collectAmount)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ColorUtil.bangladeshGreen,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Phương thức thu tiền
                  const Text(
                    'Phương thức thu tiền *',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: ColorUtil.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildMethodOption(
                    value: 0,
                    title: 'Tiền mặt',
                    icon: Icons.payments_outlined,
                    note:
                        'Phiếu sẽ chuyển sang Hoàn tất ngay và cộng tiền trực tiếp vào Ví KTV.',
                    enabled: !isSubmitting,
                  ),
                  const SizedBox(height: 10),
                  _buildMethodOption(
                    value: 1,
                    title: 'Chuyển vào tài khoản công ty',
                    icon: Icons.account_balance_outlined,
                    note:
                        'Phiếu sẽ chuyển sang Chờ kế toán duyệt. Yêu cầu tải ảnh chứng minh chuyển khoản',
                    enabled: !isSubmitting,
                  ),
                  const SizedBox(height: 18),

                  // Ảnh chứng từ (bắt buộc)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Ảnh chứng từ (bắt buộc, 1–5 ảnh) *',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: ColorUtil.primary,
                        ),
                      ),
                      Text(
                        '${_selectedImages.length}/$_maxImages',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: ColorUtil.graniteGray,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: isSubmitting ? null : _showPickImageOptions,
                        child: Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            border: Border.all(
                              color:
                                  _selectedImages.isEmpty &&
                                      _validationError != null
                                  ? ColorUtil.red
                                  : Colors.grey.shade300,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_a_photo_outlined,
                                color: ColorUtil.bangladeshGreen,
                                size: 26,
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Thêm ảnh',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: ColorUtil.graniteGray,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 82,
                          child: _selectedImages.isEmpty
                              ? Center(
                                  child: Text(
                                    'Chụp ảnh tiền mặt / biên lai / màn hình chuyển khoản',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _selectedImages.length,
                                  itemBuilder: (context, index) {
                                    return Stack(
                                      children: [
                                        Container(
                                          margin: const EdgeInsets.only(
                                            right: 8,
                                            top: 6,
                                          ),
                                          width: 72,
                                          height: 72,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: Colors.grey.shade300,
                                            ),
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            child: Image.file(
                                              _selectedImages[index],
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                        if (!isSubmitting)
                                          Positioned(
                                            top: 0,
                                            right: 2,
                                            child: GestureDetector(
                                              onTap: () {
                                                setState(() {
                                                  _selectedImages.removeAt(
                                                    index,
                                                  );
                                                });
                                              },
                                              child: Container(
                                                decoration: const BoxDecoration(
                                                  color: ColorUtil.red,
                                                  shape: BoxShape.circle,
                                                ),
                                                padding: const EdgeInsets.all(
                                                  3,
                                                ),
                                                child: const Icon(
                                                  Icons.close,
                                                  size: 12,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Ghi chú (tuỳ chọn)
                  TextField(
                    controller: _notesController,
                    enabled: !isSubmitting,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Ghi chú (tuỳ chọn)',
                      hintText: 'Nhập ghi chú nếu có...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  if (_validationError != null &&
                      _validationError!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 18,
                            color: ColorUtil.red,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _validationError!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: ColorUtil.red,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorUtil.bangladeshGreen,
                      disabledBackgroundColor: ColorUtil.bangladeshGreen
                          .withValues(alpha: 0.6),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Text(
                            'XÁC NHẬN ĐÃ THU TIỀN',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMethodOption({
    required int value,
    required String title,
    required IconData icon,
    required String note,
    required bool enabled,
  }) {
    final isSelected = _selectedMethod == value;
    return InkWell(
      onTap: enabled
          ? () {
              setState(() {
                _selectedMethod = value;
              });
            }
          : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? ColorUtil.bangladeshGreen.withValues(alpha: 0.08)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? ColorUtil.bangladeshGreen
                : Colors.grey.shade300,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected
                  ? ColorUtil.bangladeshGreen
                  : ColorUtil.graniteGray,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        icon,
                        size: 16,
                        color: isSelected
                            ? ColorUtil.bangladeshGreen
                            : ColorUtil.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? ColorUtil.bangladeshGreen
                              : ColorUtil.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    note,
                    style: const TextStyle(
                      fontSize: 12,
                      color: ColorUtil.graniteGray,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
