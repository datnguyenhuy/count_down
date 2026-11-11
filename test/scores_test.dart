import 'dart:io';

import 'package:count_down/scores/match_page.dart';
import 'package:count_down/scores/match_store.dart';
import 'package:count_down/scores/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('scores_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => tmp.path,
        );
  });

  test('formatMoney', () {
    expect(formatMoney(150000), '150k');
    expect(formatMoney(1500000, signed: true), '+1,5tr');
    expect(formatMoney(-20000), '-20k');
    expect(const ScoreUnit(multiplier: 10000, money: true).label, 'x10k');
  });

  test('JSON round trip giữ nguyên ván và lịch sử', () {
    final store = MatchStore.instance;
    final m = store.createMatch(
      name: 'Test',
      gameTypeId: '369',
      players: ['An', 'Bình', 'Cường'],
      unit: const ScoreUnit(multiplier: 20000, money: true),
      zeroSum: true,
    );
    final r = store.addRack(m, [2, -1, -1]);
    store.editCell(m, r, 0, 3, reason: 'nhầm');
    store.setRackDeleted(m, r, true);
    final copy = GameMatch.fromJson(m.toJson());
    expect(copy.racks.single.scores, [3, -1, -1]);
    expect(copy.racks.single.deleted, true);
    expect(copy.history.length, 2);
    expect(copy.history.first.reason, 'nhầm');
    expect(copy.unit, m.unit);
    store.deleteMatch(m);
  });

  testWidgets('Nhập ván, tự điền cân bằng, nháy 3 lần để sửa', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final store = MatchStore.instance;
    final m = store.createMatch(
      name: 'Trận thử',
      gameTypeId: '369',
      players: ['An', 'Bình', 'Cường'],
      unit: const ScoreUnit(multiplier: 10000, money: true),
      zeroSum: true,
    );
    await tester.pumpWidget(MaterialApp(home: MatchPage(match: m)));
    await tester.pump();

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(3));

    // Nút ▲▼: ô trống bấm ▲ 2 lần thành +2, ▼ 1 lần thành +1; không bật bàn phím.
    final up = find.byIcon(Icons.keyboard_arrow_up_rounded);
    final down = find.byIcon(Icons.keyboard_arrow_down_rounded);
    await tester.tap(up.at(2));
    await tester.pump();
    await tester.tap(up.at(2));
    await tester.pump();
    await tester.tap(down.at(2));
    await tester.pump();
    expect(tester.widget<TextField>(fields.at(2)).controller!.text, '+1');
    expect(tester.testTextInput.isVisible, false);
    tester.widget<TextField>(fields.at(2)).controller!.clear();
    await tester.enterText(fields.at(0), '3');
    await tester.enterText(fields.at(1), '-1');
    await tester.pump();
    expect(find.text('Cường sẽ được tự điền -2'), findsOneWidget);

    await tester.tap(find.text('Lưu ván'));
    await tester.pumpAndSettle();
    expect(m.racks.single.scores, [3, -1, -2]);
    expect(find.text('+30k'), findsOneWidget); // dòng tiền của An

    // Nháy 3 lần vào ô của An ở ván 1.
    final cell = find.text('+3').first;
    for (var i = 0; i < 3; i++) {
      await tester.tap(cell);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    expect(find.text('Sửa ván 1 • An'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(find.text('+2'), findsWidgets);
    await tester.enterText(
      find.widgetWithText(TextField, 'Lý do sửa (không bắt buộc)'),
      'ghi nhầm',
    );
    await tester.pump();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    expect(m.racks.single.scores, [2, -1, -2]);
    expect(m.history.single.type, EditType.cellEdit);
    expect(m.history.single.oldValue, '3');
    expect(m.history.single.reason, 'ghi nhầm');
    expect(m.isCellEdited(1, 0), true);
    store.deleteMatch(m);
    await tester.pump(const Duration(seconds: 1));
  });
}
