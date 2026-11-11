import 'package:flutter/material.dart';

import 'match_store.dart';
import 'models.dart';

/// Mô tả một dòng nhật ký bằng tiếng Việt.
({IconData icon, Color color, String title}) describeEntry(
  GameMatch m,
  EditEntry e,
) {
  String player(int? i) => i != null && i < m.players.length
      ? m.players[i]
      : 'Người ${(i ?? 0) + 1}';
  String score(String? v) => formatSigned(int.tryParse(v ?? '') ?? 0);

  return switch (e.type) {
    EditType.cellEdit => (
      icon: Icons.edit,
      color: const Color(0xFFFFB300),
      title:
          'Ván ${e.rackNo} • ${player(e.player)}: ${score(e.oldValue)} → ${score(e.newValue)}',
    ),
    EditType.rackDelete => (
      icon: Icons.delete_outline,
      color: const Color(0xFFE57373),
      title: 'Xoá ván ${e.rackNo} (${e.oldValue})',
    ),
    EditType.rackRestore => (
      icon: Icons.restore,
      color: const Color(0xFF81C784),
      title: 'Khôi phục ván ${e.rackNo}',
    ),
    EditType.rackNote => (
      icon: Icons.sticky_note_2_outlined,
      color: const Color(0xFF90CAF9),
      title:
          'Ghi chú ván ${e.rackNo}: '
          '"${e.oldValue?.isEmpty ?? true ? '–' : e.oldValue}" → '
          '"${e.newValue?.isEmpty ?? true ? '–' : e.newValue}"',
    ),
    EditType.playerRename => (
      icon: Icons.badge_outlined,
      color: const Color(0xFFCE93D8),
      title: 'Đổi tên: ${e.oldValue} → ${e.newValue}',
    ),
    EditType.playerAdd => (
      icon: Icons.person_add_alt,
      color: const Color(0xFF81C784),
      title: 'Thêm người chơi: ${e.newValue}',
    ),
    EditType.matchInfo => (
      icon: Icons.tune,
      color: const Color(0xFF90CAF9),
      title: [
        'Sửa thông tin trận',
        ..._zipChanges(e.oldValue, e.newValue),
      ].join('\n'),
    ),
  };
}

/// "Tên: A" + "Tên: B" → "Tên: A → B" cho từng dòng thay đổi.
List<String> _zipChanges(String? oldValue, String? newValue) {
  final olds = (oldValue ?? '').split('\n');
  final news = (newValue ?? '').split('\n');
  return [
    for (var i = 0; i < news.length; i++)
      i < olds.length && olds[i].contains(': ') && news[i].contains(': ')
          ? '${olds[i]} → ${news[i].substring(news[i].indexOf(': ') + 2)}'
          : news[i],
  ];
}

/// Toàn bộ lịch sử chỉnh sửa của trận, hoặc lọc theo ván/ô khi truyền [rackNo]/[player].
class EditHistoryPage extends StatelessWidget {
  const EditHistoryPage({
    super.key,
    required this.match,
    this.rackNo,
    this.player,
  });

  final GameMatch match;
  final int? rackNo;
  final int? player;

  @override
  Widget build(BuildContext context) {
    final store = MatchStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final entries = match.history.reversed
            .where((e) => rackNo == null || e.rackNo == rackNo)
            .where((e) => player == null || e.player == player)
            .toList();
        final title = rackNo == null
            ? 'Lịch sử chỉnh sửa'
            : player == null
            ? 'Lịch sử ván $rackNo'
            : 'Lịch sử ván $rackNo • ${match.players[player!]}';
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: entries.isEmpty
              ? const Center(child: Text('Chưa có chỉnh sửa nào'))
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 32),
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) =>
                      EditEntryTile(match: match, entry: entries[i]),
                ),
        );
      },
    );
  }
}

class EditEntryTile extends StatelessWidget {
  const EditEntryTile({super.key, required this.match, required this.entry});

  final GameMatch match;
  final EditEntry entry;

  @override
  Widget build(BuildContext context) {
    final d = describeEntry(match, entry);
    Rack? rack;
    if (entry.type == EditType.rackDelete) {
      for (final r in match.racks) {
        if (r.no == entry.rackNo) rack = r;
      }
    }
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: d.color.withValues(alpha: 0.18),
        child: Icon(d.icon, color: d.color, size: 20),
      ),
      title: Text(d.title),
      subtitle: Text(
        [
          formatDateTime(entry.at),
          if (entry.reason.isNotEmpty) 'Lý do: ${entry.reason}',
        ].join('\n'),
      ),
      isThreeLine: entry.reason.isNotEmpty,
      trailing: rack != null && rack.deleted
          ? TextButton(
              onPressed: () =>
                  MatchStore.instance.setRackDeleted(match, rack!, false),
              child: const Text('Khôi phục'),
            )
          : null,
    );
  }
}
