import 'package:count_down/table_fee/models.dart';
import 'package:flutter_test/flutter_test.dart';

PlaySession session(FeeSettings p, DateTime start, DateTime end) =>
    PlaySession(id: 't', table: 'Bàn 1', start: start, end: end, pricing: p);

void main() {
  test('Giá thường: 1h30p × 50k = 75k', () {
    final s = session(
      const FeeSettings(defaultPrice: 50000, roundAmount: 0),
      DateTime(2026, 9, 17, 14, 0),
      DateTime(2026, 9, 17, 15, 30),
    );
    final r = s.compute(DateTime.now());
    expect(r.playedSeconds, 5400);
    expect(r.timeCost, 75000);
    expect(r.total, 75000);
  });

  test('Qua nhiều khung giờ, kể cả khung qua nửa đêm', () {
    const p = FeeSettings(
      defaultPrice: 40000,
      roundAmount: 0,
      slots: [
        PriceSlot(start: 17 * 60, end: 23 * 60, price: 60000),
        PriceSlot(start: 23 * 60, end: 6 * 60, price: 80000),
      ],
    );
    // 16:00 → 01:00: 1h giá thường + 6h × 60k + 2h × 80k
    final s = session(p, DateTime(2026, 9, 17, 16), DateTime(2026, 9, 18, 1));
    final r = s.compute(DateTime.now());
    expect(r.timeCost, 40000 + 6 * 60000 + 2 * 80000);
    expect(r.lines.map((l) => l.seconds).toList(), [3600, 6 * 3600, 2 * 3600]);
    expect(p.slotAt(DateTime(2026, 1, 1, 3)), p.slots[1]);
    expect(p.slotAt(DateTime(2026, 1, 1, 10)), isNull);
  });

  test('Tạm dừng không tính tiền', () {
    final s = session(
      const FeeSettings(defaultPrice: 60000, roundAmount: 0),
      DateTime(2026, 9, 17, 20, 0),
      DateTime(2026, 9, 17, 22, 0),
    );
    s.pauses.add(
      PauseSpan(DateTime(2026, 9, 17, 20, 30), DateTime(2026, 9, 17, 21, 0)),
    );
    final r = s.compute(DateTime.now());
    expect(r.playedSeconds, 5400);
    expect(r.pausedSeconds, 1800);
    expect(r.timeCost, 90000);
  });

  test('Tạm dừng đang mở tính đến hiện tại', () {
    final s = PlaySession(
      id: 't',
      table: '',
      start: DateTime(2026, 9, 17, 20, 0),
      pricing: const FeeSettings(defaultPrice: 60000, roundAmount: 0),
    );
    s.pauses.add(PauseSpan(DateTime(2026, 9, 17, 20, 30)));
    final r = s.compute(DateTime(2026, 9, 17, 21, 30));
    expect(r.playedSeconds, 1800);
    expect(r.pausedSeconds, 3600);
  });

  test(
    'Làm tròn thời gian, tối thiểu, phụ phí, giảm giá, làm tròn tiền, chia người',
    () {
      final s = session(
        const FeeSettings(
          defaultPrice: 50000,
          roundMinutes: 15,
          minimumMinutes: 60,
          roundAmount: 5000,
        ),
        DateTime(2026, 9, 17, 14, 0),
        DateTime(2026, 9, 17, 15, 7),
      );
      // 67 phút → làm tròn 75 phút → 62.500đ
      var r = s.compute(DateTime.now());
      expect(r.billedSeconds, 75 * 60);
      expect(r.timeCost, 62500);
      s.extras.add(ExtraItem(name: 'Sting', price: 15000, qty: 2));
      s.discount = 10000;
      s.people = 3;
      r = s.compute(DateTime.now());
      // 62.500 + 30.000 - 10.000 = 82.500 → làm tròn 85.000
      expect(r.total, 85000);
      expect(r.perPerson, 29000);

      // Chơi 20 phút nhưng tối thiểu 60 phút.
      final short = session(
        const FeeSettings(
          defaultPrice: 50000,
          minimumMinutes: 60,
          roundAmount: 0,
        ),
        DateTime(2026, 9, 17, 14, 0),
        DateTime(2026, 9, 17, 14, 20),
      );
      expect(short.compute(DateTime.now()).timeCost, 50000);
    },
  );

  test('JSON và định dạng', () {
    final s = session(
      const FeeSettings(
        slots: [PriceSlot(start: 22 * 60, end: 6 * 60, price: 70000)],
      ),
      DateTime(2026, 9, 17, 21),
      DateTime(2026, 9, 17, 23),
    )..extras.add(ExtraItem(name: 'Trà đá', price: 5000, qty: 3));
    final copy = PlaySession.fromJson(s.toJson());
    expect(copy.compute(DateTime.now()).total, s.compute(DateTime.now()).total);
    expect(formatVnd(1234567), '1.234.567đ');
    expect(formatHm(7500), '2h 05p');
    expect(billText(s, DateTime.now()), contains('TỔNG: 135.000đ'));
  });
}
