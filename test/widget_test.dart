import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:count_down/main.dart';
import 'package:count_down/settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // Bỏ qua các platform channel của audio/wakelock trong môi trường test.
    const channels = [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
      'dev.fluttercommunity.plus/wakelock_plus',
    ];
    for (final c in channels) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(c), (_) async => null);
    }
  });

  test('formatTime', () {
    expect(formatTime(45, TimeMode.seconds), '45');
    expect(formatTime(90, TimeMode.minutesSeconds), '01:30');
    expect(formatShort(90), '1p 30s');
  });

  testWidgets('Bắt đầu → Dừng lại/Đặt lại → Tiếp tục', (tester) async {
    await tester.pumpWidget(const BilliardTimerApp());
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Bắt đầu'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);

    await tester.tap(find.text('Bắt đầu'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Dừng lại'), findsOneWidget);
    expect(find.text('Đặt lại'), findsOneWidget);

    await tester.tap(find.text('Dừng lại'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Tiếp tục'), findsOneWidget);
    expect(find.text('Đặt lại'), findsOneWidget);

    await tester.tap(find.text('Đặt lại'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Bắt đầu'), findsOneWidget);
  });
}
