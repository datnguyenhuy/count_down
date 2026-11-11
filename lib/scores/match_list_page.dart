import 'package:flutter/material.dart';

import 'match_form_page.dart';
import 'match_page.dart';
import 'match_store.dart';
import 'models.dart';

class MatchListPage extends StatefulWidget {
  const MatchListPage({super.key});

  @override
  State<MatchListPage> createState() => _MatchListPageState();
}

class _MatchListPageState extends State<MatchListPage> {
  final _store = MatchStore.instance;

  @override
  void initState() {
    super.initState();
    _store.load();
  }

  Future<void> _newMatch() async {
    final created = await Navigator.of(
      context,
    ).push<GameMatch>(MaterialPageRoute(builder: (_) => const MatchFormPage()));
    if (created != null && mounted) _open(created);
  }

  void _open(GameMatch m) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => MatchPage(match: m)));
  }

  Future<void> _delete(GameMatch m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xoá trận?'),
        content: Text(
          'Toàn bộ ${m.racks.length} ván và lịch sử của "${m.name}" sẽ bị xoá vĩnh viễn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xoá trận'),
          ),
        ],
      ),
    );
    if (ok ?? false) _store.deleteMatch(m);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final matches = _store.matches;
        return Scaffold(
          appBar: AppBar(title: const Text('Ghi điểm trận đấu')),
          floatingActionButton: !_store.loaded
              ? null
              : FloatingActionButton.extended(
                  onPressed: _newMatch,
                  icon: const Icon(Icons.add),
                  label: const Text('Trận mới'),
                ),
          body: !_store.loaded
              ? const Center(child: CircularProgressIndicator())
              : matches.isEmpty
              ? _empty()
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
                  itemCount: matches.length,
                  itemBuilder: (context, i) => _matchCard(matches[i]),
                ),
        );
      },
    );
  }

  Widget _empty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.scoreboard_outlined,
              size: 72,
              color: Colors.white38,
            ),
            const SizedBox(height: 16),
            const Text(
              'Chưa có trận nào',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tạo trận để ghi điểm từng ván, xem tổng điểm và thống kê của mỗi người chơi.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _newMatch,
              icon: const Icon(Icons.add),
              label: const Text('Tạo trận đầu tiên'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _matchCard(GameMatch m) {
    final order = List.generate(m.players.length, (i) => i)
      ..sort((a, b) => m.totalOf(b).compareTo(m.totalOf(a)));
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(m),
        onLongPress: () => _delete(m),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      m.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'delete') _delete(m);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'delete', child: Text('Xoá trận')),
                    ],
                  ),
                ],
              ),
              Text(
                '${m.gameType.label} • ${m.unit.label} • ${m.activeRacks.length} ván • ${formatDateTime(m.updatedAt)}',
                style: const TextStyle(fontSize: 12, color: Colors.white60),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final p in order)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        '${m.players[p]}  ${formatSigned(m.totalOf(p))}'
                        '${m.unit.money ? ' (${m.unit.convert(m.totalOf(p))})' : ''}',
                        style: TextStyle(
                          color: m.totalOf(p) > 0
                              ? const Color(0xFF4ADE80)
                              : m.totalOf(p) < 0
                              ? const Color(0xFFF87171)
                              : null,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
