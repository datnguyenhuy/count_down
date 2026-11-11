import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'match_store.dart';
import 'models.dart';

const _minPlayers = 2;
const _maxPlayers = 8;

/// Tạo trận mới, hoặc sửa thông tin trận (khi truyền [match]).
class MatchFormPage extends StatefulWidget {
  const MatchFormPage({super.key, this.match, this.copyFrom});

  /// Trận cần sửa thông tin. Khi sửa, danh sách người chơi không đổi ở đây.
  final GameMatch? match;

  /// Tạo trận mới dùng lại người chơi/thể thức/đơn vị của trận này.
  final GameMatch? copyFrom;

  @override
  State<MatchFormPage> createState() => _MatchFormPageState();
}

class _MatchFormPageState extends State<MatchFormPage> {
  final _store = MatchStore.instance;
  late final TextEditingController _name;
  final List<TextEditingController> _players = [];
  late String _gameTypeId;
  late ScoreUnit _unit;
  late bool _zeroSum;

  bool get _editing => widget.match != null;

  @override
  void initState() {
    super.initState();
    final src = widget.match ?? widget.copyFrom;
    _name = TextEditingController(text: widget.match?.name ?? '');
    _gameTypeId = src?.gameTypeId ?? '8ball';
    _unit = src?.unit ?? unitPresets.first;
    _zeroSum = src?.zeroSum ?? true;
    if (!_editing) {
      final names = widget.copyFrom?.players ?? const ['', ''];
      for (final n in names) {
        _players.add(TextEditingController(text: n));
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    for (final c in _players) {
      c.dispose();
    }
    super.dispose();
  }

  /// Tên người chơi đã dùng ở các trận trước, để chọn nhanh.
  List<String> get _recentNames {
    final seen = <String>{};
    for (final m in _store.matches) {
      for (final p in m.players) {
        if (p.trim().isNotEmpty) seen.add(p.trim());
      }
    }
    final used = _players.map((c) => c.text.trim()).toSet();
    return seen.where((n) => !used.contains(n)).take(12).toList();
  }

  void _setPlayerCount(int n) {
    setState(() {
      while (_players.length < n) {
        _players.add(TextEditingController());
      }
      while (_players.length > n) {
        _players.removeLast().dispose();
      }
    });
  }

  void _fillRecent(String name) {
    final empty = _players.where((c) => c.text.trim().isEmpty);
    if (empty.isNotEmpty) {
      setState(() => empty.first.text = name);
    } else if (_players.length < _maxPlayers) {
      setState(() => _players.add(TextEditingController(text: name)));
    }
  }

  Future<void> _customUnit() async {
    final ctrl = TextEditingController(
      text: _unit.money ? '${_unit.multiplier ~/ 1000}' : '${_unit.multiplier}',
    );
    var money = _unit.money;
    final result = await showDialog<ScoreUnit>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Đơn vị tuỳ chỉnh'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Điểm')),
                  ButtonSegment(value: true, label: Text('Tiền')),
                ],
                selected: {money},
                onSelectionChanged: (v) => setLocal(() => money = v.first),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: '1 điểm trong bảng bằng',
                  prefixText: 'x ',
                  suffixText: money ? 'nghìn đồng' : 'điểm',
                  border: const OutlineInputBorder(),
                ),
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
                final v = int.tryParse(ctrl.text) ?? 0;
                if (v <= 0) return;
                Navigator.pop(
                  ctx,
                  ScoreUnit(multiplier: money ? v * 1000 : v, money: money),
                );
              },
              child: const Text('Chọn'),
            ),
          ],
        ),
      ),
    );
    if (result != null) setState(() => _unit = result);
  }

  void _submit() {
    final type = gameTypeById(_gameTypeId);
    var name = _name.text.trim();
    if (name.isEmpty) {
      name = '${type.label} – ${formatDateTime(DateTime.now())}';
    }
    if (_editing) {
      _store.updateMatchInfo(
        widget.match!,
        name: name,
        gameTypeId: _gameTypeId,
        unit: _unit,
        zeroSum: _zeroSum,
      );
      Navigator.pop(context);
      return;
    }
    final players = [
      for (var i = 0; i < _players.length; i++)
        _players[i].text.trim().isEmpty
            ? 'Người ${i + 1}'
            : _players[i].text.trim(),
    ];
    final m = _store.createMatch(
      name: name,
      gameTypeId: _gameTypeId,
      players: players,
      unit: _unit,
      zeroSum: _zeroSum,
    );
    Navigator.pop(context, m);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isPreset = unitPresets.contains(_unit);
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Sửa thông tin trận' : 'Trận mới')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Tên trận (không bắt buộc)',
              hintText: 'Tự đặt theo thể thức và thời gian',
              border: OutlineInputBorder(),
            ),
          ),
          const _Label('Thể thức'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final g in gameTypes)
                ChoiceChip(
                  label: Text(g.label),
                  selected: _gameTypeId == g.id,
                  onSelected: (_) => setState(() {
                    _gameTypeId = g.id;
                    // 3-6-9 thường chơi 3 người.
                    if (!_editing && g.id == '369' && _players.length == 2) {
                      _setPlayerCount(3);
                    }
                  }),
                ),
            ],
          ),
          if (!_editing) ...[
            _Label('Người chơi (${_players.length})'),
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: _players.length > _minPlayers
                      ? () => _setPlayerCount(_players.length - 1)
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      '${_players.length} người',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: _players.length < _maxPlayers
                      ? () => _setPlayerCount(_players.length + 1)
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < _players.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextField(
                  controller: _players[i],
                  textCapitalization: TextCapitalization.words,
                  textInputAction: i == _players.length - 1
                      ? TextInputAction.done
                      : TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Người chơi ${i + 1}',
                    hintText: 'Người ${i + 1}',
                    prefixIcon: CircleAvatar(
                      radius: 12,
                      backgroundColor: scheme.primaryContainer,
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(minWidth: 48),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            if (_recentNames.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Chọn nhanh tên đã dùng:',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final n in _recentNames)
                    ActionChip(
                      avatar: const Icon(Icons.person_add_alt, size: 16),
                      label: Text(n),
                      onPressed: () => _fillRecent(n),
                    ),
                ],
              ),
            ],
          ],
          const _Label('Đơn vị tính (1 điểm trong bảng bằng)'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final u in unitPresets)
                ChoiceChip(
                  label: Text(u.label),
                  selected: _unit == u,
                  onSelected: (_) => setState(() => _unit = u),
                ),
              ChoiceChip(
                avatar: const Icon(Icons.edit, size: 16),
                label: Text(
                  isPreset ? 'Tuỳ chỉnh' : 'Tuỳ chỉnh: ${_unit.label}',
                ),
                selected: !isPreset,
                onSelected: (_) => _customUnit(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Mỗi ván tổng bằng 0'),
            subtitle: const Text(
              'Người thắng bao nhiêu thì người thua mất bấy nhiêu. '
              'Để trống ô của 1 người, app tự điền cho cân bằng.',
            ),
            value: _zeroSum,
            onChanged: (v) => setState(() => _zeroSum = v),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _submit,
              icon: Icon(_editing ? Icons.save : Icons.sports_esports),
              label: Text(
                _editing ? 'Lưu thay đổi' : 'Bắt đầu trận',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Text(
      text,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}
