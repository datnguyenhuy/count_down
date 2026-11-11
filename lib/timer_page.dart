import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'app_drawer.dart';
import 'settings.dart';
import 'settings_page.dart';
import 'sound_service.dart';

enum RunState { idle, running, paused }

const _normalColor = Color(0xFF2ECC71);
const _warningColor = Color(0xFFFFB300);
const _endColor = Color(0xFFE53935);

/// Các mốc thời gian chọn nhanh trên màn hình chính.
const _presets = [15, 30, 45, 60, 90];

class TimerPage extends StatefulWidget {
  const TimerPage({super.key});

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> with WidgetsBindingObserver {
  final SoundService _sound = SoundService();
  TimerSettings _settings = const TimerSettings();
  bool _loaded = false;

  RunState _state = RunState.idle;
  Timer? _ticker;

  /// Tổng thời gian của cú đánh hiện tại (đã cộng gia hạn nếu có), tính bằng ms.
  int _totalMs = 30000;
  int _remainingMs = 30000;
  DateTime? _endAt;
  int? _lastAnnouncedSecond;
  bool _extensionUsed = false;

  /// Hiển thị "HẾT GIỜ!" trong chốc lát sau khi kết thúc.
  bool _timeUp = false;
  Timer? _timeUpTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    // Khởi tạo âm thanh chạy nền, không chặn giao diện.
    _sound.init().catchError((_) {});
    final s = await TimerSettings.load();
    if (!mounted) return;
    setState(() {
      _settings = s;
      _loaded = true;
    });
    _resetToInitial();
    _applyWakelock();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _timeUpTimer?.cancel();
    _sound.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Khi quay lại app, tính lại ngay thời gian còn lại theo đồng hồ thực.
    if (state == AppLifecycleState.resumed && _state == RunState.running) {
      _tick();
    }
  }

  void _applyWakelock() {
    if (_settings.keepScreenOn) {
      WakelockPlus.enable();
    } else {
      WakelockPlus.disable();
    }
  }

  // ---------------- Điều khiển đồng hồ ----------------

