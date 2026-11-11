/// Mô hình dữ liệu và cách tính tiền bàn.
library;

import 'dart:math' as math;

/// Khung giờ có giá riêng. [start]/[end] là số phút tính từ 00:00.
/// `end <= start` nghĩa là khung qua nửa đêm (ví dụ 22:00 – 06:00);
/// `start == end` là cả ngày.
class PriceSlot {
  const PriceSlot({
    required this.start,
    required this.end,
    required this.price,
  });

  final int start;
  final int end;

  /// Đồng / giờ.
  final int price;

  bool containsSecondOfDay(int sod) {
    final s = start * 60, e = end * 60;
    if (start == end) return true;
    if (start < end) return sod >= s && sod < e;
    return sod >= s || sod < e;
  }

  String get label => start == end
      ? 'Cả ngày'
      : '${formatMinuteOfDay(start)} – ${formatMinuteOfDay(end)}';

  Map<String, dynamic> toJson() => {'start': start, 'end': end, 'price': price};

  factory PriceSlot.fromJson(Map<String, dynamic> j) => PriceSlot(
    start: (j['start'] as num).toInt(),
    end: (j['end'] as num).toInt(),
    price: (j['price'] as num).toInt(),
  );
}

class MenuItem {
  const MenuItem(this.name, this.price);

  final String name;
  final int price;

  Map<String, dynamic> toJson() => {'name': name, 'price': price};

  factory MenuItem.fromJson(Map<String, dynamic> j) =>
      MenuItem(j['name'] as String, (j['price'] as num).toInt());
}

const defaultMenu = <MenuItem>[
  MenuItem('Trà đá', 5000),
  MenuItem('Nước suối', 10000),
  MenuItem('Sting', 15000),
  MenuItem('Coca / Pepsi', 15000),
  MenuItem('Red Bull', 20000),
  MenuItem('Bia', 25000),
  MenuItem('Mì tôm', 25000),
  MenuItem('Khăn lạnh', 3000),
];

class FeeSettings {
  const FeeSettings({
    this.defaultPrice = 50000,
    this.slots = const [],
    this.roundMinutes = 0,
    this.minimumMinutes = 0,
    this.roundAmount = 1000,
    this.menu = defaultMenu,
    this.configured = false,
  });

  /// Giá / giờ cho thời gian không thuộc khung giờ nào.
  final int defaultPrice;

  /// Thứ tự trong danh sách là thứ tự ưu tiên khi các khung chồng nhau.
  final List<PriceSlot> slots;

  /// Làm tròn lên thời gian chơi (0 = tính theo giây thực tế).
  final int roundMinutes;

  /// Thời gian tính tối thiểu (0 = không áp dụng).
  final int minimumMinutes;

  /// Làm tròn lên tổng tiền (0 = không làm tròn).
  final int roundAmount;
  final List<MenuItem> menu;

  /// Người dùng đã từng lưu bảng giá chưa.
  final bool configured;

  /// Khung giờ áp dụng tại [t], null nếu dùng giá mặc định.
  PriceSlot? slotAt(DateTime t) {
    final sod = t.hour * 3600 + t.minute * 60 + t.second;
    for (final s in slots) {
      if (s.containsSecondOfDay(sod)) return s;
    }
    return null;
  }

  int priceAt(DateTime t) => slotAt(t)?.price ?? defaultPrice;

  FeeSettings copyWith({
    int? defaultPrice,
    List<PriceSlot>? slots,
    int? roundMinutes,
    int? minimumMinutes,
    int? roundAmount,
    List<MenuItem>? menu,
    bool? configured,
  }) => FeeSettings(
    defaultPrice: defaultPrice ?? this.defaultPrice,
    slots: slots ?? this.slots,
    roundMinutes: roundMinutes ?? this.roundMinutes,
    minimumMinutes: minimumMinutes ?? this.minimumMinutes,
    roundAmount: roundAmount ?? this.roundAmount,
    menu: menu ?? this.menu,
    configured: configured ?? this.configured,
  );

  Map<String, dynamic> toJson() => {
    'defaultPrice': defaultPrice,
    'slots': [for (final s in slots) s.toJson()],
    'roundMinutes': roundMinutes,
    'minimumMinutes': minimumMinutes,
    'roundAmount': roundAmount,
    'menu': [for (final m in menu) m.toJson()],
    'configured': configured,
  };

  factory FeeSettings.fromJson(Map<String, dynamic> j) => FeeSettings(
    defaultPrice: (j['defaultPrice'] as num?)?.toInt() ?? 50000,
    slots: [
      for (final s in j['slots'] as List? ?? [])
        PriceSlot.fromJson(Map<String, dynamic>.from(s as Map)),
    ],
    roundMinutes: (j['roundMinutes'] as num?)?.toInt() ?? 0,
    minimumMinutes: (j['minimumMinutes'] as num?)?.toInt() ?? 0,
    roundAmount: (j['roundAmount'] as num?)?.toInt() ?? 1000,
    menu: j['menu'] == null
        ? defaultMenu
        : [
            for (final m in j['menu'] as List)
              MenuItem.fromJson(Map<String, dynamic>.from(m as Map)),
          ],
    configured: j['configured'] as bool? ?? true,
  );
}

