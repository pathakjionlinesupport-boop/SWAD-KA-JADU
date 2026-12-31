import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;
import 'package:path_provider/path_provider.dart';

import '../theme/app_theme.dart';

/// Builds a branded banner from an existing dish photo. This is a layout
/// renderer, not an AI image-generation model.
class DishBannerService {
  DishBannerService._();

  static Future<String> create({
    required String dishAsset,
    required String dishName,
    required String headline,
    required String tagline,
  }) async {
    const width = 1080.0;
    const height = 1350.0;
    final raw = await rootBundle.load(dishAsset);
    final codec = await ui.instantiateImageCodec(raw.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    final dish = frame.image;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, const ui.Rect.fromLTWH(0, 0, width, height));
    final bg = ui.Paint()
      ..shader = ui.Gradient.linear(
        ui.Offset(0, 0),
        ui.Offset(width, height),
        [AppTheme.forest, Color(0xFF513247), Color(0xFF211725)],
      );
    canvas.drawRect(const ui.Rect.fromLTWH(0, 0, width, height), bg);

    final glow = ui.Paint()
      ..shader = ui.Gradient.radial(
        const ui.Offset(540, 650),
        570,
        [AppTheme.gold.withOpacity(.24), const ui.Color(0x0024172D)],
      );
    canvas.drawCircle(const ui.Offset(540, 650), 570, glow);

    final borderPaint = ui.Paint()
      ..color = AppTheme.gold.withOpacity(.9)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 5;
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        const ui.Rect.fromLTWH(28, 28, width - 56, height - 56),
        const ui.Radius.circular(38),
      ),
      borderPaint,
    );

    _text(canvas, 'SWAD KA JADU', const ui.Offset(80, 78), 920, 58,
        const ui.Color(0xFFFFE2A6), ui.FontWeight.w900, maxLines: 1);
    _text(canvas, 'THE ART OF PURE VEGETARIAN TASTE',
        const ui.Offset(100, 154), 880, 24, const ui.Color(0xFFFFF8EA),
        ui.FontWeight.w600, maxLines: 1);
    _text(canvas, headline, const ui.Offset(85, 220), 910, 66,
        const ui.Color(0xFFFFFFFF), ui.FontWeight.w900, maxLines: 2);

    const photoRect = ui.Rect.fromLTWH(105, 390, 870, 600);
    final photoRRect = ui.RRect.fromRectAndRadius(
      photoRect,
      const ui.Radius.circular(34),
    );
    canvas.drawRRect(
      photoRRect,
      ui.Paint()..color = const ui.Color(0xFFFFFCF8),
    );
    canvas.save();
    canvas.clipRRect(photoRRect.deflate(12));
    final source = _coverRect(dish.width.toDouble(), dish.height.toDouble(), photoRect.deflate(12));
    canvas.drawImageRect(
      dish,
      source,
      photoRect.deflate(12),
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    canvas.restore();
    canvas.drawRRect(
      photoRRect,
      ui.Paint()
        ..color = AppTheme.gold
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 5,
    );

    _text(canvas, dishName, const ui.Offset(90, 1040), 900, 54,
        const ui.Color(0xFFFFE2A6), ui.FontWeight.w900, maxLines: 1);
    _text(canvas, tagline, const ui.Offset(115, 1120), 850, 32,
        const ui.Color(0xFFFFF8EA), ui.FontWeight.w600, maxLines: 2);
    _text(canvas, 'PURE VEGETARIAN  •  MADE WITH LOVE',
        const ui.Offset(110, 1245), 860, 23, AppTheme.gold,
        ui.FontWeight.w800, maxLines: 1);

    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    image.dispose();
    dish.dispose();
    codec.dispose();
    if (data == null) throw StateError('बैनर PNG तैयार नहीं हो सका।');

    final directory = await getApplicationDocumentsDirectory();
    final output = Directory('${directory.path}/swad_banners');
    await output.create(recursive: true);
    final file = File('${output.path}/swad_banner_${DateTime.now().microsecondsSinceEpoch}.png');
    await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
    return file.path;
  }

  static ui.Rect _coverRect(double imageWidth, double imageHeight, ui.Rect target) {
    final targetRatio = target.width / target.height;
    final imageRatio = imageWidth / imageHeight;
    if (imageRatio > targetRatio) {
      final cropWidth = imageHeight * targetRatio;
      final left = (imageWidth - cropWidth) / 2;
      return ui.Rect.fromLTWH(left, 0, cropWidth, imageHeight);
    }
    final cropHeight = imageWidth / targetRatio;
    final top = (imageHeight - cropHeight) / 2;
    return ui.Rect.fromLTWH(0, top, imageWidth, cropHeight);
  }

  static void _text(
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
          height: 1.18,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
      textAlign: ui.TextAlign.center,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    painter.paint(canvas, ui.Offset(offset.dx + (maxWidth - painter.width) / 2, offset.dy));
  }
}
