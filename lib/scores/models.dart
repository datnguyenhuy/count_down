/// Mô hình dữ liệu cho tính năng ghi điểm trận đấu.
library;

/// Các thể thức có sẵn. `ruleId` trỏ tới luật chơi trong rules_data.dart.
class GameType {
  const GameType(this.id, this.label, {this.ruleId});

  final String id;
  final String label;
  final String? ruleId;
}

const gameTypes = <GameType>[
  GameType('8ball', '8 bi', ruleId: '8ball'),
  GameType('9ball', '9 bi', ruleId: '9ball'),
  GameType('10ball', '10 bi', ruleId: '10ball'),
  GameType('369', 'Đánh đền 3-6-9', ruleId: '369'),
  GameType('carom3', 'Carom 3 băng', ruleId: 'carom3'),
  GameType('other', 'Khác'),
];

GameType gameTypeById(String id) =>
    gameTypes.firstWhere((g) => g.id == id, orElse: () => gameTypes.last);

/// Đơn vị quy đổi: mỗi 1 điểm trong bảng tương ứng [multiplier] điểm hoặc đồng.
class ScoreUnit {
  const ScoreUnit({required this.multiplier, required this.money});

  final int multiplier;
  final bool money;

  String get label => money ? 'x${formatMoney(multiplier)}' : 'x$multiplier';

  /// Có cần hiển thị dòng quy đổi không (x1 điểm thì không cần).
  bool get hasConversion => money || multiplier != 1;

  String convert(int points) {
    final v = points * multiplier;
    return money ? formatMoney(v, signed: true) : '${_sign(v)}$v điểm';
  }

  Map<String, dynamic> toJson() => {'multiplier': multiplier, 'money': money};

  factory ScoreUnit.fromJson(Map<String, dynamic> j) => ScoreUnit(
    multiplier: (j['multiplier'] as num?)?.toInt() ?? 1,
    money: j['money'] as bool? ?? false,
  );

  @override
  bool operator ==(Object other) =>
      other is ScoreUnit &&
      other.multiplier == multiplier &&
      other.money == money;

  @override
  int get hashCode => Object.hash(multiplier, money);
}

const unitPresets = <ScoreUnit>[
  ScoreUnit(multiplier: 1, money: false),
  ScoreUnit(multiplier: 2, money: false),
  ScoreUnit(multiplier: 5, money: false),
  ScoreUnit(multiplier: 10, money: false),
  ScoreUnit(multiplier: 10000, money: true),
  ScoreUnit(multiplier: 20000, money: true),
  ScoreUnit(multiplier: 50000, money: true),
  ScoreUnit(multiplier: 100000, money: true),
];

String _sign(int v) => v > 0 ? '+' : '';

/// 500 → "500đ", 150000 → "150k", 1500000 → "1,5tr".
String formatMoney(int v, {bool signed = false}) {
  final sign = v < 0 ? '-' : (signed && v > 0 ? '+' : '');
  final a = v.abs();
  String body;
  if (a >= 1000000) {
    body = '${_trim(a / 1000000)}tr';
  } else if (a >= 1000) {
    body = '${_trim(a / 1000)}k';
  } else {
    body = '$ađ';
  }
  return '$sign$body';
}

String _trim(double x) {
  var s = x.toStringAsFixed(2);
  s = s.replaceFirst(RegExp(r'\.?0+$'), '');
  return s.replaceAll('.', ',');
}

String formatSigned(int v) => '${_sign(v)}$v';

class Rack {
  Rack({
    required this.no,
    required this.scores,
    required this.createdAt,
    this.note = '',
    this.deleted = false,
  });

  /// Số thứ tự ván, cố định từ lúc tạo (không đánh lại số khi xoá ván).
  final int no;
  final List<int> scores;
  final DateTime createdAt;
  String note;
  bool deleted;

  int scoreOf(int player) => player < scores.length ? scores[player] : 0;

  int get sum => scores.fold(0, (a, b) => a + b);

  Map<String, dynamic> toJson() => {
    'no': no,
    'scores': scores,
    'createdAt': createdAt.toIso8601String(),
    'note': note,
    'deleted': deleted,
  };

  factory Rack.fromJson(Map<String, dynamic> j) => Rack(
    no: (j['no'] as num).toInt(),
    scores: [for (final s in j['scores'] as List) (s as num).toInt()],
    createdAt: DateTime.parse(j['createdAt'] as String),
    note: j['note'] as String? ?? '',
    deleted: j['deleted'] as bool? ?? false,
  );
}