class ExtraItem {
  ExtraItem({required this.name, required this.price, this.qty = 1});

  final String name;
  final int price;
  int qty;

  int get amount => price * qty;

  Map<String, dynamic> toJson() => {'name': name, 'price': price, 'qty': qty};

  factory ExtraItem.fromJson(Map<String, dynamic> j) => ExtraItem(
    name: j['name'] as String,
    price: (j['price'] as num).toInt(),
    qty: (j['qty'] as num).toInt(),
  );
}

class PauseSpan {
  PauseSpan(this.start, [this.end]);

  final DateTime start;
  DateTime? end;

  Map<String, dynamic> toJson() => {
    'start': start.toIso8601String(),
    if (end != null) 'end': end!.toIso8601String(),
  };

  factory PauseSpan.fromJson(Map<String, dynamic> j) => PauseSpan(
    DateTime.parse(j['start'] as String),
    j['end'] == null ? null : DateTime.parse(j['end'] as String),
  );
}

class PlaySession {
  PlaySession({
    required this.id,
    required this.table,
    required this.start,
    required this.pricing,
    this.end,
    List<PauseSpan>? pauses,
    List<ExtraItem>? extras,
    this.people = 1,
    this.discount = 0,
  }) : pauses = pauses ?? [],
       extras = extras ?? [];

  final String id;
  String table;
  DateTime start;
  DateTime? end;

  /// Bảng giá chốt tại lúc bắt đầu, để sửa bảng giá không làm đổi hoá đơn.
  FeeSettings pricing;
  final List<PauseSpan> pauses;
  final List<ExtraItem> extras;
  int people;
  int discount;

  bool get isActive => end == null;
  bool get isPaused => pauses.isNotEmpty && pauses.last.end == null;

  String get displayName => table.trim().isEmpty ? 'Bàn chơi' : table.trim();

  FeeResult compute(DateTime now) => FeeResult.of(this, now);

  Map<String, dynamic> toJson() => {
    'id': id,
    'table': table,
    'start': start.toIso8601String(),
    if (end != null) 'end': end!.toIso8601String(),
    'pricing': pricing.toJson(),
    'pauses': [for (final p in pauses) p.toJson()],
    'extras': [for (final e in extras) e.toJson()],
    'people': people,
    'discount': discount,
  };

  factory PlaySession.fromJson(Map<String, dynamic> j) => PlaySession(
    id: j['id'] as String,
    table: j['table'] as String? ?? '',
    start: DateTime.parse(j['start'] as String),
    end: j['end'] == null ? null : DateTime.parse(j['end'] as String),
    pricing: FeeSettings.fromJson(
      Map<String, dynamic>.from(j['pricing'] as Map),
    ),
    pauses: [
      for (final p in j['pauses'] as List? ?? [])
        PauseSpan.fromJson(Map<String, dynamic>.from(p as Map)),
    ],
    extras: [
      for (final e in j['extras'] as List? ?? [])
        ExtraItem.fromJson(Map<String, dynamic>.from(e as Map)),
    ],
    people: (j['people'] as num?)?.toInt() ?? 1,
    discount: (j['discount'] as num?)?.toInt() ?? 0,
  );
}

class FeeLine {
  FeeLine(this.label, this.price);

  final String label;
  final int price;
  int seconds = 0;
  double amount = 0;
}

class FeeResult {
  FeeResult._({
    required this.playedSeconds,
    required this.billedSeconds,
    required this.pausedSeconds,
    required this.lines,
    required this.timeCost,
    required this.extrasCost,
    required this.discount,
    required this.total,
    required this.people,
  });

  final int playedSeconds;
  final int billedSeconds;
  final int pausedSeconds;
  final List<FeeLine> lines;
  final int timeCost;
  final int extrasCost;
  final int discount;

  /// Tổng sau giảm giá và làm tròn.
  final int total;
  final int people;

  /// Mỗi người trả (làm tròn lên 1.000đ).
  int get perPerson =>
      people <= 1 ? total : (total / people / 1000).ceil() * 1000;

