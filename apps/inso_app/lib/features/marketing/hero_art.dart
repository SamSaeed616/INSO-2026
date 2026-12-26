import 'dart:math' as math;
import 'package:flutter/material.dart';

class OrbitalField extends StatefulWidget {
  const OrbitalField({super.key, required this.child});
  final Widget child;
  @override
  State<OrbitalField> createState() => _OrbitalFieldState();
}

class _OrbitalFieldState extends State<OrbitalField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _phase = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 30),
  );
  final _pointer = ValueNotifier(Offset.zero);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _phase.stop();
      _pointer.value = Offset.zero;
    } else if (!_phase.isAnimating) {
      _phase.repeat();
    }
  }

  @override
  void dispose() {
    _phase.dispose();
    _pointer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return MouseRegion(
      onHover: (e) {
        if (MediaQuery.disableAnimationsOf(context)) return;
        // Quantize pointer movement so the decorative painter does not
        // repaint for every sub-pixel mouse event.
        final next = Offset(
          (e.localPosition.dx / 18).round() * 18,
          (e.localPosition.dy / 18).round() * 18,
        );
        if (next != _pointer.value) _pointer.value = next;
      },
      onExit: (_) => _pointer.value = Offset.zero,
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _FieldPainter(_phase, _pointer, dark),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _FieldPainter extends CustomPainter {
  _FieldPainter(this.phase, this.pointer, this.dark)
    : super(repaint: Listenable.merge([phase, pointer]));
  final Animation<double> phase;
  final ValueNotifier<Offset> pointer;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final shift = pointer.value == Offset.zero
        ? Offset.zero
        : (pointer.value - size.center(Offset.zero)) * .035;
    final origin = Offset(size.width * .77, size.height * .36) + shift;
    for (final (center, color, r) in [
      (origin, const Color(0xff0057ff), size.width * .45),
      (
        Offset(size.width * .27, size.height * .18),
        const Color(0xff06b6d4),
        size.width * .43,
      ),
      (
        Offset(size.width * .91, size.height * .95),
        const Color(0xff6d28d9),
        size.width * .42,
      ),
      (
        Offset(size.width * .03, size.height * .95),
        const Color(0xffd97706),
        size.width * .27,
      ),
    ]) {
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: dark ? .20 : .095),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );
    }
    final ink = Paint()
      ..color = const Color(0xff488cfb).withValues(alpha: dark ? .21 : .15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 6; i++) {
      final path = Path();
      for (var x = 0.0; x <= size.width; x += 26) {
        final y =
            size.height * .65 +
            i * 14 +
            math.sin(x * .009 + i * .34 + phase.value * 2 * math.pi) * 16;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, ink);
    }
    for (final a in [-.67, .72]) {
      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      canvas.rotate(a);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: math.min(320, size.width * .68),
          height: 115,
        ),
        ink,
      );
      canvas.restore();
    }
    ink.style = PaintingStyle.fill;
    canvas.drawCircle(origin, 5, ink);
  }

  @override
  bool shouldRepaint(_FieldPainter oldDelegate) => oldDelegate.dark != dark;
}
