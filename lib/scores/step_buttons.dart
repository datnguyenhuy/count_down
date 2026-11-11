import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Nút bấm 1 lần thì chạy [onStep] 1 lần; nhấn giữ thì lặp lại, càng giữ lâu càng nhanh.
class HoldRepeatButton extends StatefulWidget {
  const HoldRepeatButton({
    super.key,
    required this.onStep,
    required this.child,
  });

  final VoidCallback onStep;
  final Widget child;

  @override
  State<HoldRepeatButton> createState() => _HoldRepeatButtonState();
}

class _HoldRepeatButtonState extends State<HoldRepeatButton> {
  Timer? _timer;
  bool _pressed = false;

  void _start() {
    setState(() => _pressed = true);
    widget.onStep();
    HapticFeedback.selectionClick();
    var interval = 300;
    void schedule() {
      _timer = Timer(Duration(milliseconds: interval), () {
        widget.onStep();
        HapticFeedback.selectionClick();
        interval = (interval * 0.8).clamp(60, 300).round();
        schedule();
      });
    }

    _timer = Timer(const Duration(milliseconds: 400), schedule);
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    if (mounted && _pressed) setState(() => _pressed = false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // GestureDetector rỗng giành cú chạm, để ô nhập bên dưới không bị focus/bật bàn phím.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      onLongPress: () {},
      child: Listener(
        onPointerDown: (_) => _start(),
        onPointerUp: (_) => _stop(),
        onPointerCancel: (_) => _stop(),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 80),
          opacity: _pressed ? 0.5 : 1,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Cặp nút ▲▼ xếp dọc, gọn để đặt bên phải ô nhập điểm.
class StepArrows extends StatelessWidget {
  const StepArrows({super.key, required this.onStep, this.width = 34});

  final ValueChanged<int> onStep;
  final double width;

  @override
  Widget build(BuildContext context) {
    Widget arrow(IconData icon, int delta) => Expanded(
      child: HoldRepeatButton(
        onStep: () => onStep(delta),
        child: SizedBox(
          width: width,
          child: Icon(icon, size: 24, color: Colors.white),
        ),
      ),
    );

    return Container(
      width: width,
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: Colors.white24)),
      ),
      child: Column(
        children: [
          arrow(Icons.keyboard_arrow_up_rounded, 1),
          arrow(Icons.keyboard_arrow_down_rounded, -1),
        ],
      ),
    );
  }
}

/// Cộng [delta] vào số trong [controller]; ô trống thì tính từ [emptyBase].
void stepController(
  TextEditingController controller,
  int delta, {
  int emptyBase = 0,
}) {
  final t = controller.text.replaceAll(' ', '').replaceAll('+', '');
  final current = t.isEmpty ? emptyBase : (int.tryParse(t) ?? emptyBase);
  final next = current + delta;
  final text = next > 0 ? '+$next' : '$next';
  controller.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
}
