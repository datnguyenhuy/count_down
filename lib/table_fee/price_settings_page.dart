import 'package:flutter/material.dart';

import 'models.dart';
import 'money_input.dart';
import 'table_fee_store.dart';

class PriceSettingsPage extends StatefulWidget {
  const PriceSettingsPage({super.key});

  @override
  State<PriceSettingsPage> createState() => _PriceSettingsPageState();
}

class _PriceSettingsPageState extends State<PriceSettingsPage> {
  final _store = TableFeeStore.instance;
  late FeeSettings _s = _store.settings;
  late final _defaultPrice = TextEditingController(
    text: thousandsText(_s.defaultPrice),
  );

  @override
  void dispose() {
    _defaultPrice.dispose();
    super.dispose();
  }

  void _save() {
    final price = parseThousands(_defaultPrice.text) ?? _s.defaultPrice;
    _store.saveSettings(_s.copyWith(defaultPrice: price));
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã lưu bảng giá. Áp dụng cho các lần chơi mới.'),
      ),
    );
  }

  Future<TimeOfDay?> _pickTime(int minute, String help) {
    return showTimePicker(
      context: context,
      helpText: help,
      initialTime: TimeOfDay(hour: minute ~/ 60 % 24, minute: minute % 60),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
  }

  Future<void> _editSlot([int? index]) async {
    final old = index == null ? null : _s.slots[index];
    var start = old?.start ?? 17 * 60;
    var end = old?.end ?? 23 * 60;
    final price = TextEditingController(
      text: thousandsText(old?.price ?? (_s.defaultPrice + 10000)),
    );
    final result = await showDialog<PriceSlot>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          Widget timeButton(
            String label,
            int value,
            ValueChanged<int> onPicked,
          ) => Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () async {
                final t = await _pickTime(value, label);
                if (t != null) setLocal(() => onPicked(t.hour * 60 + t.minute));
              },
              child: Column(
                children: [
                  Text(label, style: const TextStyle(fontSize: 12)),
                  Text(
                    formatMinuteOfDay(value),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          );
          return AlertDialog(
            title: Text(index == null ? 'Thêm khung giờ' : 'Sửa khung giờ'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    timeButton('Từ', start, (v) => start = v),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text('→'),
                    ),
                    timeButton('Đến', end, (v) => end = v),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  start == end
                      ? 'Giờ bắt đầu = giờ kết thúc: áp dụng cả ngày'
                      : end < start
                      ? 'Khung giờ qua nửa đêm'
                      : '',
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
                ),
                const SizedBox(height: 12),
                ThousandsField(
                  controller: price,
                  label: 'Giá mỗi giờ',
                  suffix: 'k / giờ',
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Huỷ'),
              ),
              FilledButton(
                onPressed: () {
                  final p = parseThousands(price.text);
                  if (p == null) return;
                  Navigator.pop(
                    ctx,
                    PriceSlot(start: start, end: end, price: p),
                  );
                },
                child: const Text('Lưu'),
              ),
            ],
          );
        },
      ),
    );
    if (result == null) return;
    final slots = [..._s.slots];
    if (index == null) {
      slots.add(result);
    } else {
      slots[index] = result;
    }
    setState(() => _s = _s.copyWith(slots: slots));
  }

  Future<void> _editMenuItem([int? index]) async {
    final old = index == null ? null : _s.menu[index];
    final name = TextEditingController(text: old?.name ?? '');
    final price = TextEditingController(text: thousandsText(old?.price ?? 0));
    final result = await showDialog<MenuItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(index == null ? 'Thêm món' : 'Sửa món'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Tên món',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            ThousandsField(controller: price, label: 'Giá'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () {
              final p = parseThousands(price.text);
              if (name.text.trim().isEmpty || p == null) return;
              Navigator.pop(ctx, MenuItem(name.text.trim(), p));
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (result == null) return;
    final menu = [..._s.menu];
    if (index == null) {
      menu.add(result);
    } else {
      menu[index] = result;
    }
    setState(() => _s = _s.copyWith(menu: menu));
  }

  /// Cảnh báo các khung giờ chồng nhau (khung đứng trước được ưu tiên).
  String? get _overlapWarning {
    for (var i = 0; i < _s.slots.length; i++) {
      for (var j = i + 1; j < _s.slots.length; j++) {
        final a = _s.slots[i], b = _s.slots[j];
        for (var m = 0; m < 1440; m += 5) {
          if (a.containsSecondOfDay(m * 60) && b.containsSecondOfDay(m * 60)) {
            return 'Khung ${a.label} và ${b.label} bị chồng nhau. Khung ở trên được ưu tiên.';
          }
        }
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final warning = _overlapWarning;
    return Scaffold(
      appBar: AppBar(title: const Text('Bảng giá')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          ThousandsField(
            controller: _defaultPrice,
            label: 'Giá thường mỗi giờ',
            suffix: 'k / giờ',
          ),
          const SizedBox(height: 4),
          const Text(
            'Áp dụng cho thời gian không nằm trong khung giờ nào bên dưới.',
            style: TextStyle(fontSize: 12, color: Colors.white60),
          ),
          _Header(
            'Khung giờ có giá riêng',
            action: TextButton.icon(
              onPressed: () => _editSlot(),
              icon: const Icon(Icons.add),
              label: const Text('Thêm'),
            ),
          ),
          if (_s.slots.isEmpty)
            const Text(
              'Chưa có khung giờ. Ví dụ: 17:00 – 23:00 giá 60k/giờ, 23:00 – 06:00 giá 70k/giờ.',
              style: TextStyle(color: Colors.white60),
            ),
          for (var i = 0; i < _s.slots.length; i++)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(
                  _s.slots[i].label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${formatVnd(_s.slots[i].price)} / giờ'),
                onTap: () => _editSlot(i),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => setState(
                    () => _s = _s.copyWith(slots: [..._s.slots]..removeAt(i)),
                  ),
                ),
              ),
            ),
          if (warning != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                warning,
                style: const TextStyle(color: Color(0xFFFFB300)),
              ),
            ),
          const _Header('Làm tròn thời gian chơi'),
          _chips<int>(
            values: const [0, 5, 10, 15, 30, 60],
            selected: _s.roundMinutes,
            label: (v) => v == 0 ? 'Theo phút thực tế' : 'Lên $v phút',
            onSelected: (v) =>
                setState(() => _s = _s.copyWith(roundMinutes: v)),
          ),
          const _Header('Tính tối thiểu'),
          _chips<int>(
            values: const [0, 15, 30, 60],
            selected: _s.minimumMinutes,
            label: (v) => v == 0 ? 'Không' : (v == 60 ? '1 giờ' : '$v phút'),
            onSelected: (v) =>
                setState(() => _s = _s.copyWith(minimumMinutes: v)),
          ),
          const _Header('Làm tròn tổng tiền'),
          _chips<int>(
            values: const [0, 1000, 5000, 10000],
            selected: _s.roundAmount,
            label: (v) => v == 0 ? 'Không' : 'Lên ${formatVnd(v)}',
            onSelected: (v) => setState(() => _s = _s.copyWith(roundAmount: v)),
          ),
          _Header(
            'Menu phụ phí (chọn nhanh)',
            action: TextButton.icon(
              onPressed: () => _editMenuItem(),
              icon: const Icon(Icons.add),
              label: const Text('Thêm'),
            ),
          ),
          for (var i = 0; i < _s.menu.length; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.local_drink_outlined, color: scheme.primary),
              title: Text(_s.menu[i].name),
              subtitle: Text(formatVnd(_s.menu[i].price)),
              onTap: () => _editMenuItem(i),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => setState(
                  () => _s = _s.copyWith(menu: [..._s.menu]..removeAt(i)),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text(
                'Lưu bảng giá',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chips<T>({
    required List<T> values,
    required T selected,
    required String Function(T) label,
    required ValueChanged<T> onSelected,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final v in values)
          ChoiceChip(
            showCheckmark: false,
            label: Text(label(v)),
            selected: v == selected,
            onSelected: (_) => onSelected(v),
          ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text, {this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