  void _start() {
    _clearTimeUp();
    _endAt = DateTime.now().add(Duration(milliseconds: _remainingMs));
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) => _tick());
    setState(() => _state = RunState.running);
    _haptic(HapticFeedback.mediumImpact);
    _tick();
  }

  void _pause() {
    _ticker?.cancel();
    _remainingMs = math.max(
      0,
      _endAt!.difference(DateTime.now()).inMilliseconds,
    );
    setState(() => _state = RunState.paused);
    _haptic(HapticFeedback.lightImpact);
  }

  void _resetToInitial({bool stopSound = true}) {
    _ticker?.cancel();
    if (stopSound) _sound.stopAll();
    setState(() {
      _state = RunState.idle;
      _totalMs = _settings.durationSeconds * 1000;
      _remainingMs = _totalMs;
      _endAt = null;
      _lastAnnouncedSecond = null;
      _extensionUsed = false;
    });
  }

  void _reset() {
    _clearTimeUp();
    _resetToInitial();
    _haptic(HapticFeedback.lightImpact);
  }

  void _extend() {
    if (_extensionUsed || _state == RunState.idle) return;
    final addMs = _settings.extensionSeconds * 1000;
    setState(() {
      _extensionUsed = true;
      _totalMs += addMs;
      _remainingMs += addMs;
      if (_endAt != null) _endAt = _endAt!.add(Duration(milliseconds: addMs));
      _lastAnnouncedSecond = null;
    });
    _haptic(HapticFeedback.mediumImpact);
  }

  void _tick() {
    if (_state != RunState.running || _endAt == null) return;
    final remaining = _endAt!.difference(DateTime.now()).inMilliseconds;
    if (remaining <= 0) {
      _finish();
      return;
    }
    final second = (remaining / 1000).ceil();
    if (second != _lastAnnouncedSecond) {
      _lastAnnouncedSecond = second;
      if (_settings.warningSeconds > 0 && second <= _settings.warningSeconds) {
        if (_settings.soundEnabled) _sound.playWarning();
        _haptic(HapticFeedback.selectionClick);
      }
    }
    setState(() => _remainingMs = remaining);
  }

  void _finish() {
    // Tự động đặt về thời gian ban đầu, hiển thị "HẾT GIỜ!" thêm 2 giây.
    _resetToInitial(stopSound: false);
    if (_settings.soundEnabled) _sound.playEnd();
    _haptic(HapticFeedback.heavyImpact);
    Future.delayed(
      const Duration(milliseconds: 250),
      () => _haptic(HapticFeedback.heavyImpact),
    );
    setState(() => _timeUp = true);
    _timeUpTimer?.cancel();
    _timeUpTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _timeUp = false);
    });
  }

  void _clearTimeUp() {
    _timeUpTimer?.cancel();
    if (_timeUp) setState(() => _timeUp = false);
  }

  void _haptic(Future<void> Function() fn) {
    if (_settings.vibrationEnabled) fn();
  }

  Future<void> _setDuration(int seconds) async {
    final warning = _settings.warningSeconds >= seconds
        ? seconds - 1
        : _settings.warningSeconds;
    _settings = _settings.copyWith(
      durationSeconds: seconds,
      warningSeconds: math.max(0, warning),
    );
    _clearTimeUp();
    _resetToInitial();
    await _settings.save();
  }

  Future<void> _openSettings() async {
    if (_state == RunState.running) _pause();
    final result = await Navigator.of(context).push<TimerSettings>(
      MaterialPageRoute(
        builder: (_) => SettingsPage(initial: _settings, sound: _sound),
      ),
    );
    if (result == null || !mounted) return;
    final durationChanged = result.durationSeconds != _settings.durationSeconds;
    setState(() => _settings = result);
    await result.save();
    _applyWakelock();
    if (_state == RunState.idle || durationChanged) {
      _clearTimeUp();
      _resetToInitial();
    }
  }

  // ---------------- Giao diện ----------------

  int get _displaySeconds => (_remainingMs / 1000).ceil();

  bool get _inWarning =>
      _state != RunState.idle &&
      _settings.warningSeconds > 0 &&
      _displaySeconds <= _settings.warningSeconds;

  Color get _accent {
    if (_timeUp) return _endColor;
    if (_inWarning) return _warningColor;
    return _normalColor;
  }

  @override
  Widget build(BuildContext context) {
    final bg = _timeUp
        ? const Color(0xFF4A0E0E)
        : _inWarning
        ? const Color(0xFF3A2A06)
        : const Color(0xFF0A2E1D);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      color: bg,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        drawer: _loaded ? AppDrawer(onOpenSettings: _openSettings) : null,
        appBar: AppBar(
          toolbarHeight:
              MediaQuery.orientationOf(context) == Orientation.landscape
              ? 44
              : null,
          title: const Text(
            'Billiard Timer',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          actions: [
            IconButton(
              tooltip: _settings.soundEnabled ? 'Tắt âm thanh' : 'Bật âm thanh',
              icon: Icon(
                _settings.soundEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
              ),
              onPressed: () async {
                setState(
                  () => _settings = _settings.copyWith(
                    soundEnabled: !_settings.soundEnabled,
                  ),
                );
                if (!_settings.soundEnabled) _sound.stopAll();
                await _settings.save();
              },
            ),
            IconButton(
              tooltip: 'Cài đặt',
              icon: const Icon(Icons.settings_rounded),
              onPressed: _loaded ? _openSettings : null,
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: SafeArea(
          child: !_loaded
              ? const Center(child: CircularProgressIndicator())
              : OrientationBuilder(
                  builder: (context, orientation) {
                    final dial = _buildDial();
                    if (orientation == Orientation.landscape) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 150,
                              child: Center(
                                child: SingleChildScrollView(
                                  child: _presetColumn(),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  12,
                                ),
                                child: dial,
                              ),
                            ),
                            SizedBox(
                              width: 200,
                              child: Center(
                                child: SingleChildScrollView(
                                  child: _landscapeControls(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return Column(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                            child: dial,
                          ),
                        ),
                        _buildControls(),
                        const SizedBox(height: 24),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildDial() {
    final progress = _totalMs == 0
        ? 0.0
        : (_remainingMs / _totalMs).clamp(0.0, 1.0);
    final String statusText;
    if (_timeUp) {
      statusText = 'HẾT GIỜ!';
    } else {
      statusText = switch (_state) {
        RunState.idle => 'Chạm để bắt đầu',
        RunState.running => _inWarning ? 'Sắp hết giờ!' : 'Đang đếm ngược',
        RunState.paused => 'Tạm dừng',
      };
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final statusFontSize = (constraints.maxHeight * 0.08).clamp(18.0, 32.0);
        final statusHeight = statusFontSize * 1.4;
        const statusGap = 8.0;
        // Vòng tròn lấy tối đa chỗ trống, chừa đúng chỗ cho dòng trạng thái ngay bên dưới.
        final ringSize = math.max(
          0.0,
          math.min(
            constraints.maxWidth,
            constraints.maxHeight - statusGap - statusHeight,
          ),
        );
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: ringSize,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    switch (_state) {
                      case RunState.idle:
                      case RunState.paused:
                        _start();
                      case RunState.running:
                        _pause();
                    }
                  },
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: progress),
                    duration: const Duration(milliseconds: 120),
                    builder: (context, value, _) => CustomPaint(
                      painter: _RingPainter(progress: value, color: _accent),
                      child: Padding(
                        padding: EdgeInsets.all(ringSize * 0.16),
                        child: Center(
                          child: FittedBox(
                            child: Text(
                              formatTime(_displaySeconds, _settings.mode),
                              style: TextStyle(
                                fontSize: 200,
                                fontWeight: FontWeight.w700,
                                color: _timeUp ? _endColor : Colors.white,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: statusGap),
              SizedBox(
                width: math.max(ringSize, 1.0),
                height: statusHeight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    statusText,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: statusFontSize,
                      color: _accent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildControls() {
    final children = <Widget>[];

    if (_state == RunState.idle) {
      children.add(_presetChips());
      children.add(const SizedBox(height: 20));
      children.add(_primaryButton());
    } else {
      if (_settings.extensionEnabled) {
        children.add(_extensionButton());
        children.add(const SizedBox(height: 16));
      }
      children.add(
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(child: _primaryButton()),
            const SizedBox(width: 16),
            Expanded(child: _resetButton()),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }

  /// Cột nút điều khiển bên phải khi xoay ngang.
  Widget _landscapeControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _primaryButton(),
        if (_state != RunState.idle) ...[
          const SizedBox(height: 12),
          _resetButton(),
          if (_settings.extensionEnabled) ...[
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: _extensionButton()),
          ],
        ],
      ],
    );
  }

  /// Cột gợi ý thời gian bên trái khi xoay ngang.
  Widget _presetColumn() {
    final idle = _state == RunState.idle;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final s in _presets)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SizedBox(
              width: double.infinity,
              child: _presetChip(s, enabled: idle),
            ),
          ),
      ],
    );
  }

  Widget _primaryButton() {
    return switch (_state) {
      RunState.idle => _bigButton(
        label: 'Bắt đầu',
        icon: Icons.play_arrow_rounded,
        color: _normalColor,
        onPressed: _start,
      ),
      RunState.running => _bigButton(
        label: 'Dừng lại',
        icon: Icons.pause_rounded,
        color: _warningColor,
        onPressed: _pause,
      ),
      RunState.paused => _bigButton(
        label: 'Tiếp tục',
        icon: Icons.play_arrow_rounded,
        color: _normalColor,
        onPressed: _start,
      ),
    };
  }

  Widget _resetButton() {
    return _bigButton(
      label: 'Đặt lại',
      icon: Icons.replay_rounded,
      color: Colors.white24,
      foreground: Colors.white,
      onPressed: _reset,
    );
  }

  Widget _extensionButton() {
    return OutlinedButton.icon(
      onPressed: _extensionUsed ? null : _extend,
      icon: const Icon(Icons.more_time_rounded),
      label: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          _extensionUsed
              ? 'Đã gia hạn'
              : 'Gia hạn +${formatShort(_settings.extensionSeconds)}',
          maxLines: 1,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Colors.white38),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: const StadiumBorder(),
      ),
    );
  }

  String _presetLabel(int s) => _settings.mode == TimeMode.seconds
      ? '${s}s'
      : formatTime(s, TimeMode.minutesSeconds);

  /// Hàng gợi ý thời gian (dọc). Các ô chia đều chiều rộng và không có dấu ✓
  /// để kích thước không đổi khi chọn, luôn nằm trên 1 dòng.
  Widget _presetChips() {
    return Row(
      children: [
        for (var i = 0; i < _presets.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: _presetChip(_presets[i], enabled: true)),
        ],
      ],
    );
  }

  Widget _presetChip(int seconds, {required bool enabled}) {
    return ChoiceChip(
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(vertical: 8),
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      label: SizedBox(
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _presetLabel(seconds),
            maxLines: 1,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),
      selected: _settings.durationSeconds == seconds,
      onSelected: enabled ? (_) => _setDuration(seconds) : null,
    );
  }

  Widget _bigButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
    Color foreground = Colors.black,
  }) {
    return SizedBox(
      width: double.infinity,
      height: MediaQuery.orientationOf(context) == Orientation.landscape
          ? 56
          : 64,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 30),
        label: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: foreground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.045;
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - stroke;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white.withValues(alpha: 0.08),
    );
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}
