import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models.dart';

/// Chuyển chuỗi nhập theo đơn vị nghìn đồng ("45", "2,5") thành đồng.
int? parseThousands(String text) {
  final t = text.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  final v = double.tryParse(t);
  if (v == null || v < 0) return null;
  return (v * 1000).round();
}

String thousandsText(int vnd) {
  if (vnd == 0) return '';
  final k = vnd / 1000;
  return k == k.roundToDouble() ? '${k.round()}' : '$k'.replaceAll('.', ',');
}

/// Ô nhập tiền theo nghìn đồng, hiển thị luôn số tiền đầy đủ bên dưới.
class ThousandsField extends StatelessWidget {
  const ThousandsField({
    super.key,
    required this.controller,
    required this.label,
    this.autofocus = false,
    this.suffix = 'k',
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final String suffix;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final v = parseThousands(value.text);
        return TextField(
          controller: controller,
          autofocus: autofocus,
          onChanged: onChanged,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          decoration: InputDecoration(
            labelText: label,
            suffixText: suffix,
            helperText: v == null
                ? 'Nhập theo nghìn đồng, ví dụ 45 = 45.000đ'
                : '= ${formatVnd(v)}',
            border: const OutlineInputBorder(),
          ),
        );
      },
    );
  }
}

/// Hộp thoại nhập một số tiền. Trả về số đồng, hoặc null nếu huỷ.
Future<int?> promptMoney(
  BuildContext context, {
  required String title,
  required int initial,
  String label = 'Số tiền',
  List<int> quick = const [],
}) {
  final ctrl = TextEditingController(text: thousandsText(initial));
  return showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ThousandsField(controller: ctrl, label: label, autofocus: true),
          if (quick.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final q in quick)
                  ActionChip(
                    label: Text(q == 0 ? 'Không' : formatVnd(q)),
                    onPressed: () => Navigator.pop(ctx, q),
                  ),
              ],
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Huỷ'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, parseThousands(ctrl.text) ?? 0),
          child: const Text('Lưu'),
        ),
      ],
    ),
  );
}
