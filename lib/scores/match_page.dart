import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../rules/rules_data.dart';
import '../rules/rules_page.dart';
import 'edit_history_page.dart';
import 'match_form_page.dart';
import 'match_store.dart';
import 'models.dart';
import 'step_buttons.dart';
import 'triple_tap.dart';

const _rackColWidth = 60.0;
const _minPlayerColWidth = 104.0;
const _rowHeight = 48.0;

const _positive = Color(0xFF4ADE80);
const _negative = Color(0xFFF87171);
const _edited = Color(0xFFFFB300);

class MatchPage extends StatefulWidget {
  const MatchPage({super.key, required this.match});

  final GameMatch match;

  @override
  State<MatchPage> createState() => _MatchPageState();
}

class _MatchPageState extends State<MatchPage> {
  final _store = MatchStore.instance;
  final _listController = ScrollController();
  final List<TextEditingController> _inputs = [];
  final List<FocusNode> _focus = [];
  bool _showDeleted = false;
  bool _hintShown = false;

  GameMatch get m => widget.match;

  @override
  void initState() {
    super.initState();
    _syncInputs();
  }

  @override
  void dispose() {
    _listController.dispose();
    for (final c in _inputs) {
      c.dispose();
    }
    for (final f in _focus) {
      f.dispose();
    }
    super.dispose();
  }

  /// Đảm bảo số ô nhập bằng số người chơi (khi thêm người chơi giữa trận).
  void _syncInputs() {
    while (_inputs.length < m.players.length) {
      _inputs.add(TextEditingController()..addListener(() => setState(() {})));
      _focus.add(FocusNode());
    }
  }

  // ---------------- Nhập ván mới ----------------

  int? _parse(String text) {
    final t = text.replaceAll(' ', '').replaceAll('+', '');
    if (t.isEmpty) return null;
    return int.tryParse(t);
  }

  /// Chỉ số ô đang trống duy nhất (để tự điền khi chế độ cân bằng bật).
  int? get _autoFillIndex {
    if (!m.zeroSum) return null;
    final empty = [
      for (var i = 0; i < m.players.length; i++)
        if (_inputs[i].text.trim().isEmpty) i,
    ];
    final anyFilled = empty.length < m.players.length;
    return empty.length == 1 && anyFilled ? empty.first : null;
  }

  int get _inputSum {
    var s = 0;
    for (var i = 0; i < m.players.length; i++) {
      s += _parse(_inputs[i].text) ?? 0;
    }
    return s;
  }

