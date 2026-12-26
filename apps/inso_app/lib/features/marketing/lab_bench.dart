import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/l10n/locale.dart';
import '../../core/physics/attenuation_engine.dart';

/// A physical bench for the attenuation experiment: source, absorber slab
/// whose visual thickness follows the slider, gamma rays that thin out as
/// they cross the material, and a detector that glows with the count rate.
class LabBench extends StatelessWidget {
  const LabBench({
    super.key,
    required this.material,
    required this.thickness,
    required this.rate,
  });

  final Absorber material;
  final double thickness;
  final double rate;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: dark
              ? const [Color(0xff0a1628), Color(0xff0d1b33)]
              : const [Color(0xffeaf2fd), Color(0xfff3ecdd)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 10),
        child: Column(
          spacing: 4,
          children: [
            SizedBox(
              height: 118,
              child: CustomPaint(
                painter: _BenchPainter(
                  material: material,
                  thickness: thickness,
                  rate: rate,
                  primary: t.colorScheme.primary,
                  secondary: t.colorScheme.secondary,
                  tertiary: t.colorScheme.tertiary,
                  dark: dark,
                ),
                child: const SizedBox.expand(),
              ),
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      tr(context, 'Cs-137 source', 'مصدر Cs-137'),
                      textAlign: TextAlign.center,
                      style: t.textTheme.labelMedium,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      tr(context, 'Absorber', 'المادة الماصة'),
                      textAlign: TextAlign.center,
                      style: t.textTheme.labelMedium,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      tr(context, 'Detector', 'الكاشف'),
                      textAlign: TextAlign.center,
                      style: t.textTheme.labelMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BenchPainter extends CustomPainter {
  const _BenchPainter({
    required this.material,
    required this.thickness,
    required this.rate,
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.dark,
  });

  final Absorber material;
  final double thickness;
  final double rate;
  final Color primary, secondary, tertiary;
  final bool dark;

  Color get _slabColor => switch (material) {
    Absorber.lead => const Color(0xff64748b),
    Absorber.aluminum => const Color(0xff94a3b8),
    Absorber.concrete => const Color(0xffa8a29e),
    Absorber.water => const Color(0xff38bdf8),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * .5;
    final benchY = size.height - 12;
    // Bench rail with ruler ticks.
    final rail = Paint()
      ..color = primary.withValues(alpha: .45)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(8, benchY), Offset(size.width - 8, benchY), rail);
    for (var i = 0; i <= 20; i++) {
      final x = 8 + (size.width - 16) * i / 20;
      canvas.drawLine(
        Offset(x, benchY),
        Offset(x, benchY - (i % 5 == 0 ? 8 : 4)),
        rail..strokeWidth = 1,
      );
    }

    final source = Offset(size.width * .14, y);
    final slabWidth = (14 + thickness * 16).clamp(14.0, 72.0);
    final slab = Rect.fromCenter(
      center: Offset(size.width * .5, y),
      width: slabWidth,
      height: 86,
    );
    final detector = Rect.fromCenter(
      center: Offset(size.width * .87, y),
      width: 44,
      height: 96,
    );

    // Gamma rays: dense before the slab, sparse after it. The surviving
    // fraction follows the measured rate so the picture teaches the physics.
    final survive = (rate / 220).clamp(.04, 1.0);
    final ray = Paint()
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 9; i++) {
      final dy = (i - 4) * 9.0;
      ray.color = secondary.withValues(alpha: .85);
      canvas.drawLine(
        Offset(source.dx + 22, y + dy * .3),
        Offset(slab.left, y + dy),
        ray,
      );
      if (i / 9 < survive) {
        ray.color = secondary.withValues(alpha: .35 + .5 * survive);
        canvas.drawLine(
          Offset(slab.right, y + dy),
          Offset(detector.left, y + dy * .55),
          ray,
        );
      }
      // Absorbed photons scatter inside the slab.
      if (i % 3 == 0) {
        canvas.drawCircle(
          Offset(slab.left + slab.width * (.25 + .18 * i % .6), y + dy * .8),
          2.2,
          Paint()..color = tertiary.withValues(alpha: .8),
        );
      }
    }

    // Source housing + nucleus.
    canvas.drawCircle(
      source,
      25,
      Paint()..color = primary.withValues(alpha: dark ? .22 : .16),
    );
    canvas.drawCircle(
      source,
      25,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = primary.withValues(alpha: .8),
    );
    for (var i = 0; i < 3; i++) {
      canvas.save();
      canvas.translate(source.dx, source.dy);
      canvas.rotate(i * math.pi / 3 + .4);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 40, height: 15),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = primary.withValues(alpha: .75),
      );
      canvas.restore();
    }
    canvas.drawCircle(source, 5, Paint()..color = primary);
    // Collimator opening.
    canvas.drawRect(
      Rect.fromLTWH(source.dx + 20, y - 16, 7, 32),
      Paint()..color = primary.withValues(alpha: .55),
    );

    // Absorber slab with material tint and edge shading.
    canvas.drawRRect(
      RRect.fromRectAndRadius(slab, const Radius.circular(8)),
      Paint()
        ..shader = LinearGradient(
          colors: [
            _slabColor.withValues(alpha: .95),
            _slabColor.withValues(alpha: .55),
          ],
        ).createShader(slab),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(slab, const Radius.circular(8)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = _slabColor,
    );

    // Detector with glow proportional to count rate.
    canvas.drawCircle(
      detector.center,
      30 + 22 * survive,
      Paint()..color = secondary.withValues(alpha: .10 + .16 * survive),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(detector, const Radius.circular(14)),
      Paint()..color = secondary.withValues(alpha: dark ? .20 : .14),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(detector, const Radius.circular(14)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = secondary,
    );
    canvas.drawCircle(
      detector.center,
      6 + 4 * survive,
      Paint()..color = secondary,
    );
    // Detector stand.
    canvas.drawLine(
      Offset(detector.center.dx, detector.bottom),
      Offset(detector.center.dx, benchY),
      rail..strokeWidth = 2,
    );
    canvas.drawLine(
      Offset(slab.center.dx, slab.bottom),
      Offset(slab.center.dx, benchY),
      rail,
    );
  }

  @override
  bool shouldRepaint(covariant _BenchPainter old) =>
      material != old.material ||
      thickness != old.thickness ||
      rate != old.rate ||
      dark != old.dark;
}
