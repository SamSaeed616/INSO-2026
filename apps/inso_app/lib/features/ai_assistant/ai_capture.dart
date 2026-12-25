import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'ai_redact_mask.dart';

const aiImageByteLimit = 350000;
final aiCaptureBoundaryKey = GlobalKey();

Future<Uint8List?> captureAiScreen() async {
  try {
    await WidgetsBinding.instance.endOfFrame;
    final target = aiCaptureBoundaryKey.currentContext?.findRenderObject();
    if (target is! RenderRepaintBoundary ||
        !target.hasSize ||
        target.size.isEmpty) {
      return null;
    }
    final masks = <Rect>[];
    for (final key in aiMaskKeys.toList()) {
      final mask = key.currentContext?.findRenderObject();
      if (mask is! RenderBox || !mask.attached || !mask.hasSize) continue;
      final transform = mask.getTransformTo(target);
      final rect = MatrixUtils.transformRect(
        transform,
        Offset.zero & mask.size,
      );
      if (!rect.isFinite) return null;
      masks.add(rect.inflate(4));
    }
    final initial = math.min(
      1.0,
      math.min(1024 / target.size.width, 1536 / target.size.height),
    );
    for (final scale in [1.0, .7, .48]) {
      final ratio = initial * scale;
      final source = await target.toImage(pixelRatio: ratio);
      try {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)
          ..drawImage(source, Offset.zero, Paint());
        for (final mask in masks) {
          final rect = Rect.fromLTRB(
            mask.left * ratio,
            mask.top * ratio,
            mask.right * ratio,
            mask.bottom * ratio,
          );
          // A fully opaque rectangle covers even corners, with an opaque rounded border.
          final paint = Paint()..color = const Color(0xff10131c);
          canvas.drawRect(rect, paint);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect.inflate(2), const Radius.circular(4)),
            paint,
          );
        }
        final picture = recorder.endRecording();
        try {
          final composited = await picture.toImage(source.width, source.height);
          try {
            final data = await composited.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (data != null && data.lengthInBytes < aiImageByteLimit) {
              return data.buffer.asUint8List(
                data.offsetInBytes,
                data.lengthInBytes,
              );
            }
          } finally {
            composited.dispose();
          }
        } finally {
          picture.dispose();
        }
      } finally {
        source.dispose();
      }
    }
  } catch (_) {
    // Browser renderers can reject readback; structured context remains usable.
  }
  return null;
}