  Future<void> _saveRack() async {
    final values = <int>[];
    for (var i = 0; i < m.players.length; i++) {
      final text = _inputs[i].text.trim();
      final v = _parse(text);
      if (text.isNotEmpty && v == null) {
        _toast('Ô của ${m.players[i]} không phải là số');
        _focus[i].requestFocus();
        return;
      }
      values.add(v ?? 0);
    }
    if (_inputs.every((c) => c.text.trim().isEmpty)) {
      _toast('Nhập điểm của ván trước khi lưu');
      _focus.first.requestFocus();
      return;
    }
    final auto = _autoFillIndex;
    if (auto != null) {
      values[auto] = -(_inputSum);
    } else if (m.zeroSum) {
      final sum = values.fold(0, (a, b) => a + b);
      if (sum != 0) {
        final ok = await _confirm(
          'Ván chưa cân bằng',
          'Tổng điểm ván này là ${formatSigned(sum)} (khác 0). Vẫn lưu?',
          confirmText: 'Vẫn lưu',
        );
        if (!ok) return;
      }
    }
    if (!mounted) return;
    _store.addRack(m, values);
    for (final c in _inputs) {
      c.clear();
    }
    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_listController.hasClients) {
        _listController.animateTo(
          _listController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ---------------- Sửa ----------------

  Future<void> _editCell(Rack r, int player) async {
    final valueCtrl = TextEditingController(
      text: formatSigned(r.scoreOf(player)),
    );
    valueCtrl.selection = TextSelection(
      baseOffset: 0,
      extentOffset: valueCtrl.text.length,
    );
    final reasonCtrl = TextEditingController();
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final v = _parse(valueCtrl.text);
          final newSum = r.sum - r.scoreOf(player) + (v ?? 0);
          return AlertDialog(
            title: Text('Sửa ván ${r.no} • ${m.players[player]}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Giá trị hiện tại: ${formatSigned(r.scoreOf(player))}'),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _dialogStep(Icons.remove, () {
                      stepController(valueCtrl, -1);
                      setLocal(() {});
                    }),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: valueCtrl,
                        autofocus: true,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                        ),
                        onChanged: (_) => setLocal(() {}),
                        decoration: InputDecoration(
                          labelText: 'Giá trị mới',
                          border: const OutlineInputBorder(),
                          errorText:
                              valueCtrl.text.trim().isNotEmpty && v == null
                              ? 'Không phải số'
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _dialogStep(Icons.add, () {
                      stepController(valueCtrl, 1);
                      setLocal(() {});
                    }),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Lý do sửa (không bắt buộc)',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (m.zeroSum && newSum != 0) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Sau khi sửa, tổng ván là ${formatSigned(newSum)} (chưa cân bằng).',
                    style: const TextStyle(color: _edited),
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
                onPressed: v == null ? null : () => Navigator.pop(ctx, v),
                child: const Text('Lưu'),
              ),
            ],
          );
        },
      ),
    );
    if (result != null) {
      _store.editCell(m, r, player, result, reason: reasonCtrl.text.trim());
    }
  }

  Widget _dialogStep(IconData icon, VoidCallback onStep) {
    return HoldRepeatButton(
      onStep: onStep,
      child: Container(
        width: 52,
        height: 56,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 28),
      ),
    );
  }

  Future<void> _renamePlayer(int player) async {
    final name = await _promptText(
      title: 'Đổi tên người chơi',
      initial: m.players[player],
      label: 'Tên',
      capitalization: TextCapitalization.words,
    );
    if (name != null && name.isNotEmpty) _store.renamePlayer(m, player, name);
  }

  Future<void> _addPlayer() async {
    final name = await _promptText(
      title: 'Thêm người chơi',
      initial: '',
      label: 'Tên',
      capitalization: TextCapitalization.words,
      helper: 'Các ván trước người này được tính 0 điểm.',
    );
    if (name == null) return;
    _store.addPlayer(m, name.isEmpty ? 'Người ${m.players.length + 1}' : name);
    setState(_syncInputs);
  }

  Future<void> _rackActions(Rack r) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                'Ván ${r.no}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'Lưu lúc ${formatDateTime(r.createdAt)}'
                '${r.note.isNotEmpty ? '\nGhi chú: ${r.note}' : ''}',
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.sticky_note_2_outlined),
              title: Text(r.note.isEmpty ? 'Thêm ghi chú' : 'Sửa ghi chú'),
              onTap: () => Navigator.pop(ctx, 'note'),
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('Lịch sử chỉnh sửa ván này'),
              onTap: () => Navigator.pop(ctx, 'history'),
            ),
            if (r.deleted)
              ListTile(
                leading: const Icon(Icons.restore, color: _positive),
                title: const Text('Khôi phục ván'),
                onTap: () => Navigator.pop(ctx, 'restore'),
              )
            else
              ListTile(
                leading: const Icon(Icons.delete_outline, color: _negative),
                title: const Text(
                  'Xoá ván',
                  style: TextStyle(color: _negative),
                ),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'note':
        final note = await _promptText(
          title: 'Ghi chú ván ${r.no}',
          initial: r.note,
          label: 'Ghi chú',
        );
        if (note != null) _store.setRackNote(m, r, note);
      case 'history':
        _openHistory(rackNo: r.no);
      case 'restore':
        _store.setRackDeleted(m, r, false);
      case 'delete':
        final reason = await _promptText(
          title: 'Xoá ván ${r.no}?',
          initial: '',
          label: 'Lý do (không bắt buộc)',
          helper: 'Ván bị xoá vẫn được giữ trong lịch sử và có thể khôi phục.',
          confirmText: 'Xoá',
        );
        if (reason != null) _store.setRackDeleted(m, r, true, reason: reason);
    }
  }

  void _openHistory({int? rackNo, int? player}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            EditHistoryPage(match: m, rackNo: rackNo, player: player),
      ),
    );
  }

  void _hintTripleTap() {
    if (_hintShown) return;
    _hintShown = true;
    _toast('Nháy 3 lần để sửa • Nhấn giữ để xem lịch sử');
  }

  // ---------------- Tiện ích ----------------

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
      );
  }

  Future<bool> _confirm(
    String title,
    String message, {
    String confirmText = 'Đồng ý',
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmText),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<String?> _promptText({
    required String title,
    required String initial,
    required String label,
    String? helper,
    String confirmText = 'Lưu',
    TextCapitalization capitalization = TextCapitalization.sentences,
  }) {
    final ctrl = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: capitalization,
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
          decoration: InputDecoration(
            labelText: label,
            helperText: helper,
            helperMaxLines: 3,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(confirmText),
          ),
        ],
      ),
    );
  }

  String _resultText() {
    final order = List.generate(m.players.length, (i) => i)
      ..sort((a, b) => m.totalOf(b).compareTo(m.totalOf(a)));
    final lines = [
      '🎱 ${m.name}',
      '${m.gameType.label} • ${m.unit.label} • ${m.activeRacks.length} ván',
      for (var k = 0; k < order.length; k++)
        '${k + 1}. ${m.players[order[k]]}: ${formatSigned(m.totalOf(order[k]))}'
            '${m.unit.hasConversion ? ' (${m.unit.convert(m.totalOf(order[k]))})' : ''}',
    ];
    return lines.join('\n');
  }

  void _showStats() {
    final order = List.generate(m.players.length, (i) => i)
      ..sort((a, b) => m.totalOf(b).compareTo(m.totalOf(a)));
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.95,
        builder: (ctx, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Thống kê',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _resultText()));
                    Navigator.pop(ctx);
                    _toast('Đã sao chép kết quả');
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Sao chép'),
                ),
              ],
            ),
            Text(
              '${m.activeRacks.length} ván • ${m.gameType.label} • ${m.unit.label}',
            ),
            const SizedBox(height: 12),
            for (var k = 0; k < order.length; k++) _statCard(k + 1, order[k]),
          ],
        ),
      ),
    );
  }

  Widget _statCard(int rank, int player) {
    final s = m.statsOf(player);
    final medal = switch (rank) {
      1 => '🥇',
      2 => '🥈',
      3 => '🥉',
      _ => '#$rank',
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(medal, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    m.players[player],
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatSigned(s.total),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: _scoreColor(s.total),
                      ),
                    ),
                    if (m.unit.hasConversion)
                      Text(
                        m.unit.convert(s.total),
                        style: TextStyle(color: _scoreColor(s.total)),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                Text(
                  'Thắng ${s.wins}',
                  style: const TextStyle(color: _positive),
                ),
                Text(
                  'Thua ${s.losses}',
                  style: const TextStyle(color: _negative),
                ),
                Text('Hoà ${s.draws}'),
                Text('Ván cao nhất ${formatSigned(s.best)}'),
                Text('Ván thấp nhất ${formatSigned(s.worst)}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _scoreColor(int v) =>
      v > 0 ? _positive : (v < 0 ? _negative : Colors.white70);

  // ---------------- Giao diện ----------------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        _syncInputs();
        final rule = m.gameType.ruleId == null
            ? null
            : ruleById(m.gameType.ruleId!);
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.name, overflow: TextOverflow.ellipsis),
                Text(
                  '${m.gameType.label} • ${m.unit.label} • ${m.activeRacks.length} ván',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Thống kê',
                icon: const Icon(Icons.leaderboard_outlined),
                onPressed: _showStats,
              ),
              IconButton(
                tooltip: 'Lịch sử chỉnh sửa',
                icon: Badge(
                  isLabelVisible: m.history.isNotEmpty,
                  label: Text('${m.history.length}'),
                  child: const Icon(Icons.history),
                ),
                onPressed: _openHistory,
              ),
              PopupMenuButton<String>(
                onSelected: (v) async {
                  switch (v) {
                    case 'info':
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MatchFormPage(match: m),
                        ),
                      );
                    case 'player':
                      _addPlayer();
                    case 'deleted':
                      setState(() => _showDeleted = !_showDeleted);
                    case 'rules':
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RulesPage(rule: rule!),
                        ),
                      );
                    case 'copy':
                      Clipboard.setData(ClipboardData(text: _resultText()));
                      _toast('Đã sao chép kết quả');
                    case 'rematch':
                      final created = await Navigator.of(context)
                          .push<GameMatch>(
                            MaterialPageRoute(
                              builder: (_) => MatchFormPage(copyFrom: m),
                            ),
                          );
                      if (created != null && context.mounted) {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => MatchPage(match: created),
                          ),
                        );
                      }
                    case 'delete':
                      final ok = await _confirm(
                        'Xoá trận?',
                        'Toàn bộ ${m.racks.length} ván và lịch sử của "${m.name}" sẽ bị xoá vĩnh viễn.',
                        confirmText: 'Xoá trận',
                      );
                      if (ok && context.mounted) {
                        _store.deleteMatch(m);
                        Navigator.of(context).pop();
                      }
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'info',
                    child: ListTile(
                      leading: Icon(Icons.tune),
                      title: Text('Sửa thông tin trận'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'player',
                    child: ListTile(
                      leading: Icon(Icons.person_add_alt),
                      title: Text('Thêm người chơi'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'deleted',
                    child: ListTile(
                      leading: Icon(
                        _showDeleted
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      title: Text(
                        _showDeleted ? 'Ẩn ván đã xoá' : 'Hiện ván đã xoá',
                      ),
                    ),
                  ),
                  if (rule != null)
                    PopupMenuItem(
                      value: 'rules',
                      child: ListTile(
                        leading: const Icon(Icons.menu_book_outlined),
                        title: Text('Luật ${rule.title}'),
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'copy',
                    child: ListTile(
                      leading: Icon(Icons.copy),
                      title: Text('Sao chép kết quả'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'rematch',
                    child: ListTile(
                      leading: Icon(Icons.replay),
                      title: Text('Trận mới cùng người chơi'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete_outline, color: _negative),
                      title: Text(
                        'Xoá trận',
                        style: TextStyle(color: _negative),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(child: _buildTable()),
                _buildSaveBar(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTable() {
    final racks = m.racks.where((r) => _showDeleted || !r.deleted).toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final n = m.players.length;
        final colW = math.max(
          _minPlayerColWidth,
          (constraints.maxWidth - _rackColWidth) / n,
        );
        final tableW = _rackColWidth + colW * n;
        final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
        final compact = keyboardOpen && constraints.maxHeight < 320;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableW,
            height: constraints.maxHeight,
            child: Column(
              children: [
                _headerRow(colW),
                Expanded(
                  child: racks.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'Chưa có ván nào.\nNhập điểm từng người ở dòng dưới rồi bấm "Lưu ván".',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _listController,
                          itemCount: racks.length,
                          itemBuilder: (context, i) =>
                              _rackRow(racks[i], colW, i.isOdd),
                        ),
                ),
                if (!compact) ...[
                  _totalRow(colW),
                  if (m.unit.hasConversion) _conversionRow(colW),
                ],
                _inputRow(colW),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _headerRow(double colW) {
    return Container(
      height: 52,
      color: const Color(0xFF0F3D27),
      child: Row(
        children: [
          const SizedBox(
            width: _rackColWidth,
            child: Center(
              child: Text('Ván', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
          for (var p = 0; p < m.players.length; p++)
            SizedBox(
              width: colW,
              child: TripleTapDetector(
                onTripleTap: () => _renamePlayer(p),
                onPartialTap: _hintTripleTap,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      m.players[p],
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _rackRow(Rack r, double colW, bool odd) {
    final unbalanced = m.zeroSum && r.sum != 0;
    final style = TextStyle(
      decoration: r.deleted ? TextDecoration.lineThrough : null,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Opacity(
      opacity: r.deleted ? 0.4 : 1,
      child: Container(
        height: _rowHeight,
        color: odd ? Colors.white.withValues(alpha: 0.03) : null,
        child: Row(
          children: [
            SizedBox(
              width: _rackColWidth,
              child: TripleTapDetector(
                onTripleTap: () => _rackActions(r),
                onLongPress: () => _rackActions(r),
                onPartialTap: _hintTripleTap,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${r.no}',
                      style: style.copyWith(color: Colors.white70),
                    ),
                    if (r.note.isNotEmpty)
                      const Padding(
                        padding: EdgeInsets.only(left: 2),
                        child: Icon(
                          Icons.sticky_note_2_outlined,
                          size: 12,
                          color: Colors.white54,
                        ),
                      ),
                    if (unbalanced)
                      const Tooltip(
                        message: 'Tổng ván khác 0',
                        child: Icon(
                          Icons.warning_amber_rounded,
                          size: 14,
                          color: _edited,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            for (var p = 0; p < m.players.length; p++)
              SizedBox(
                width: colW,
                child: TripleTapDetector(
                  onTripleTap: r.deleted
                      ? () => _rackActions(r)
                      : () => _editCell(r, p),
                  onLongPress: () => _openHistory(rackNo: r.no, player: p),
                  onPartialTap: _hintTripleTap,
                  child: Stack(
                    children: [
                      Center(
                        child: Text(
                          formatSigned(r.scoreOf(p)),
                          style: style.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: _scoreColor(r.scoreOf(p)),
                          ),
                        ),
                      ),
                      if (m.isCellEdited(r.no, p))
                        const Positioned(
                          top: 6,
                          right: 8,
                          child: Icon(Icons.circle, size: 7, color: _edited),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _totalRow(double colW) {
    return Container(
      height: 48,
      decoration: const BoxDecoration(
        color: Color(0xFF0F3D27),
        border: Border(top: BorderSide(color: Colors.white24)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: _rackColWidth,
            child: Center(
              child: Text(
                'Tổng',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          for (var p = 0; p < m.players.length; p++)
            SizedBox(
              width: colW,
              child: Center(
                child: Text(
                  formatSigned(m.totalOf(p)),
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: _scoreColor(m.totalOf(p)),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _conversionRow(double colW) {
    return Container(
      height: 34,
      color: const Color(0xFF0F3D27),
      child: Row(
        children: [
          SizedBox(
            width: _rackColWidth,
            child: Center(
              child: Text(
                m.unit.money ? 'Tiền' : 'Quy đổi',
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ),
          ),
          for (var p = 0; p < m.players.length; p++)
            SizedBox(
              width: colW,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    m.unit.convert(m.totalOf(p)),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _scoreColor(m.totalOf(p)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _inputRow(double colW) {
    final auto = _autoFillIndex;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Colors.white24)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: _rackColWidth,
            child: Column(
              children: [
                const Text(
                  'Ván',
                  style: TextStyle(fontSize: 11, color: Colors.white70),
                ),
                Text(
                  '${m.nextRackNo}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          for (var p = 0; p < m.players.length; p++)
            SizedBox(
              width: colW,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: TextField(
                  controller: _inputs[p],
                  focusNode: _focus[p],
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\- ]')),
                  ],
                  textInputAction: p == m.players.length - 1
                      ? TextInputAction.done
                      : TextInputAction.next,
                  onSubmitted: (_) {
                    if (p < m.players.length - 1) {
                      _focus[p + 1].requestFocus();
                    }
                  },
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: auto == p ? formatSigned(-_inputSum) : '0',
                    hintStyle: TextStyle(
                      color: auto == p
                          ? _edited.withValues(alpha: 0.8)
                          : Colors.white24,
                      fontWeight: FontWeight.w600,
                    ),
                    contentPadding: const EdgeInsets.fromLTRB(4, 12, 0, 12),
                    suffixIcon: StepArrows(
                      onStep: (d) => stepController(
                        _inputs[p],
                        d,
                        emptyBase: auto == p ? -_inputSum : 0,
                      ),
                    ),
                    suffixIconConstraints: const BoxConstraints(
                      minWidth: 34,
                      maxWidth: 34,
                      minHeight: 48,
                      maxHeight: 48,
                    ),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSaveBar() {
    final auto = _autoFillIndex;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              auto != null
                  ? '${m.players[auto]} sẽ được tự điền ${formatSigned(-_inputSum)}'
                  : 'Nháy 3 lần vào ô để sửa',
              style: const TextStyle(fontSize: 12, color: Colors.white60),
              maxLines: 2,
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: _saveRack,
            icon: const Icon(Icons.save),
            label: const Text(
              'Lưu ván',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            style: FilledButton.styleFrom(minimumSize: const Size(130, 48)),
          ),
        ],
      ),
    );
  }
}
