import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'bill_view.dart';
import 'models.dart';
import 'price_settings_page.dart';
import 'table_fee_store.dart';

class TableFeePage extends StatefulWidget {
  const TableFeePage({super.key});

  @override
  State<TableFeePage> createState() => _TableFeePageState();
}

class _TableFeePageState extends State<TableFeePage> {
  final _store = TableFeeStore.instance;
  final _tableName = TextEditingController();
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _store.load().then((_) {
      if (mounted && _tableName.text.isEmpty) {
        _tableName.text = _store.lastTableName;
      }
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _store.active != null) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _tableName.dispose();
    super.dispose();
  }

  void _openPricing() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const PriceSettingsPage()));

  void _start() {
    FocusScope.of(context).unfocus();
    _store.start(_tableName.text.trim());
    HapticFeedback.mediumImpact();
    setState(() => _now = DateTime.now());
  }

  Future<void> _finish(PlaySession s) async {
    final total = s.compute(DateTime.now()).total;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kết thúc chơi?'),
        content: Text(
          'Tổng tạm tính: ${formatVnd(total)}\nSau khi kết thúc vẫn có thể thêm phụ phí, giảm giá.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Chơi tiếp'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kết thúc'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    _store.finish(s);
    HapticFeedback.heavyImpact();
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => SessionDetailPage(session: s)));
  }

  /// Sửa giờ bắt đầu khi quên bấm "Bắt đầu chơi".
  Future<void> _editStart(PlaySession s) async {
    final t = await showTimePicker(
      context: context,
      helpText: 'Giờ bắt đầu chơi',
      initialTime: TimeOfDay.fromDateTime(s.start),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return;
    final now = DateTime.now();
    var start = DateTime(now.year, now.month, now.day, t.hour, t.minute);
    // Giờ chọn sau thời điểm hiện tại nghĩa là bắt đầu từ hôm qua.
    if (start.isAfter(now)) start = start.subtract(const Duration(days: 1));
    _store.update(s, (x) => x.start = start);
  }

  Future<void> _renameTable(PlaySession s) async {
    final ctrl = TextEditingController(text: s.table);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tên bàn'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Ví dụ: Bàn 5',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (name != null) _store.update(s, (x) => x.table = name);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final active = _store.active;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Tính tiền bàn'),
            actions: [
              if (active != null)
                PopupMenuButton<String>(
                  onSelected: (v) {
                    switch (v) {
                      case 'copy':
                        Clipboard.setData(
                          ClipboardData(text: billText(active, DateTime.now())),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Đã sao chép hoá đơn tạm tính'),
                          ),
                        );
                      case 'pricing':
                        _store.applyCurrentPricing(active);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Đã áp dụng bảng giá hiện tại'),
                          ),
                        );
                      case 'cancel':
                        _confirmCancel(active);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'copy',
                      child: ListTile(
                        leading: Icon(Icons.copy),
                        title: Text('Sao chép tạm tính'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'pricing',
                      child: ListTile(
                        leading: Icon(Icons.sync),
                        title: Text('Áp dụng bảng giá mới nhất'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'cancel',
                      child: ListTile(
                        leading: Icon(Icons.close, color: danger),
                        title: Text('Huỷ lần chơi này'),
                      ),
                    ),
                  ],
                ),
              IconButton(
                tooltip: 'Bảng giá',
                icon: const Icon(Icons.price_change_outlined),
                onPressed: _openPricing,
              ),
            ],
          ),
          body: !_store.loaded
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  children: active != null ? _activeView(active) : _idleView(),
                ),
        );
      },
    );
  }

  Future<void> _confirmCancel(PlaySession s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Huỷ lần chơi này?'),
        content: const Text(
          'Lần chơi sẽ bị xoá và không lưu vào lịch sử (dùng khi bấm bắt đầu nhầm).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Không'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Huỷ lần chơi'),
          ),
        ],
      ),
    );
    if (ok == true) _store.delete(s);
  }

  List<Widget> _idleView() {
    final settings = _store.settings;
    final now = DateTime.now();
    final slot = settings.slotAt(now);
    return [
      if (!settings.configured)
        Card(
          color: const Color(0x33FFB300),
          child: ListTile(
            leading: const Icon(Icons.info_outline, color: warn),
            title: const Text('Chưa thiết lập bảng giá'),
            subtitle: Text(
              'Đang dùng giá mặc định ${formatVnd(settings.defaultPrice)}/giờ. Chạm để nhập giá theo khung giờ.',
            ),
            onTap: _openPricing,
          ),
        ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.table_restaurant_outlined,
                size: 56,
                color: Colors.white54,
              ),
              const SizedBox(height: 8),
              Text(
                'Giá lúc này: ${formatVnd(settings.priceAt(now))}/giờ',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                slot == null ? 'Giá thường' : 'Khung ${slot.label}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _tableName,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Tên bàn (không bắt buộc)',
                  hintText: 'Ví dụ: Bàn 5',
                  prefixIcon: Icon(Icons.edit_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 64,
                child: FilledButton.icon(
                  onPressed: _start,
                  icon: const Icon(Icons.play_arrow_rounded, size: 32),
                  label: const Text(
                    'Bắt đầu chơi',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      _historyHeader(),
      ..._historyList(),
    ];
  }

  Widget _historyHeader() => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(
      'Lịch sử',
      style: TextStyle(
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );

  List<Widget> _historyList() {
    final history = _store.history;
    if (history.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'Chưa có lần chơi nào',
            style: TextStyle(color: Colors.white60),
          ),
        ),
      ];
    }
    return [
      for (final s in history.take(50))
        Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: Text(
              s.displayName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${formatDayClock(s.start)} → ${formatClock(s.end!)} • ${formatHm(s.compute(s.end!).playedSeconds)}',
            ),
            trailing: Text(
              formatVnd(s.compute(s.end!).total),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SessionDetailPage(session: s)),
            ),
          ),
        ),
    ];
  }

  List<Widget> _activeView(PlaySession s) {
    final r = s.compute(_now);
    final paused = s.isPaused;
    final currentPrice = s.pricing.priceAt(_now);
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _renameTable(s),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              s.displayName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.edit,
                            size: 16,
                            color: Colors.white54,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    backgroundColor: paused
                        ? warn.withValues(alpha: 0.2)
                        : accent.withValues(alpha: 0.2),
                    label: Text(
                      paused ? 'Tạm dừng' : 'Đang chơi',
                      style: TextStyle(
                        color: paused ? warn : accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: () => _editStart(s),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Bắt đầu lúc ${formatDayClock(s.start)}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.edit, size: 14, color: Colors.white54),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                child: Text(
                  formatHms(r.playedSeconds),
                  style: TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w700,
                    color: paused ? Colors.white54 : Colors.white,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Text(
                'Giá hiện tại ${formatVnd(currentPrice)}/giờ',
                style: const TextStyle(color: Colors.white60),
              ),
              const SizedBox(height: 12),
              const Text(
                'TẠM TÍNH',
                style: TextStyle(letterSpacing: 1.5, color: Colors.white70),
              ),
              FittedBox(
                child: Text(
                  formatVnd(r.total),
                  style: const TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              if (s.people > 1)
                Text(
                  '${formatVnd(r.perPerson)} / người',
                  style: const TextStyle(color: Colors.white70),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            paused ? _store.resume(s) : _store.pause(s),
                        icon: Icon(
                          paused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                        ),
                        label: Text(
                          paused ? 'Tiếp tục' : 'Tạm dừng',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: FilledButton.icon(
                        onPressed: () => _finish(s),
                        icon: const Icon(Icons.stop_rounded),
                        label: const Text(
                          'Kết thúc',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: danger,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      BillView(session: s, now: _now),
    ];
  }
}

/// Hoá đơn của một lần chơi đã kết thúc.
class SessionDetailPage extends StatelessWidget {
  const SessionDetailPage({super.key, required this.session});

  final PlaySession session;

  @override
  Widget build(BuildContext context) {
    final store = TableFeeStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final s = session;
        if (s.isActive) {
          // Đã mở lại để chơi tiếp: quay về màn hình chính.
          return const Scaffold(body: SizedBox.shrink());
        }
        return Scaffold(
          appBar: AppBar(
            title: Text('Hoá đơn • ${s.displayName}'),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) async {
                  switch (v) {
                    case 'reopen':
                      if (store.active != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Đang có bàn khác chơi, hãy kết thúc bàn đó trước',
                            ),
                          ),
                        );
                        return;
                      }
                      store.reopen(s);
                      Navigator.of(context).pop();
                    case 'delete':
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Xoá hoá đơn?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Huỷ'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Xoá'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true && context.mounted) {
                        store.delete(s);
                        Navigator.of(context).pop();
                      }
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'reopen',
                    child: ListTile(
                      leading: Icon(Icons.play_arrow),
                      title: Text('Chơi tiếp (kết thúc nhầm)'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete_outline, color: danger),
                      title: Text('Xoá hoá đơn'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        '${formatDayClock(s.start)}  →  ${formatDayClock(s.end!)}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        child: Text(
                          formatVnd(s.compute(s.end!).total),
                          style: const TextStyle(
                            fontSize: 44,
                            fontWeight: FontWeight.w800,
                            color: accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: billText(s, s.end!)),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Đã sao chép hoá đơn'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy),
                        label: const Text('Sao chép hoá đơn'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              BillView(session: s, now: s.end!),
            ],
          ),
        );
      },
    );
  }
}
