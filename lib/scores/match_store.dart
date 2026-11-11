import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'models.dart';

/// Lưu toàn bộ trận đấu vào một file JSON trong thư mục Documents của app.
///
/// Mọi thay đổi dữ liệu đi qua các hàm của store để luôn ghi nhật ký chỉnh sửa
/// và lưu xuống file.
class MatchStore extends ChangeNotifier {
  MatchStore._();

  static final MatchStore instance = MatchStore._();

  final List<GameMatch> _matches = [];
  bool _loaded = false;
  Future<void>? _loading;
  Future<void> _writeQueue = Future.value();

  bool get loaded => _loaded;

  /// Mới cập nhật gần nhất ở đầu danh sách.
  List<GameMatch> get matches =>
      [..._matches]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  GameMatch? byId(String id) {
    for (final m in _matches) {
      if (m.id == id) return m;
    }
    return null;
  }

  Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/matches.json');
  }

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final f = await _file();
      if (await f.exists()) {
        final data = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        // Giữ lại trận tạo trong lúc đang tải (nếu có), tránh bị ghi đè.
        final pending = [..._matches];
        _matches
          ..clear()
          ..addAll(pending)
          ..addAll(
            [
              for (final m in data['matches'] as List)
                GameMatch.fromJson(Map<String, dynamic>.from(m as Map)),
            ].where((m) => !pending.any((p) => p.id == m.id)),
          );
      }
    } catch (e) {
      debugPrint('Không đọc được dữ liệu trận đấu: $e');
    }
    _loaded = true;
    notifyListeners();
  }

  void _commit(GameMatch? m) {
    if (m != null) m.updatedAt = DateTime.now();
    notifyListeners();
    final json = jsonEncode({
      'version': 1,
      'matches': [for (final m in _matches) m.toJson()],
    });
    // Ghi tuần tự, ghi ra file tạm rồi đổi tên để không hỏng dữ liệu nếu app bị tắt giữa chừng.
    _writeQueue = _writeQueue.then((_) async {
      try {
        final f = await _file();
        final tmp = File('${f.path}.tmp');
        await tmp.writeAsString(json, flush: true);
        await tmp.rename(f.path);
      } catch (e) {
        debugPrint('Không lưu được dữ liệu trận đấu: $e');
      }
    });
  }

  // ---------------- Trận ----------------

  GameMatch createMatch({
    required String name,
    required String gameTypeId,
    required List<String> players,
    required ScoreUnit unit,
    required bool zeroSum,
  }) {
    final now = DateTime.now();
    final m = GameMatch(
      id: now.microsecondsSinceEpoch.toString(),
      name: name,
      gameTypeId: gameTypeId,
      players: players,
      unit: unit,
      zeroSum: zeroSum,
      createdAt: now,
      updatedAt: now,
    );
    _matches.add(m);
    _commit(m);
    return m;
  }

  void deleteMatch(GameMatch m) {
    _matches.remove(m);
    _commit(null);
  }

  void updateMatchInfo(
    GameMatch m, {
    required String name,
    required String gameTypeId,
    required ScoreUnit unit,
    required bool zeroSum,
  }) {
    final changes = <String>[];
    final olds = <String>[];
    if (name != m.name) {
      olds.add('Tên: ${m.name}');
      changes.add('Tên: $name');
    }
    if (gameTypeId != m.gameTypeId) {
      olds.add('Thể thức: ${m.gameType.label}');
      changes.add('Thể thức: ${gameTypeById(gameTypeId).label}');
    }
    if (unit != m.unit) {
      olds.add('Đơn vị: ${m.unit.label}');
      changes.add('Đơn vị: ${unit.label}');
    }
    if (zeroSum != m.zeroSum) {
      olds.add('Cân bằng: ${m.zeroSum ? 'bật' : 'tắt'}');
      changes.add('Cân bằng: ${zeroSum ? 'bật' : 'tắt'}');
    }
    if (changes.isEmpty) return;
    m
      ..name = name
      ..gameTypeId = gameTypeId
      ..unit = unit
      ..zeroSum = zeroSum;
    m.history.add(
      EditEntry(
        type: EditType.matchInfo,
        at: DateTime.now(),
        oldValue: olds.join('\n'),
        newValue: changes.join('\n'),
      ),
    );
    _commit(m);
  }

  // ---------------- Người chơi ----------------

  void renamePlayer(GameMatch m, int player, String newName) {
    final old = m.players[player];
    if (old == newName) return;
    m.players[player] = newName;
    m.history.add(
      EditEntry(
        type: EditType.playerRename,
        at: DateTime.now(),
        player: player,
        oldValue: old,
        newValue: newName,
      ),
    );
    _commit(m);
  }

  void addPlayer(GameMatch m, String name) {
    m.players.add(name);
    m.history.add(
      EditEntry(
        type: EditType.playerAdd,
        at: DateTime.now(),
        player: m.players.length - 1,
        newValue: name,
      ),
    );
    _commit(m);
  }

  // ---------------- Ván ----------------

  Rack addRack(GameMatch m, List<int> scores, {String note = ''}) {
    final r = Rack(
      no: m.nextRackNo,
      scores: scores,
      createdAt: DateTime.now(),
      note: note,
    );
    m.racks.add(r);
    _commit(m);
    return r;
  }

  void editCell(
    GameMatch m,
    Rack r,
    int player,
    int value, {
    String reason = '',
  }) {
    final old = r.scoreOf(player);
    if (old == value) return;
    while (r.scores.length <= player) {
      r.scores.add(0);
    }
    r.scores[player] = value;
    m.history.add(
      EditEntry(
        type: EditType.cellEdit,
        at: DateTime.now(),
        rackNo: r.no,
        player: player,
        oldValue: '$old',
        newValue: '$value',
        reason: reason,
      ),
    );
    _commit(m);
  }

  void setRackNote(GameMatch m, Rack r, String note) {
    if (note == r.note) return;
    m.history.add(
      EditEntry(
        type: EditType.rackNote,
        at: DateTime.now(),
        rackNo: r.no,
        oldValue: r.note,
        newValue: note,
      ),
    );
    r.note = note;
    _commit(m);
  }

  void setRackDeleted(GameMatch m, Rack r, bool deleted, {String reason = ''}) {
    if (r.deleted == deleted) return;
    r.deleted = deleted;
    m.history.add(
      EditEntry(
        type: deleted ? EditType.rackDelete : EditType.rackRestore,
        at: DateTime.now(),
        rackNo: r.no,
        oldValue: r.scores.join(' | '),
        reason: reason,
      ),
    );
    _commit(m);
  }
}
