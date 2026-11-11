import 'dart:async';

import 'package:flutter/material.dart';

import 'rules/rules_data.dart';
import 'rules/rules_page.dart';
import 'scores/match_list_page.dart';
import 'table_fee/models.dart';
import 'table_fee/table_fee_page.dart';
import 'table_fee/table_fee_store.dart';

/// Menu trái của app.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    void go(Widget page) {
      Navigator.of(context)
        ..pop()
        ..push(MaterialPageRoute(builder: (_) => page));
    }

    return Drawer(
      backgroundColor: const Color(0xFF0B2A1B),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      'assets/icon/icon.png',
                      width: 52,
                      height: 52,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text(
                      'Billiard Timer',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('Đồng hồ đếm ngược'),
              selected: true,
              onTap: () => Navigator.of(context).pop(),
            ),
            ListTile(
              leading: const Icon(Icons.scoreboard_outlined),
              title: const Text('Ghi điểm trận đấu'),
              onTap: () => go(const MatchListPage()),
            ),
            _TableFeeTile(onTap: () => go(const TableFeePage())),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 16, 4),
              child: Text(
                'LUẬT CHƠI',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
            ),
            for (final r in gameRules)
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(r.title),
                subtitle: Text(
                  r.subtitle,
                  style: const TextStyle(fontSize: 12),
                ),
                onTap: () => go(RulesPage(rule: r)),
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Cài đặt đồng hồ'),
              onTap: () {
                Navigator.of(context).pop();
                onOpenSettings();
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Mục "Tính tiền bàn", hiện luôn thời gian và tiền tạm tính khi đang chơi.
class _TableFeeTile extends StatefulWidget {
  const _TableFeeTile({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_TableFeeTile> createState() => _TableFeeTileState();
}

class _TableFeeTileState extends State<_TableFeeTile> {
  final _store = TableFeeStore.instance;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _store.load();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _store.active != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final s = _store.active;
        if (s == null) {
          return ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('Tính tiền bàn'),
            onTap: widget.onTap,
          );
        }
        final r = s.compute(DateTime.now());
        const green = Color(0xFF4ADE80);
        const amber = Color(0xFFFFB300);
        final color = s.isPaused ? amber : green;
        return ListTile(
          leading: const Icon(Icons.receipt_long_outlined),
          title: const Text('Tính tiền bàn'),
          subtitle: Text(
            '${s.displayName} • ${s.isPaused ? 'Tạm dừng' : 'Đang chơi'} ${formatHms(r.playedSeconds)}',
            style: TextStyle(fontSize: 12, color: color),
          ),
          trailing: Text(
            formatVnd(r.total),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: green,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          onTap: widget.onTap,
        );
      },
    );
  }
}
