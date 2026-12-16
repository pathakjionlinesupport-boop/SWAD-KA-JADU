import 'dart:io';
import 'dart:ui' as ui;

import 'package:path_provider/path_provider.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

/// Creates an offline, high-resolution illustrated poster for the Draft Box.
/// This is vector artwork, not a photorealistic image-generation model.
class PosterDraftService {
  PosterDraftService._();

  static Future<String> createPoster({
    required String title,
    required String headline,
    required String message,
    required String theme,
  }) async {
    const width = 1080.0;
    const height = 1350.0;
    final palette = _palette(theme);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, const ui.Rect.fromLTWH(0, 0, width, height));

    final background = ui.Paint()
      ..shader = ui.Gradient.linear(
        const ui.Offset(0, 0),
        const ui.Offset(width, height),
        [palette.background, palette.deep],
      );
    canvas.drawRect(const ui.Rect.fromLTWH(0, 0, width, height), background);

    final glow = ui.Paint()
      ..shader = ui.Gradient.radial(
        const ui.Offset(540, 475),
        510,
        [palette.glow.withOpacity(0.72), palette.glow.withOpacity(0)],
      );
    canvas.drawCircle(const ui.Offset(540, 475), 510, glow);

    _drawDecorations(canvas, palette, theme);
    _drawText(canvas, 'स्वाद का जादू', const ui.Offset(90, 92), 900, 64,
        palette.accent, ui.FontWeight.bold, maxLines: 1);
    _drawText(canvas, title, const ui.Offset(100, 205), 880, 42,
        const ui.Color(0xFFFFF8E8), ui.FontWeight.w600, maxLines: 2);
    _drawText(canvas, headline, const ui.Offset(95, 390), 890, 78,
        const ui.Color(0xFFFFFFFF), ui.FontWeight.bold, maxLines: 3);
    _drawText(canvas, message, const ui.Offset(120, 720), 840, 43,
        const ui.Color(0xFFFFF4DC), ui.FontWeight.w500, maxLines: 4);
    _drawText(canvas, 'हरिद्वार की पावन नगरी में आपका स्वागत है',
        const ui.Offset(85, 1190), 910, 34, palette.accent,
        ui.FontWeight.bold, maxLines: 2);

    final border = ui.Paint()
      ..color = palette.accent.withOpacity(0.85)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 5;
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        const ui.Rect.fromLTWH(28, 28, width - 56, height - 56),
        const ui.Radius.circular(34),
      ),
      border,
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    image.dispose();
    if (bytes == null) throw StateError('पोस्टर की तस्वीर तैयार नहीं हो सकी।');

    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory('${documents.path}/swad_posters');
    await directory.create(recursive: true);
    final file = File('${directory.path}/poster_${DateTime.now().microsecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
    return file.path;
  }

  static void _drawDecorations(ui.Canvas canvas, _PosterPalette palette, String theme) {
    final accent = ui.Paint()..color = palette.accent.withOpacity(0.25);
    final line = ui.Paint()
      ..color = palette.accent.withOpacity(0.68)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = ui.StrokeCap.round;

    if (theme == 'food') {
      canvas.drawCircle(const ui.Offset(540, 555), 190, accent);
      canvas.drawCircle(const ui.Offset(540, 555), 150, line);
      canvas.drawCircle(const ui.Offset(540, 555), 95, accent);
      for (var i = 0; i < 7; i++) {
        final x = 410.0 + i * 43;
        canvas.drawCircle(ui.Offset(x, 555 + (i.isEven ? -22 : 22)), 13, line);
      }
    } else {
      final temple = ui.Path()
        ..moveTo(300, 570)
        ..lineTo(390, 475)
        ..lineTo(465, 350)
        ..lineTo(540, 225)
        ..lineTo(615, 350)
        ..lineTo(690, 475)
        ..lineTo(780, 570)
        ..close();
      canvas.drawPath(temple, accent);
      canvas.drawPath(temple, line);
      final body = ui.Paint()..color = palette.accent.withOpacity(0.18);
      canvas.drawRect(const ui.Rect.fromLTWH(350, 570, 380, 210), body);
      canvas.drawRect(const ui.Rect.fromLTWH(350, 570, 380, 210), line);
      for (var i = 0; i < 5; i++) {
        final x = 385.0 + i * 76;
        canvas.drawLine(ui.Offset(x, 590), ui.Offset(x, 770), line);
      }
    }

    final river = ui.Path()
      ..moveTo(0, 890)
      ..cubicTo(220, 820, 330, 980, 540, 900)
      ..cubicTo(760, 815, 870, 990, 1080, 900)
      ..lineTo(1080, 1120)
      ..lineTo(0, 1120)
      ..close();
    final riverPaint = ui.Paint()..color = palette.river.withOpacity(0.42);
    canvas.drawPath(river, riverPaint);
    final wave = ui.Path()
      ..moveTo(0, 955)
      ..cubicTo(220, 890, 340, 1035, 540, 955)
      ..cubicTo(760, 875, 870, 1035, 1080, 955);
    canvas.drawPath(wave, line);
    canvas.drawCircle(const ui.Offset(850, 180), 52, accent);
  }

  static void _drawText(
    ui.Canvas canvas,
    String value,
    ui.Offset offset,
    double maxWidth,
    double fontSize,
    ui.Color color,
    ui.FontWeight weight, {
    int maxLines = 2,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: weight,
          height: 1.25,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
      textAlign: ui.TextAlign.center,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    painter.paint(canvas, ui.Offset(offset.dx + (maxWidth - painter.width) / 2, offset.dy));
  }

  static _PosterPalette _palette(String theme) {
    switch (theme) {
      case 'temple':
        return const _PosterPalette(
          background: ui.Color(0xFF572516),
          deep: ui.Color(0xFF1F1726),
          glow: ui.Color(0xFFFFB347),
          accent: ui.Color(0xFFFFD58A),
          river: ui.Color(0xFFB86C39),
        );
      case 'food':
        return const _PosterPalette(
          background: ui.Color(0xFF783D1D),
          deep: ui.Color(0xFF2C1820),
          glow: ui.Color(0xFFFFC15A),
          accent: ui.Color(0xFFFFE0A0),
          river: ui.Color(0xFFB66C32),
        );
      case 'festival':
        return const _PosterPalette(
          background: ui.Color(0xFF39245F),
          deep: ui.Color(0xFF171B3C),
          glow: ui.Color(0xFFE6A5FF),
          accent: ui.Color(0xFFFFE1A5),
          river: ui.Color(0xFF8767B5),
        );
      default:
        return const _PosterPalette(
          background: ui.Color(0xFF075B75),
          deep: ui.Color(0xFF082D4B),
          glow: ui.Color(0xFF8BE0D2),
          accent: ui.Color(0xFFFFD98E),
          river: ui.Color(0xFF48C4C7),
        );
    }
  }
}

class _PosterPalette {
  const _PosterPalette({
    required this.background,
    required this.deep,
    required this.glow,
    required this.accent,
    required this.river,
  });

  final ui.Color background;
  final ui.Color deep;
  final ui.Color glow;
  final ui.Color accent;
  final ui.Color river;
}
