import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_format_money_vietnam/flutter_format_money_vietnam.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:socbay/config/app_config.dart';
import 'package:socbay/data/model/debt_model.dart';
import 'package:socbay/services/debt_management_service.dart';
import 'package:socbay/utils/color_util.dart';

final NumberFormat _vndInputFormat = NumberFormat('#,###', 'vi_VN');

String _formatVndInput(num value) {
  if (value <= 0) return '';
  return _vndInputFormat.format(value.round());
}

class _VndThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    final parsed = int.tryParse(digitsOnly);
    if (parsed == null) return oldValue;
    final formatted = _vndInputFormat.format(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

String _resolveDebtProofUrl(String rawUrl) {
  final trimmed = rawUrl.trim();
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  final cleaned = trimmed.replaceFirst(RegExp(r'^/+'), '');
  return '$protocol${AppConfig.instance.apiHost}/$cleaned';
}

void _openProofImagesViewer(
  BuildContext context,
  List<String> images,
  int initialIndex,
) {
  final resolved = images.map(_resolveDebtProofUrl).toList();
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
                          child: CircularProgressIndicator(color: Colors.white),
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

void showApproveDebtSheet(
  BuildContext context, {
  required String code,
  required double remainingAmount,
  List<String> existingProofImages = const [],
  required void Function(String notes) onConfirm,
}) {
  final notesController = TextEditingController();

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return Container(
        margin: const EdgeInsets.all(12),
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
              ),
              const Text(
                'Duyệt công nợ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ColorUtil.raisinBlack,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Phiếu $code • ${remainingAmount.round().toVND()}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: ColorUtil.bangladeshGreen,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Ảnh chứng từ (${existingProofImages.length})',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ColorUtil.raisinBlack,
                ),
              ),
              const SizedBox(height: 8),
              if (existingProofImages.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.image_not_supported_outlined,
                        size: 18,
                        color: ColorUtil.spanishGray,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Chưa có ảnh chứng từ đính kèm',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: ColorUtil.spanishGray,
                        ),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  height: 112,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: existingProofImages.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final url = _resolveDebtProofUrl(
                        existingProofImages[index],
                      );
                      return GestureDetector(
                        onTap: () => _openProofImagesViewer(
                          sheetContext,
                          existingProofImages,
                          index,
                        ),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                url,
                                width: 112,
                                height: 112,
                                fit: BoxFit.cover,
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Container(
                                        width: 112,
                                        height: 112,
                                        color: const Color(0xFFF1F5F9),
                                        child: const Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: ColorUtil.bangladeshGreen,
                                          ),
                                        ),
                                      );
                                    },
                                errorBuilder: (_, _, _) => Container(
                                  width: 112,
                                  height: 112,
                                  color: const Color(0xFFF1F5F9),
                                  child: const Icon(
                                    Icons.broken_image_outlined,
                                    color: ColorUtil.spanishGray,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 6,
                              right: 6,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.zoom_in_rounded,
                                  size: 15,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 16),
              TextField(
                controller: notesController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Ghi chú duyệt (tùy chọn)',
                  hintText: 'Nhập ghi chú xác nhận...',
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  onConfirm(notesController.text.trim());
                },
                icon: const Icon(
                  Icons.check_circle_outline_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                label: const Text(
                  'Xác nhận duyệt',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColorUtil.bangladeshGreen,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

void showSupplementPaymentSheet(
  BuildContext context, {
  required String code,
  required double remainingAmount,
  required void Function(
    double amount,
    int method,
    bool approveImmediately,
    String notes,
    List<File> proofImages,
  )
  onConfirm,
}) {
  final amountController = TextEditingController(
    text: remainingAmount > 0 ? _formatVndInput(remainingAmount) : '',
  );
  final notesController = TextEditingController();
  int selectedMethod = 1; // 1: Chuyển khoản, 0: Tiền mặt
  bool approveImmediately = true;
  final List<File> selectedFiles = [];
  final picker = ImagePicker();
  String? amountError;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          Future<void> pickGallery() async {
            final remain = 5 - selectedFiles.length;
            if (remain <= 0) return;
            final picked = await picker.pickMultiImage(imageQuality: 80);
            if (picked.isNotEmpty) {
              setSheetState(() {
                selectedFiles.addAll(
                  picked.take(remain).map((x) => File(x.path)),
                );
              });
            }
          }

          Future<void> pickCamera() async {
            if (selectedFiles.length >= 5) return;
            final picked = await picker.pickImage(
              source: ImageSource.camera,
              imageQuality: 80,
            );
            if (picked != null) {
              setSheetState(() {
                selectedFiles.add(File(picked.path));
              });
            }
          }

          return Container(
            margin: const EdgeInsets.all(12),
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 12,
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(100),
                      ),
                    ),
                  ),
                  const Text(
                    'Bổ sung thanh toán',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: ColorUtil.raisinBlack,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Phiếu $code • Còn lại: ${remainingAmount.round().toVND()}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _VndThousandsFormatter(),
                    ],
                    onChanged: (_) {
                      if (amountError != null) {
                        setSheetState(() => amountError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Số tiền thanh toán (VNĐ)',
                      hintText: 'Nhập số tiền...',
                      errorText: amountError,
                      suffixText: 'đ',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Phương thức thanh toán',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: ColorUtil.graniteGray,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _methodChip(
                          label: 'Chuyển khoản',
                          icon: Icons.account_balance_outlined,
                          selected: selectedMethod == 1,
                          onTap: () => setSheetState(() => selectedMethod = 1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _methodChip(
                          label: 'Tiền mặt',
                          icon: Icons.payments_outlined,
                          selected: selectedMethod == 0,
                          onTap: () => setSheetState(() => selectedMethod = 0),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeThumbColor: ColorUtil.bangladeshGreen,
                      title: const Text(
                        'Xác nhận thanh toán ngay',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: ColorUtil.raisinBlack,
                        ),
                      ),
                      subtitle: Text(
                        approveImmediately
                            ? 'Ghi nhận đã thanh toán ngay lập tức'
                            : 'Chuyển sang trạng thái Chờ xác nhận',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: ColorUtil.spanishGray,
                        ),
                      ),
                      value: approveImmediately,
                      onChanged: (val) =>
                          setSheetState(() => approveImmediately = val),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Ghi chú (tùy chọn)',
                      hintText: 'Nhập ghi chú thanh toán...',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Ảnh chứng từ (${selectedFiles.length}/5 - tùy chọn)',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: ColorUtil.graniteGray,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: selectedFiles.length >= 5
                              ? null
                              : pickGallery,
                          icon: const Icon(
                            Icons.photo_library_outlined,
                            size: 18,
                          ),
                          label: const Text('Thư viện'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF2563EB),
                            side: const BorderSide(color: Color(0xFF2563EB)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: selectedFiles.length >= 5
                              ? null
                              : pickCamera,
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: const Text('Chụp ảnh'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: ColorUtil.bangladeshGreen,
                            side: const BorderSide(
                              color: ColorUtil.bangladeshGreen,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (selectedFiles.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _buildSelectedImagesRow(
                      selectedFiles,
                      onRemove: (idx) {
                        setSheetState(() => selectedFiles.removeAt(idx));
                      },
                    ),
                  ],
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () {
                      final rawAmount = amountController.text.replaceAll(
                        RegExp(r'[^0-9]'),
                        '',
                      );
                      final parsed = double.tryParse(rawAmount);
                      if (parsed == null || parsed <= 0) {
                        setSheetState(() {
                          amountError = 'Vui lòng nhập số tiền lớn hơn 0';
                        });
                        return;
                      }
                      if (remainingAmount > 0 && parsed > remainingAmount) {
                        setSheetState(() {
                          amountError =
                              'Không được vượt quá số tiền còn lại (${remainingAmount.round().toVND()})';
                        });
                        return;
                      }
                      Navigator.pop(sheetContext);
                      onConfirm(
                        parsed,
                        selectedMethod,
                        approveImmediately,
                        notesController.text.trim(),
                        List<File>.from(selectedFiles),
                      );
                    },
                    icon: const Icon(
                      Icons.payments_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    label: const Text(
                      'Xác nhận bổ sung thanh toán',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _methodChip({
  required String label,
  required IconData icon,
  required bool selected,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
          width: selected ? 1.4 : 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 17,
            color: selected ? const Color(0xFF2563EB) : ColorUtil.graniteGray,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              color: selected ? const Color(0xFF1D4ED8) : ColorUtil.raisinBlack,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _buildSelectedImagesRow(
  List<File> files, {
  required void Function(int index) onRemove,
}) {
  return SizedBox(
    height: 82,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: files.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (context, index) {
        return Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(
                files[index],
                width: 82,
                height: 82,
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: GestureDetector(
                onTap: () => onRemove(index),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

void showAssignCollectorSheet(
  BuildContext context, {
  required String code,
  DebtPerson? currentCollector,
  required void Function(int? collectorKtvId, String notes) onConfirm,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _AssignCollectorSheetContent(
      code: code,
      currentCollector: currentCollector,
      onConfirm: (ktvId, notes) {
        Navigator.pop(sheetContext);
        onConfirm(ktvId, notes);
      },
    ),
  );
}

class _AssignCollectorSheetContent extends StatefulWidget {
  final String code;
  final DebtPerson? currentCollector;
  final void Function(int? collectorKtvId, String notes) onConfirm;

  const _AssignCollectorSheetContent({
    required this.code,
    this.currentCollector,
    required this.onConfirm,
  });

  @override
  State<_AssignCollectorSheetContent> createState() =>
      _AssignCollectorSheetContentState();
}

class _AssignCollectorSheetContentState
    extends State<_AssignCollectorSheetContent> {
  final DebtManagementService _service = const DebtManagementService();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  List<DebtPerson> _allKtvs = [];
  bool _isLoading = true;
  String? _error;
  int? _selectedKtvId;

  @override
  void initState() {
    super.initState();
    _selectedKtvId = widget.currentCollector?.id;
    _loadKtvs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadKtvs({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await _service.fetchKtvList(forceRefresh: forceRefresh);
      if (!mounted) return;
      setState(() {
        _allKtvs = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  List<DebtPerson> get _filteredKtvs {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _allKtvs;
    return _allKtvs.where((ktv) {
      final name = (ktv.name ?? '').toLowerCase();
      final phone = (ktv.phone ?? '').toLowerCase();
      return name.contains(query) || phone.contains(query);
    }).toList();
  }

  bool get _hasCurrentCollector =>
      widget.currentCollector != null &&
      ((widget.currentCollector!.id ?? 0) > 0 ||
          (widget.currentCollector!.name ?? '').isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredKtvs;

    return Container(
      margin: const EdgeInsets.all(12),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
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
              width: 44,
              height: 5,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(100),
              ),
            ),
          ),
          Text(
            _hasCurrentCollector ? 'Đổi KTV thu hộ' : 'Gán KTV thu hộ',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: ColorUtil.raisinBlack,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Phiếu ${widget.code}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0369A1),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Tìm KTV theo tên hoặc SĐT...',
              hintStyle: const TextStyle(
                color: ColorUtil.spanishGray,
                fontSize: 13,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: ColorUtil.spanishGray,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: ColorUtil.spanishGray,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.34,
              minHeight: 120,
            ),
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: ColorUtil.bangladeshGreen,
                    ),
                  )
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: ColorUtil.red,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => _loadKtvs(forceRefresh: true),
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  )
                : filtered.isEmpty
                ? const Center(
                    child: Text(
                      'Không tìm thấy KTV phù hợp',
                      style: TextStyle(
                        color: ColorUtil.spanishGray,
                        fontSize: 13,
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final ktv = filtered[index];
                      final isSelected = ktv.id == _selectedKtvId;
                      final isCurrent =
                          widget.currentCollector?.id != null &&
                          ktv.id == widget.currentCollector!.id;

                      return InkWell(
                        onTap: () => setState(() => _selectedKtvId = ktv.id),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFEFF6FF)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFFE2E8F0),
                              width: isSelected ? 1.4 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSelected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                size: 20,
                                color: isSelected
                                    ? const Color(0xFF2563EB)
                                    : ColorUtil.spanishGray,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            ktv.name ?? 'KTV #${ktv.id}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: ColorUtil.raisinBlack,
                                            ),
                                          ),
                                        ),
                                        if (isCurrent) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFDCFCE7),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: const Text(
                                              'Đang gán',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF15803D),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    if ((ktv.phone ?? '').isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        ktv.phone!,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: ColorUtil.spanishGray,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Ghi chú (tùy chọn)',
              hintText: 'Nhập ghi chú gán KTV...',
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: (_selectedKtvId == null || _selectedKtvId! <= 0)
                ? null
                : () => widget.onConfirm(
                    _selectedKtvId,
                    _notesController.text.trim(),
                  ),
            icon: const Icon(
              Icons.person_add_alt_1_rounded,
              color: Colors.white,
              size: 18,
            ),
            label: const Text(
              'Xác nhận gán',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0369A1),
              disabledBackgroundColor: Colors.grey.shade300,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          if (_hasCurrentCollector) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () =>
                  widget.onConfirm(null, _notesController.text.trim()),
              icon: const Icon(Icons.person_remove_outlined, size: 18),
              label: const Text(
                'Gỡ KTV thu hộ',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: ColorUtil.red,
                side: const BorderSide(color: ColorUtil.red),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
