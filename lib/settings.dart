import 'package:shared_preferences/shared_preferences.dart';

/// Cách nhập và hiển thị thời gian.
enum TimeMode { seconds, minutesSeconds }

class TimerSettings {
  const TimerSettings({
    this.mode = TimeMode.seconds,
    this.durationSeconds = 30,
    this.warningSeconds = 5,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.keepScreenOn = true,
    this.extensionEnabled = true,
    this.extensionSeconds = 30,
  });

  final TimeMode mode;
  final int durationSeconds;

  /// Bắt đầu cảnh báo khi còn lại <= số giây này. 0 = tắt cảnh báo.
  final int warningSeconds;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final bool keepScreenOn;

  /// Cho phép gia hạn thêm thời gian (1 lần cho mỗi cú đánh).
  final bool extensionEnabled;
  final int extensionSeconds;

  TimerSettings copyWith({
    TimeMode? mode,
    int? durationSeconds,
    int? warningSeconds,
    bool? soundEnabled,
    bool? vibrationEnabled,
    bool? keepScreenOn,
    bool? extensionEnabled,
    int? extensionSeconds,
  }) {
    return TimerSettings(
      mode: mode ?? this.mode,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      warningSeconds: warningSeconds ?? this.warningSeconds,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      extensionEnabled: extensionEnabled ?? this.extensionEnabled,
      extensionSeconds: extensionSeconds ?? this.extensionSeconds,
    );
  }

  static const _kMode = 'mode';
  static const _kDuration = 'durationSeconds';
  static const _kWarning = 'warningSeconds';
  static const _kSound = 'soundEnabled';
  static const _kVibration = 'vibrationEnabled';
  static const _kKeepScreenOn = 'keepScreenOn';
  static const _kExtension = 'extensionEnabled';
  static const _kExtensionSeconds = 'extensionSeconds';

  static Future<TimerSettings> load() async {
    const d = TimerSettings();
    try {
      final p = await SharedPreferences.getInstance();
      return TimerSettings(
        mode:
            TimeMode.values[(p.getInt(_kMode) ?? d.mode.index).clamp(
              0,
              TimeMode.values.length - 1,
            )],
        durationSeconds: p.getInt(_kDuration) ?? d.durationSeconds,
        warningSeconds: p.getInt(_kWarning) ?? d.warningSeconds,
        soundEnabled: p.getBool(_kSound) ?? d.soundEnabled,
        vibrationEnabled: p.getBool(_kVibration) ?? d.vibrationEnabled,
        keepScreenOn: p.getBool(_kKeepScreenOn) ?? d.keepScreenOn,
        extensionEnabled: p.getBool(_kExtension) ?? d.extensionEnabled,
        extensionSeconds: p.getInt(_kExtensionSeconds) ?? d.extensionSeconds,
      );
    } catch (_) {
      return d;
    }
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kMode, mode.index);
    await p.setInt(_kDuration, durationSeconds);
    await p.setInt(_kWarning, warningSeconds);
    await p.setBool(_kSound, soundEnabled);
    await p.setBool(_kVibration, vibrationEnabled);
    await p.setBool(_kKeepScreenOn, keepScreenOn);
    await p.setBool(_kExtension, extensionEnabled);
    await p.setInt(_kExtensionSeconds, extensionSeconds);
  }
}

/// Định dạng số giây theo chế độ: "45" hoặc "01:30".
String formatTime(int totalSeconds, TimeMode mode) {
  if (mode == TimeMode.seconds) return '$totalSeconds';
  final m = totalSeconds ~/ 60;
  final s = totalSeconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

/// Định dạng ngắn gọn để hiển thị trên nhãn, ví dụ "30s", "1p 30s".
String formatShort(int totalSeconds) {
  final m = totalSeconds ~/ 60;
  final s = totalSeconds % 60;
  if (m == 0) return '${s}s';
  if (s == 0) return '${m}p';
  return '${m}p ${s}s';
}
