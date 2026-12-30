import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:socbay/utils/color_util.dart';

class LastReplaceDateFilterBar extends StatelessWidget {
  final String? sortOrder; // 'desc', 'asc', or null
  final ValueChanged<String?> onSortOrderChanged;
  final VoidCallback onClearAll;

  const LastReplaceDateFilterBar({
    super.key,
    required this.sortOrder,
    required this.onSortOrderChanged,
    required this.onClearAll,
  });

  bool get _hasActiveFilter => sortOrder != null && sortOrder!.isNotEmpty;

  static String? formatLastReplaceDateDisplay(String? raw) {
    if (raw == null || raw.trim().isEmpty || raw.contains('-0001')) {
      return null;
    }
    final text = raw.trim();
    final parsed =
        DateTime.tryParse(text) ?? DateFormat('dd/MM/yyyy').tryParse(text);
    if (parsed == null) return null;
    return DateFormat('dd/MM/yyyy').format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          const Icon(
            Icons.sort_rounded,
            size: 16,
            color: ColorUtil.spanishGray,
          ),
          const SizedBox(width: 6),
          const Text(
            'Ngày thay lõi: ',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: ColorUtil.raisinBlack,
            ),
          ),
          const SizedBox(width: 4),
          _buildSortChip(
            label: 'Gần nhất',
            selected: sortOrder == 'asc',
            onTap: () => onSortOrderChanged(sortOrder == 'asc' ? null : 'asc'),
          ),
          const SizedBox(width: 8),
          _buildSortChip(
            label: 'Muộn nhất',
            selected: sortOrder == 'desc',
            onTap: () =>
                onSortOrderChanged(sortOrder == 'desc' ? null : 'desc'),
          ),
          const Spacer(),
          if (_hasActiveFilter)
            InkWell(
              onTap: onClearAll,
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.filter_alt_off_outlined,
                      size: 15,
                      color: ColorUtil.red,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Xóa lọc',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: ColorUtil.red,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSortChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? ColorUtil.bangladeshGreen : Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? ColorUtil.bangladeshGreen
                  : const Color(0xFFE2E8F0),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : ColorUtil.raisinBlack,
            ),
          ),
        ),
      ),
    );
  }
}
