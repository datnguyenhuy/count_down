import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'settings.dart';
import 'sound_service.dart';

const _maxSecondsMode = 300;
const _maxWarning = 60;
const _extensionOptions = [5, 10, 15, 20, 30, 45, 60, 90, 120];

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.initial, required this.sound});

  final TimerSettings initial;
  final SoundService sound;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late TimerSettings _s = widget.initial;

  /// Tăng lên khi khôi phục mặc định để các bánh xe chọn số dựng lại đúng giá trị.
  int _pickerGen = 0;

  void _update(TimerSettings s) {
    // Mốc cảnh báo luôn phải nhỏ hơn tổng thời gian.
    final maxWarn = math.max(0, s.durationSeconds - 1);
    setState(
      () => _s = s.warningSeconds > maxWarn
          ? s.copyWith(warningSeconds: maxWarn)
          : s,
    );
  }

  void _setMode(TimeMode mode) {
    var duration = _s.durationSeconds;
    if (mode == TimeMode.seconds) duration = duration.clamp(1, _maxSecondsMode);
    _update(_s.copyWith(mode: mode, durationSeconds: duration));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<TimerSettings>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_s);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Cài đặt')),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            const _Header('Thời gian mỗi cú đánh'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SegmentedButton<TimeMode>(
                segments: const [
                  ButtonSegment(
                    value: TimeMode.seconds,
                    label: Text('Giây'),
                    icon: Icon(Icons.timer_outlined),
                  ),
                  ButtonSegment(
                    value: TimeMode.minutesSeconds,
                    label: Text('Phút & Giây'),
                    icon: Icon(Icons.schedule),
                  ),
                ],
                selected: {_s.mode},
                onSelectionChanged: (v) => _setMode(v.first),
              ),
            ),
            SizedBox(height: 180, child: _durationPicker()),
            const Divider(height: 32),
            const _Header('Cảnh báo'),
            ListTile(
              leading: const Icon(Icons.notifications_active_outlined),
              title: const Text('Bắt đầu cảnh báo khi còn'),
              subtitle: const Text(
                'Phát tiếng bíp mỗi giây. Chọn "Tắt" để không cảnh báo',
              ),
              trailing: _ValueBadge(
                _s.warningSeconds == 0 ? 'Tắt' : '${_s.warningSeconds} giây',
              ),
              onTap: _pickWarning,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.volume_up_outlined),
              title: const Text('Âm thanh'),
              value: _s.soundEnabled,
              onChanged: (v) => _update(_s.copyWith(soundEnabled: v)),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.vibration),
              title: const Text('Rung'),
              value: _s.vibrationEnabled,
              onChanged: (v) => _update(_s.copyWith(vibrationEnabled: v)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.sound.playWarning,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Nghe cảnh báo'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.sound.playEnd,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Nghe kết thúc'),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 32),
            const _Header('Gia hạn'),
            SwitchListTile(
              secondary: const Icon(Icons.more_time_rounded),
              title: const Text('Cho phép gia hạn'),
              subtitle: const Text(
                'Hiện nút cộng thêm thời gian (1 lần mỗi cú đánh)',
              ),
              value: _s.extensionEnabled,
              onChanged: (v) => _update(_s.copyWith(extensionEnabled: v)),
            ),
            ListTile(
              enabled: _s.extensionEnabled,
              leading: const Icon(Icons.add_alarm_outlined),
              title: const Text('Thời gian gia hạn'),
              trailing: _ValueBadge(formatShort(_s.extensionSeconds)),
              onTap: _pickExtension,
            ),
            const Divider(height: 32),
            const _Header('Khác'),
            SwitchListTile(
              secondary: const Icon(Icons.light_mode_outlined),
              title: const Text('Giữ màn hình luôn sáng'),
              value: _s.keepScreenOn,
              onChanged: (v) => _update(_s.copyWith(keepScreenOn: v)),
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Khôi phục mặc định'),
              onTap: () {
                _pickerGen++;
                _update(const TimerSettings());
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _durationPicker() {
    if (_s.mode == TimeMode.seconds) {
      return Row(
        children: [
          Expanded(
            child: _WheelPicker(
              key: ValueKey('sec-only-$_pickerGen'),
              count: _maxSecondsMode,
              initialIndex: _s.durationSeconds.clamp(1, _maxSecondsMode) - 1,
              labelOf: (i) => '${i + 1}',
              onChanged: (i) => _update(_s.copyWith(durationSeconds: i + 1)),
            ),
          ),
          const _UnitLabel('giây'),
          const SizedBox(width: 32),
        ],
      );
    }
    final minutes = _s.durationSeconds ~/ 60;
    final seconds = _s.durationSeconds % 60;
    void set(int m, int s) =>
        _update(_s.copyWith(durationSeconds: math.max(1, m * 60 + s)));
    return Row(
      children: [
        Expanded(
          child: _WheelPicker(
            key: ValueKey('min-$_pickerGen'),
            count: 60,
            initialIndex: minutes.clamp(0, 59),
            labelOf: (i) => i.toString().padLeft(2, '0'),
            onChanged: (i) => set(i, _s.durationSeconds % 60),
          ),
        ),
        const _UnitLabel('phút'),
        Expanded(
          child: _WheelPicker(
            key: ValueKey('sec-$_pickerGen'),
            count: 60,
            initialIndex: seconds,
            labelOf: (i) => i.toString().padLeft(2, '0'),
            onChanged: (i) => set(_s.durationSeconds ~/ 60, i),
          ),
        ),
        const _UnitLabel('giây'),
        const SizedBox(width: 16),
      ],
    );
  }

  Future<void> _pickWarning() async {
    final maxWarn = math.min(_maxWarning, math.max(0, _s.durationSeconds - 1));
    final picked = await _showPickerSheet(
      title: 'Cảnh báo khi còn',
      count: maxWarn + 1,
      initialIndex: _s.warningSeconds.clamp(0, maxWarn),
      labelOf: (i) => i == 0 ? 'Tắt' : '$i giây',
    );
    if (picked != null) _update(_s.copyWith(warningSeconds: picked));
  }

  Future<void> _pickExtension() async {
    final idx = _extensionOptions.indexOf(_s.extensionSeconds);
    final picked = await _showPickerSheet(
      title: 'Thời gian gia hạn',
      count: _extensionOptions.length,
      initialIndex: idx < 0 ? 4 : idx,
      labelOf: (i) => formatShort(_extensionOptions[i]),
    );
    if (picked != null) {
      _update(_s.copyWith(extensionSeconds: _extensionOptions[picked]));
    }
  }

  Future<int?> _showPickerSheet({
    required String title,
    required int count,
    required int initialIndex,
    required String Function(int) labelOf,
  }) {
    var selected = initialIndex;
    return showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(ctx).textTheme.titleMedium),
            SizedBox(
              height: 200,
              child: _WheelPicker(
                count: count,
                initialIndex: initialIndex,
                labelOf: labelOf,
                onChanged: (i) => selected = i,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(selected),
                  child: const Text('Xong'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WheelPicker extends StatefulWidget {
  const _WheelPicker({
    super.key,
    required this.count,
    required this.initialIndex,
    required this.labelOf,
    required this.onChanged,
  });

  final int count;
  final int initialIndex;
  final String Function(int) labelOf;
  final ValueChanged<int> onChanged;

  @override
  State<_WheelPicker> createState() => _WheelPickerState();
}

class _WheelPickerState extends State<_WheelPicker> {
  late final FixedExtentScrollController _controller =
      FixedExtentScrollController(initialItem: widget.initialIndex);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPicker(
      scrollController: _controller,
      itemExtent: 44,
      onSelectedItemChanged: widget.onChanged,
      selectionOverlay: const CupertinoPickerDefaultSelectionOverlay(),
      children: [
        for (var i = 0; i < widget.count; i++)
          Center(
            child: Text(
              widget.labelOf(i),
              style: const TextStyle(
                fontSize: 26,
                color: Colors.white,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _UnitLabel extends StatelessWidget {
  const _UnitLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontSize: 18, color: Colors.white70));
}

class _ValueBadge extends StatelessWidget {
  const _ValueBadge(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}
