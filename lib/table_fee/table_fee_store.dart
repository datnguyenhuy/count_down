import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'models.dart';

/// Lưu bảng giá và các phiên chơi vào file JSON trong thư mục Documents.
class TableFeeStore extends ChangeNotifier {
  TableFeeStore._();

  static final TableFeeStore instance = TableFeeStore._();

  FeeSettings _settings = const FeeSettings();
  final List<PlaySession> _sessions = [];
  bool _loaded = false;
  Future<void>? _loading;
  Future<void> _writeQueue = Future.value();

  bool get loaded => _loaded;
  FeeSettings get settings => _settings;

  /// Mới nhất ở đầu.
  List<PlaySession> get sessions =>
      [..._sessions]..sort((a, b) => b.start.compareTo(a.start));

  PlaySession? get active {
    for (final s in _sessions) {
      if (s.isActive) return s;
    }
    return null;
  }

  List<PlaySession> get history => sessions.where((s) => !s.isActive).toList();

  Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/table_fees.json');
  }

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final f = await _file();
      if (await f.exists()) {
        final data = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        _settings = FeeSettings.fromJson(
          Map<String, dynamic>.from(data['settings'] as Map),
        );
        final loaded = [
          for (final s in data['sessions'] as List? ?? [])
            PlaySession.fromJson(Map<String, dynamic>.from(s as Map)),
        ];
        _sessions.addAll(
          loaded.where((l) => !_sessions.any((s) => s.id == l.id)),
        );
      }
    } catch (e) {
      debugPrint('Không đọc được dữ liệu tiền bàn: $e');
    }
    _loaded = true;
    notifyListeners();
  }

  void _commit() {
    notifyListeners();
    final json = jsonEncode({
      'version': 1,
      'settings': _settings.toJson(),
      'sessions': [for (final s in _sessions) s.toJson()],
    });
    _writeQueue = _writeQueue.then((_) async {
      try {
        final f = await _file();
        final tmp = File('${f.path}.tmp');
        await tmp.writeAsString(json, flush: true);
        await tmp.rename(f.path);
      } catch (e) {
        debugPrint('Không lưu được dữ liệu tiền bàn: $e');
      }
    });
  }

  void saveSettings(FeeSettings s) {
    _settings = s.copyWith(configured: true);
    _commit();
  }

  /// Tên bàn dùng gần nhất, để điền sẵn.
  String get lastTableName => sessions.isEmpty ? '' : sessions.first.table;

  PlaySession start(String table) {
    final now = DateTime.now();
    final s = PlaySession(
      id: now.microsecondsSinceEpoch.toString(),
      table: table,
      start: now,
      pricing: _settings,
    );
    _sessions.add(s);
    _commit();
    return s;
  }

  void pause(PlaySession s) {
    if (!s.isActive || s.isPaused) return;
    s.pauses.add(PauseSpan(DateTime.now()));
    _commit();
  }

  void resume(PlaySession s) {
    if (!s.isPaused) return;
    s.pauses.last.end = DateTime.now();
    _commit();
  }

  void finish(PlaySession s) {
    final now = DateTime.now();
    if (s.isPaused) s.pauses.last.end = now;
    s.end = now;
    _commit();
  }

  /// Mở lại phiên vừa kết thúc nhầm (thời gian từ lúc kết thúc đến giờ được coi là tạm dừng).
  void reopen(PlaySession s) {
    if (s.isActive || active != null) return;
    s.pauses.add(PauseSpan(s.end!, DateTime.now()));
    s.end = null;
    _commit();
  }

  void update(PlaySession s, void Function(PlaySession s) change) {
    change(s);
    _commit();
  }

  void addExtra(PlaySession s, String name, int price, int qty) {
    for (final e in s.extras) {
      if (e.name == name && e.price == price) {
        e.qty += qty;
        _commit();
        return;
      }
    }
    s.extras.add(ExtraItem(name: name, price: price, qty: qty));
    _commit();
  }

  void setExtraQty(PlaySession s, ExtraItem e, int qty) {
    if (qty <= 0) {
      s.extras.remove(e);
    } else {
      e.qty = qty;
    }
    _commit();
  }

  void applyCurrentPricing(PlaySession s) {
    s.pricing = _settings;
    _commit();
  }

  void delete(PlaySession s) {
    _sessions.remove(s);
    _commit();
  }
}