  factory FeeResult.of(PlaySession s, DateTime now) {
    final endAt = s.end ?? now;
    final p = s.pricing;

    // Các đoạn thời gian chơi thực tế (đã trừ tạm dừng).
    final intervals = <(DateTime, DateTime)>[];
    var cursor = s.start;
    var pausedSeconds = 0;
    for (final pause in s.pauses) {
      final ps = pause.start.isBefore(cursor) ? cursor : pause.start;
      final pe = pause.end ?? endAt;
      if (ps.isAfter(endAt)) break;
      if (ps.isAfter(cursor)) intervals.add((cursor, ps));
      final realEnd = pe.isAfter(endAt) ? endAt : pe;
      if (realEnd.isAfter(ps)) {
        pausedSeconds += realEnd.difference(ps).inSeconds;
      }
      if (realEnd.isAfter(cursor)) cursor = realEnd;
    }
    if (endAt.isAfter(cursor)) intervals.add((cursor, endAt));

    final played = intervals.fold(
      0,
      (sum, i) => sum + i.$2.difference(i.$1).inSeconds,
    );
    var billed = played;
    if (played > 0 && p.roundMinutes > 0) {
      final step = p.roundMinutes * 60;
      billed = (played / step).ceil() * step;
    }
    if (played > 0 && p.minimumMinutes > 0) {
      billed = math.max(billed, p.minimumMinutes * 60);
    }
    // Phần làm tròn được tính như chơi thêm ngay sau đoạn cuối.
    if (billed > played && intervals.isNotEmpty) {
      final last = intervals.removeLast();
      intervals.add((last.$1, last.$2.add(Duration(seconds: billed - played))));
    }

    final lines = <int, FeeLine>{};
    final boundaries = <int>{
      0,
      for (final sl in p.slots) ...[sl.start * 60, sl.end * 60],
    }.toList()..sort();
    for (final (a, b) in intervals) {
      var t = a;
      while (t.isBefore(b)) {
        final sod = t.hour * 3600 + t.minute * 60 + t.second;
        final slotIndex = p.slots.indexWhere(
          (sl) => sl.containsSecondOfDay(sod),
        );
        final next = boundaries.firstWhere((x) => x > sod, orElse: () => 86400);
        final midnight = DateTime(t.year, t.month, t.day);
        var segEnd = midnight.add(Duration(seconds: next));
        if (!segEnd.isAfter(t)) segEnd = t.add(const Duration(seconds: 1));
        if (segEnd.isAfter(b)) segEnd = b;
        final line = lines.putIfAbsent(slotIndex, () {
          if (slotIndex < 0) return FeeLine('Giá thường', p.defaultPrice);
          final sl = p.slots[slotIndex];
          return FeeLine('Khung ${sl.label}', sl.price);
        });
        final secs = segEnd.difference(t).inMilliseconds / 1000;
        line.seconds += secs.round();
        line.amount += secs * line.price / 3600;
        t = segEnd;
      }
    }

    final timeCost = lines.values.fold(0.0, (sum, l) => sum + l.amount).round();
    final extrasCost = s.extras.fold(0, (sum, e) => sum + e.amount);
    var total = math.max(0, timeCost + extrasCost - s.discount);
    if (p.roundAmount > 0 && total > 0) {
      total = (total / p.roundAmount).ceil() * p.roundAmount;
    }
    return FeeResult._(
      playedSeconds: played,
      billedSeconds: billed,
      pausedSeconds: pausedSeconds,
      lines: lines.values.toList(),
      timeCost: timeCost,
      extrasCost: extrasCost,
      discount: s.discount,
      total: total,
      people: s.people,
    );
  }
}

// ---------------- Định dạng ----------------

/// 150000 → "150.000đ"
String formatVnd(int v) {
  final digits = v.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }
  return '${v < 0 ? '-' : ''}$bufđ';
}

String formatMinuteOfDay(int m) {
  final h = (m ~/ 60) % 24;
  return '${h.toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}

String formatHms(int seconds) {
  final h = seconds ~/ 3600, m = (seconds % 3600) ~/ 60, s = seconds % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(h)}:${two(m)}:${two(s)}';
}

/// 7500 → "2h 05p", 2700 → "45p"
String formatHm(int seconds) {
  final totalMin = (seconds / 60).round();
  final h = totalMin ~/ 60, m = totalMin % 60;
  if (h == 0) return '${m}p';
  return '${h}h ${m.toString().padLeft(2, '0')}p';
}

String formatClock(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String formatDayClock(DateTime d) =>
    '${formatClock(d)} ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

/// Chuỗi hoá đơn để sao chép / chia sẻ.
String billText(PlaySession s, DateTime now) {
  final r = s.compute(now);
  final lines = <String>[
    '🎱 Hoá đơn ${s.displayName}',
    'Bắt đầu: ${formatDayClock(s.start)}',
    '${s.isActive ? 'Tạm tính đến' : 'Kết thúc'}: ${formatDayClock(s.end ?? now)}',
    'Thời gian chơi: ${formatHm(r.playedSeconds)}'
        '${r.billedSeconds != r.playedSeconds ? ' (tính ${formatHm(r.billedSeconds)})' : ''}'
        '${r.pausedSeconds > 0 ? ', tạm dừng ${formatHm(r.pausedSeconds)}' : ''}',
    for (final l in r.lines)
      '• ${l.label}: ${formatHm(l.seconds)} × ${formatVnd(l.price)}/h = ${formatVnd(l.amount.round())}',
    'Tiền giờ: ${formatVnd(r.timeCost)}',
    if (s.extras.isNotEmpty) ...[
      'Phụ phí:',
      for (final e in s.extras)
        '• ${e.name} x${e.qty} = ${formatVnd(e.amount)}',
    ],
    if (s.discount > 0) 'Giảm giá: -${formatVnd(s.discount)}',
    'TỔNG: ${formatVnd(r.total)}',
    if (s.people > 1) 'Chia ${s.people} người: ${formatVnd(r.perPerson)}/người',
  ];
  return lines.join('\n');
}