enum EditType {
  cellEdit,
  rackDelete,
  rackRestore,
  rackNote,
  playerRename,
  playerAdd,
  matchInfo,
}

/// Một dòng trong nhật ký chỉnh sửa. Chỉ thêm vào, không bao giờ sửa/xoá.
class EditEntry {
  EditEntry({
    required this.type,
    required this.at,
    this.rackNo,
    this.player,
    this.oldValue,
    this.newValue,
    this.reason = '',
  });

  final EditType type;
  final DateTime at;
  final int? rackNo;
  final int? player;
  final String? oldValue;
  final String? newValue;
  final String reason;

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'at': at.toIso8601String(),
    if (rackNo != null) 'rackNo': rackNo,
    if (player != null) 'player': player,
    if (oldValue != null) 'oldValue': oldValue,
    if (newValue != null) 'newValue': newValue,
    if (reason.isNotEmpty) 'reason': reason,
  };

  factory EditEntry.fromJson(Map<String, dynamic> j) => EditEntry(
    type: EditType.values.firstWhere(
      (t) => t.name == j['type'],
      orElse: () => EditType.matchInfo,
    ),
    at: DateTime.parse(j['at'] as String),
    rackNo: (j['rackNo'] as num?)?.toInt(),
    player: (j['player'] as num?)?.toInt(),
    oldValue: j['oldValue'] as String?,
    newValue: j['newValue'] as String?,
    reason: j['reason'] as String? ?? '',
  );
}

class GameMatch {
  GameMatch({
    required this.id,
    required this.name,
    required this.gameTypeId,
    required this.players,
    required this.unit,
    required this.createdAt,
    required this.updatedAt,
    this.zeroSum = true,
    List<Rack>? racks,
    List<EditEntry>? history,
  }) : racks = racks ?? [],
       history = history ?? [];

  final String id;
  String name;
  String gameTypeId;
  final List<String> players;
  ScoreUnit unit;

  /// Mỗi ván tổng điểm phải bằng 0 (thắng bao nhiêu thì người khác thua bấy nhiêu).
  bool zeroSum;
  final DateTime createdAt;
  DateTime updatedAt;
  final List<Rack> racks;
  final List<EditEntry> history;

  GameType get gameType => gameTypeById(gameTypeId);

  Iterable<Rack> get activeRacks => racks.where((r) => !r.deleted);

  int get nextRackNo => racks.isEmpty ? 1 : racks.last.no + 1;

  int totalOf(int player) =>
      activeRacks.fold(0, (sum, r) => sum + r.scoreOf(player));

  bool isCellEdited(int rackNo, int player) => history.any(
    (e) =>
        e.type == EditType.cellEdit && e.rackNo == rackNo && e.player == player,
  );

  PlayerStats statsOf(int player) {
    var wins = 0, losses = 0, draws = 0;
    int? best, worst;
    for (final r in activeRacks) {
      final s = r.scoreOf(player);
      if (s > 0) {
        wins++;
      } else if (s < 0) {
        losses++;
      } else {
        draws++;
      }
      best = best == null || s > best ? s : best;
      worst = worst == null || s < worst ? s : worst;
    }
    return PlayerStats(
      total: totalOf(player),
      wins: wins,
      losses: losses,
      draws: draws,
      best: best ?? 0,
      worst: worst ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'gameTypeId': gameTypeId,
    'players': players,
    'unit': unit.toJson(),
    'zeroSum': zeroSum,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'racks': [for (final r in racks) r.toJson()],
    'history': [for (final h in history) h.toJson()],
  };

  factory GameMatch.fromJson(Map<String, dynamic> j) => GameMatch(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    gameTypeId: j['gameTypeId'] as String? ?? 'other',
    players: [for (final p in j['players'] as List) p as String],
    unit: ScoreUnit.fromJson(Map<String, dynamic>.from(j['unit'] as Map)),
    zeroSum: j['zeroSum'] as bool? ?? true,
    createdAt: DateTime.parse(j['createdAt'] as String),
    updatedAt: DateTime.parse(j['updatedAt'] as String),
    racks: [
      for (final r in j['racks'] as List? ?? [])
        Rack.fromJson(Map<String, dynamic>.from(r as Map)),
    ],
    history: [
      for (final h in j['history'] as List? ?? [])
        EditEntry.fromJson(Map<String, dynamic>.from(h as Map)),
    ],
  );
}

class PlayerStats {
  const PlayerStats({
    required this.total,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.best,
    required this.worst,
  });

  final int total;
  final int wins;
  final int losses;
  final int draws;
  final int best;
  final int worst;
}

String formatDateTime(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}
