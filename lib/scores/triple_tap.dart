import 'package:flutter/material.dart';

/// Nhận biết nháy 3 lần liên tiếp (mỗi lần cách nhau không quá [interval]).
class TripleTapDetector extends StatefulWidget {
  const TripleTapDetector({
    super.key,
    required this.child,
    required this.onTripleTap,
    this.onLongPress,
    this.onPartialTap,
    this.interval = const Duration(milliseconds: 450),
  });

  final Widget child;
  final VoidCallback onTripleTap;
  final VoidCallback? onLongPress;

  /// Gọi khi người dùng chỉ nháy 1–2 lần rồi dừng (dùng để hiện gợi ý).
  final VoidCallback? onPartialTap;
  final Duration interval;

  @override
  State<TripleTapDetector> createState() => _TripleTapDetectorState();
}

class _TripleTapDetectorState extends State<TripleTapDetector> {
  int _count = 0;
  DateTime? _last;
  int _generation = 0;

  void _onTap() {
    final now = DateTime.now();
    if (_last == null || now.difference(_last!) > widget.interval) _count = 0;
    _last = now;
    _count++;
    final gen = ++_generation;
    if (_count >= 3) {
      _count = 0;
      _last = null;
      widget.onTripleTap();
      return;
    }
    if (widget.onPartialTap != null) {
      Future.delayed(widget.interval + const Duration(milliseconds: 50), () {
        if (mounted && gen == _generation && _count > 0) {
          _count = 0;
          widget.onPartialTap!();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _onTap,
      onLongPress: widget.onLongPress,
      child: widget.child,
    );
  }
}
