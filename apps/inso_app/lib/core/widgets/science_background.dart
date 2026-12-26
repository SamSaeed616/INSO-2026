import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Full-bleed scientific backdrop: graph grid, spectrum glows, orbital
/// contours and sparse data points. Static (no ticker) so scrolling stays
/// smooth; it repaints only when theme or size changes.
class ScienceBackdrop extends StatelessWidget {
  const ScienceBackdrop({super.key, required this.child, this.intense = false});

  final Widget child;
  final bool intense;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _SciencePainter(dark: dark, intense: intense),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _SciencePainter extends CustomPainter {
  const _SciencePainter({required this.dark, required this.intense});

  final bool dark;
  final bool intense;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Base wash: deep ink in dark, warm paper in light — never flat.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [
                  Color(0xff050914),
                  Color(0xff081426),
                  Color(0xff0a1030),
                  Color(0xff070b18),
                ]
              : const [
                  Color(0xfff6f1e7),
                  Color(0xffeef4fb),
                  Color(0xffe9eefb),
                  Color(0xfff7f3ea),
                ],
          stops: const [0, .38, .72, 1],
        ).createShader(rect),
    );

    // Spectrum glows.
    final glows = <(Offset, Color, double)>[
      (
        Offset(size.width * .82, size.height * .08),
        const Color(0xff2563eb),
        size.width * .52,
      ),
      (
        Offset(size.width * .12, size.height * .22),
        const Color(0xff06b6d4),
        size.width * .42,
      ),
      (
        Offset(size.width * .68, size.height * .86),
        const Color(0xff7c3aed),
        size.width * .48,
      ),
      (
        Offset(size.width * .04, size.height * .94),
        const Color(0xffd97706),
        size.width * .34,
      ),
    ];
    for (final (center, color, radius) in glows) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: dark ? (intense ? .30 : .20) : .14),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    // Graph-paper grid, fading toward the bottom.
    final gridPaint = Paint()
      ..strokeWidth = 1
      ..color = (dark ? Colors.white : const Color(0xff1e3a5f)).withValues(
        alpha: dark ? .045 : .055,
      );
    const step = 44.0;
    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Orbital contours top-end and bottom-start.
    final contour = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = (dark ? const Color(0xff7aa7ff) : const Color(0xff2563eb))
          .withValues(alpha: dark ? .16 : .13);
    void orbits(Offset center, double scale) {
      for (var i = 0; i < 4; i++) {
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(-.55 + i * .36);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: scale * (1 + i * .28),
            height: scale * .42 * (1 + i * .28),
          ),
          contour,
        );
        canvas.restore();
      }
      canvas.drawCircle(
        center,
        4,
        Paint()..color = contour.color.withValues(alpha: .8),
      );
    }

    orbits(
      Offset(size.width * .88, size.height * .14),
      math.min(300, size.width * .34),
    );
    orbits(
      Offset(size.width * .06, size.height * .88),
      math.min(240, size.width * .28),
    );

    // Sparse measurement points with faint connecting trace.
    final trace = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = (dark ? const Color(0xff67e8f9) : const Color(0xff0891b2))
          .withValues(alpha: dark ? .22 : .18);
    final path = Path();
    for (var i = 0; i <= 24; i++) {
      final x = size.width * i / 24;
      final y =
          size.height * .78 + math.sin(i * .75) * 26 - i * size.height * .004;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      if (i % 4 == 0) {
        canvas.drawCircle(Offset(x, y), 2.6, Paint()..color = trace.color);
      }
    }
    canvas.drawPath(path, trace);
  }

  @override
  bool shouldRepaint(covariant _SciencePainter old) =>
      dark != old.dark || intense != old.intense;
}

/// Section band that fills the width with a tinted, bordered surface so
/// pages never feel like text floating on an empty background.
class SectionBand extends StatelessWidget {
  const SectionBand({super.key, required this.child, this.tint});

  final Widget child;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            (tint ?? scheme.primary).withValues(alpha: dark ? .13 : .09),
            scheme.surface.withValues(alpha: dark ? .55 : .72),
          ],
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(28),
        child: child,
      ),
    );
  }
}
