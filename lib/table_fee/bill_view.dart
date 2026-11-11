import 'package:flutter/material.dart';

import 'models.dart';
import 'money_input.dart';
import 'table_fee_store.dart';

const accent = Color(0xFF4ADE80);
const warn = Color(0xFFFFB300);
const danger = Color(0xFFF87171);

/// Chi tiết hoá đơn: tiền giờ, phụ phí, giảm giá, chia tiền, tổng.
/// Dùng chung cho phiên đang chơi và hoá đơn đã kết thúc.
class BillView extends StatelessWidget {
  const BillView({super.key, required this.session, required this.now});

  final PlaySession session;
  final DateTime now;

  TableFeeStore get _store => TableFeeStore.instance;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final r = s.compute(now);
    final p = s.pricing;
    final rules = [
      if (p.roundMinutes > 0) 'làm tròn lên ${p.roundMinutes} phút',
      if (p.minimumMinutes > 0) 'tối thiểu ${p.minimumMinutes} phút',
      if (p.roundAmount > 0) 'làm tròn tiền lên ${formatVnd(p.roundAmount)}',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section(
          title: 'Tiền giờ',
          trailing: Text(
            formatVnd(r.timeCost),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          children: [
            _row('Thời gian chơi', formatHm(r.playedSeconds)),
            if (r.pausedSeconds > 0)
              _row('Tạm dừng (không tính)', formatHm(r.pausedSeconds)),
            if (r.billedSeconds != r.playedSeconds)
              _row('Thời gian tính tiền', formatHm(r.billedSeconds)),
            if (r.lines.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  'Chưa có thời gian chơi',
                  style: TextStyle(color: Colors.white60),
                ),
              ),
            for (final l in r.lines)
              _row(
                '${l.label}\n${formatHm(l.seconds)} × ${formatVnd(l.price)}/giờ',
                formatVnd(l.amount.round()),
              ),
            if (rules.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Quy tắc: ${rules.join(', ')}',
                  style: const TextStyle(fontSize: 12, color: Colors.white54),
                ),
              ),
          ],
        ),
        _Section(
          title: 'Phụ phí',
          trailing: TextButton.icon(
            onPressed: () => showAddExtraSheet(context, s),
            icon: const Icon(Icons.add),
            label: const Text('Thêm'),
          ),
          children: [
            if (s.extras.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  'Nước, đồ ăn… bấm "Thêm"',
                  style: TextStyle(color: Colors.white60),
                ),
              ),
            for (final e in s.extras)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            formatVnd(e.price),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        e.qty == 1
                            ? Icons.delete_outline
                            : Icons.remove_circle_outline,
                      ),
                      onPressed: () => _store.setExtraQty(s, e, e.qty - 1),
                    ),
                    SizedBox(
                      width: 28,
                      child: Text(
                        '${e.qty}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: () => _store.setExtraQty(s, e, e.qty + 1),
                    ),
                    SizedBox(
                      width: 84,
                      child: Text(
                        formatVnd(e.amount),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              ),
            if (s.extras.isNotEmpty)
              _row('Cộng phụ phí', formatVnd(r.extrasCost), bold: true),
          ],
        ),
        _Section(
          children: [
            InkWell(
              onTap: () async {
                final v = await promptMoney(
                  context,
                  title: 'Giảm giá',
                  initial: s.discount,
                  quick: const [0, 5000, 10000, 20000, 50000],
                );
                if (v != null) _store.update(s, (x) => x.discount = v);
              },
              child: _row(
                'Giảm giá',
                s.discount > 0 ? '-${formatVnd(s.discount)}' : 'Chạm để nhập',
                valueColor: s.discount > 0 ? warn : Colors.white54,
              ),
            ),
            const Divider(),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'TỔNG',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  formatVnd(r.total),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Expanded(child: Text('Chia tiền')),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: s.people > 1
                      ? () => _store.update(s, (x) => x.people--)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '${s.people} người',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: s.people < 30
                      ? () => _store.update(s, (x) => x.people++)
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            if (s.people > 1)
              _row(
                'Mỗi người trả',
                formatVnd(r.perPerson),
                bold: true,
                valueColor: accent,
              ),
          ],
        ),
      ],
    );
  }

  Widget _row(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: const TextStyle(height: 1.3))),
          const SizedBox(width: 12),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({this.title, this.trailing, required this.children});

  final String? title;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null)
              SizedBox(
                height: 44,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title!,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
              ),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Bảng chọn thêm phụ phí: chọn nhanh từ menu hoặc nhập món khác.
Future<void> showAddExtraSheet(BuildContext context, PlaySession session) {
  final store = TableFeeStore.instance;
  final name = TextEditingController();
  final price = TextEditingController();
  var qty = 1;
  var saveToMenu = false;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) {
        final added = {
          for (final e in session.extras) '${e.name}|${e.price}': e.qty,
        };
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            16 + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Thêm phụ phí',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Chạm vào món để thêm 1 phần',
                  style: TextStyle(color: Colors.white60),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in store.settings.menu)
                      ActionChip(
                        avatar: added.containsKey('${m.name}|${m.price}')
                            ? CircleAvatar(
                                backgroundColor: accent,
                                child: Text(
                                  '${added['${m.name}|${m.price}']}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.black,
                                  ),
                                ),
                              )
                            : null,
                        label: Text('${m.name} · ${formatVnd(m.price)}'),
                        onPressed: () {
                          store.addExtra(session, m.name, m.price, 1);
                          setLocal(() {});
                        },
                      ),
                  ],
                ),
                const Divider(height: 32),
                const Text(
                  'Món khác',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Tên (nước, đồ ăn…)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ThousandsField(
                        controller: price,
                        label: 'Đơn giá',
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: qty > 1 ? () => setLocal(() => qty--) : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        '$qty',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setLocal(() => qty++),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Lưu vào menu để lần sau chọn nhanh'),
                  value: saveToMenu,
                  onChanged: (v) => setLocal(() => saveToMenu = v ?? false),
                ),
                FilledButton.icon(
                  onPressed: () {
                    final p = parseThousands(price.text);
                    if (name.text.trim().isEmpty || p == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Nhập tên và đơn giá')),
                      );
                      return;
                    }
                    store.addExtra(session, name.text.trim(), p, qty);
                    if (saveToMenu) {
                      store.saveSettings(
                        store.settings.copyWith(
                          menu: [
                            ...store.settings.menu,
                            MenuItem(name.text.trim(), p),
                          ],
                        ),
                      );
                    }
                    Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Thêm món này'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Xong'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
