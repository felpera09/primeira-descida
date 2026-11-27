import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/models/field_spec.dart';
import '../../data/models/play.dart';

enum ExportLayout { onePerPage, fourPerPage, wristband }

/// Tamanhos padrão de encarte para wrist coach (área de impressão).
enum WristbandSize {
  adulto(
    'Adulto',
    widthCm: 13.3,
    heightCm: 8.2,
    hint: '12,0×6,3 a 13,3×8,2 cm · até ~60 jogadas',
  ),
  juvenil(
    'Juvenil',
    widthCm: 12.7,
    heightCm: 7.0,
    hint: '12,7×7,0 cm · até ~36 jogadas',
  ),
  infantil(
    'Infantil',
    widthCm: 10.1,
    heightCm: 7.6,
    hint: '9,5×5,7 a 10,1×7,6 cm · até ~20 jogadas',
  );

  const WristbandSize(
    this.label, {
    required this.widthCm,
    required this.heightCm,
    required this.hint,
  });

  final String label;
  final double widthCm;
  final double heightCm;
  final String hint;

  PdfPageFormat get pageFormat => PdfPageFormat(
    widthCm * PdfPageFormat.cm,
    heightCm * PdfPageFormat.cm,
    marginAll: 6,
  );
}

/// Cartões de jogada para impressão: 1 por página, 4 por página ou wristband.
abstract final class WristCoachPdf {
  static const wristPlayCounts = <int>[2, 4, 6, 8, 9, 12, 16];

  static Future<void> export({
    required String playbookName,
    required List<Play> plays,
    ExportLayout layout = ExportLayout.wristband,
    bool routeCards = false,
    WristbandSize wristbandSize = WristbandSize.adulto,
    int playsPerPage = 6,
  }) async {
    if (plays.isEmpty) return;
    final doc = pw.Document();
    final font = PdfFont.helveticaBold(doc.document);
    final perPage = switch (layout) {
      ExportLayout.onePerPage => 1,
      ExportLayout.fourPerPage => 4,
      ExportLayout.wristband => playsPerPage.clamp(1, 24),
    };
    final columns = switch (layout) {
      ExportLayout.onePerPage => 1,
      ExportLayout.fourPerPage => 2,
      ExportLayout.wristband => _wristColumns(perPage),
    };
    final format = layout == ExportLayout.wristband
        ? wristbandSize.pageFormat
        : PdfPageFormat.a4;
    final margin = layout == ExportLayout.wristband ? 6.0 : 16.0;
    final titleSize = layout == ExportLayout.wristband
        ? (perPage >= 12 ? 5.5 : 7.0)
        : 11.0;
    final spacing = layout == ExportLayout.wristband ? 3.0 : 8.0;

    for (var page = 0; page < plays.length; page += perPage) {
      final slice = plays.sublist(page, math.min(page + perPage, plays.length));
      final rows = math.max(1, (slice.length / columns).ceil());
      final aspect = (columns / rows) * (format.height / format.width) * 0.92;
      doc.addPage(
        pw.Page(
          pageFormat: format,
          margin: pw.EdgeInsets.all(margin),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Text(
                  playbookName.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: titleSize,
                    fontWeight: pw.FontWeight.bold,
                    letterSpacing: 1.1,
                    color: PdfColor.fromHex('1E3A5F'),
                  ),
                ),
                pw.SizedBox(height: layout == ExportLayout.wristband ? 3 : 6),
                pw.Expanded(
                  child: pw.GridView(
                    crossAxisCount: columns,
                    childAspectRatio: layout == ExportLayout.onePerPage
                        ? 0.72
                        : aspect.clamp(0.55, 1.6),
                    crossAxisSpacing: spacing,
                    mainAxisSpacing: spacing,
                    children: [
                      for (final play in slice)
                        routeCards
                            ? _scriptCell(play, layout, perPage: perPage)
                            : _playCell(
                                play,
                                font,
                                compact:
                                    layout == ExportLayout.wristband &&
                                    perPage >= 9,
                              ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    await Printing.layoutPdf(
      onLayout: (format) => doc.save(),
      name: 'jogadas-${_slug(playbookName)}.pdf',
    );
  }

  static int _wristColumns(int perPage) {
    if (perPage <= 1) return 1;
    if (perPage == 2) return 2;
    if (perPage <= 6) return 3;
    if (perPage <= 12) return 4;
    return 4;
  }

  static pw.Widget _scriptCell(
    Play play,
    ExportLayout layout, {
    int perPage = 6,
  }) {
    final fontSize = switch (layout) {
      ExportLayout.onePerPage => 16.0,
      ExportLayout.fourPerPage => 12.0,
      ExportLayout.wristband =>
        perPage >= 12
            ? 5.5
            : perPage >= 9
            ? 6.5
            : 8.0,
    };
    final titleSize = fontSize + 2;
    return pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(8, 6, 8, 8),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: PdfColor.fromHex('1E3A5F'), width: 1.1),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Text(
            play.name,
            maxLines: 1,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: titleSize,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('1E3A5F'),
            ),
          ),
          if (play.formation.trim().isNotEmpty) ...[
            pw.SizedBox(height: 2),
            pw.Text(
              play.formation.trim(),
              maxLines: 1,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: fontSize,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('334155'),
              ),
            ),
          ],
          pw.SizedBox(height: 3),
          pw.Divider(color: PdfColor.fromHex('D5DDE6'), thickness: 0.6),
          pw.SizedBox(height: 4),
          pw.Expanded(
            child: pw.Text(
              play.script.trim().isEmpty ? ' ' : play.script,
              style: pw.TextStyle(
                fontSize: fontSize,
                height: 1.35,
                color: PdfColors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _playCell(Play play, PdfFont font, {bool compact = false}) {
    final titleSize = compact ? 6.5 : 9.0;
    return pw.Container(
      padding: pw.EdgeInsets.fromLTRB(
        compact ? 3 : 6,
        compact ? 2 : 5,
        compact ? 3 : 6,
        compact ? 3 : 6,
      ),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: PdfColor.fromHex('D5DDE6'), width: 0.8),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            play.name,
            maxLines: 1,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: titleSize,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('1E3A5F'),
            ),
          ),
          pw.SizedBox(height: compact ? 2 : 4),
          pw.Expanded(
            child: pw.LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints?.maxWidth ?? 140;
                final height = constraints?.maxHeight ?? 110;
                return pw.CustomPaint(
                  size: PdfPoint(width, height),
                  painter: (canvas, size) =>
                      _paintPlay(canvas, size, play, font),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static void _paintPlay(
    PdfGraphics canvas,
    PdfPoint size,
    Play play,
    PdfFont font,
  ) {
    const options = FieldViewOptions.playFocus(
      showNoRunZones: false,
      showYardNumbers: false,
      showYardTicks: false,
    );
    final geom = _PdfGeom(Size(size.x, size.y), options);
    final line = math.max(0.6, size.x * 0.004);

    canvas
      ..setFillColor(PdfColors.white)
      ..drawRect(0, 0, size.x, size.y)
      ..fillPath();

    canvas
      ..setStrokeColor(PdfColor.fromHex('E6EDF3'))
      ..setLineWidth(line);
    final start = (options.viewTopYards / 5).ceil() * 5.0;
    final end = options.viewTopYards + options.viewLengthYards;
    for (var yards = start; yards <= end; yards += 5) {
      final y = geom.toLocal(0, yards).dy;
      canvas.drawLine(0, y, size.x, y);
    }
    canvas.strokePath();

    canvas
      ..setStrokeColor(PdfColor.fromHex('C5D0DC'))
      ..setLineWidth(line)
      ..drawRect(0.6, 0.6, size.x - 1.2, size.y - 1.2)
      ..strokePath();

    final los = geom.toLocal(0, play.losYards);
    final losEnd = geom.toLocal(options.widthYards, play.losYards);
    canvas
      ..setStrokeColor(PdfColor.fromHex('1E3A5F'))
      ..setLineWidth(math.max(1.1, size.x * 0.008))
      ..drawLine(los.dx, los.dy, losEnd.dx, losEnd.dy)
      ..strokePath();

    for (final zone in play.zones) {
      final c = geom.toLocal(zone.x, zone.y);
      final w = geom.dx(zone.rx * 2);
      final h = geom.dy(zone.ry * 2);
      canvas
        ..setFillColor(const PdfColor(0.12, 0.45, 0.75, 0.12))
        ..drawEllipse(c.dx, c.dy, w / 2, h / 2)
        ..fillPath()
        ..setStrokeColor(PdfColor.fromHex('3B82C4'))
        ..setLineWidth(0.6)
        ..drawEllipse(c.dx, c.dy, w / 2, h / 2)
        ..strokePath();
      _paintLabel(
        canvas,
        font,
        zone.label,
        c,
        math.max(5.0, size.x * 0.035),
        PdfColor.fromHex('1E3A5F'),
      );
    }

    void paintPlayer(FieldPlayer player, {required bool shaded}) {
      final c = geom.toLocal(player.x, player.y);
      final r = math.max(5.2, size.x * 0.032);
      final argb = player.color.toARGB32();
      final fill = shaded
          ? PdfColor(
              ((argb >> 16) & 0xff) / 255,
              ((argb >> 8) & 0xff) / 255,
              (argb & 0xff) / 255,
              0.32,
            )
          : PdfColor.fromInt(argb);
      canvas
        ..setFillColor(fill)
        ..setStrokeColor(
          shaded ? const PdfColor(1, 1, 1, 0.4) : PdfColors.white,
        )
        ..setLineWidth(math.max(0.8, r * 0.12));
      if (player.side == TeamSide.offense) {
        canvas
          ..drawEllipse(c.dx, c.dy, r, r)
          ..fillAndStrokePath();
      } else {
        canvas
          ..drawRect(c.dx - r * 0.86, c.dy - r * 0.86, r * 1.72, r * 1.72)
          ..fillAndStrokePath();
      }
      _paintLabel(
        canvas,
        font,
        player.label,
        c,
        r * 0.78,
        shaded ? const PdfColor(1, 1, 1, 0.7) : _inkOn(player.color),
      );
    }

    for (final player in play.players.where(
      (item) => item.side == TeamSide.defense,
    )) {
      paintPlayer(player, shaded: true);
    }

    for (final route in play.routes) {
      if (route.points.length < 2) continue;
      final points = [
        for (final point in route.points) geom.toLocal(point.dx, point.dy),
      ];
      final ink = switch (route.kind) {
        RouteKind.pass => PdfColor.fromHex('E11D48'),
        RouteKind.man => PdfColor.fromHex('0284C7'),
        RouteKind.route => PdfColor.fromHex('111827'),
      };
      final width = route.kind == RouteKind.route
          ? math.max(1.35, size.x * 0.011)
          : math.max(0.9, size.x * 0.007);
      canvas
        ..setStrokeColor(ink)
        ..setFillColor(ink)
        ..setLineWidth(width)
        ..setLineCap(PdfLineCap.round)
        ..setLineJoin(PdfLineJoin.round);
      if (route.kind != RouteKind.route) {
        canvas.setLineDashPattern([2.2, 1.6]);
      }
      canvas.moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        canvas.lineTo(point.dx, point.dy);
      }
      canvas.strokePath();
      canvas.setLineDashPattern([]);
      _paintArrow(canvas, points[points.length - 2], points.last, width * 3.2);
    }

    for (final player in play.players.where(
      (item) => item.side == TeamSide.offense,
    )) {
      paintPlayer(player, shaded: false);
    }
  }

  static void _paintArrow(
    PdfGraphics canvas,
    Offset from,
    Offset to,
    double size,
  ) {
    final dx = to.dx - from.dx;
    final dy = to.dy - from.dy;
    final length = math.sqrt(dx * dx + dy * dy);
    if (length < 0.8) return;
    final ux = dx / length;
    final uy = dy / length;
    final px = -uy;
    final py = ux;
    final tip = size.clamp(4.0, 14.0);
    canvas
      ..moveTo(to.dx, to.dy)
      ..lineTo(
        to.dx - ux * tip + px * tip * 0.42,
        to.dy - uy * tip + py * tip * 0.42,
      )
      ..lineTo(
        to.dx - ux * tip - px * tip * 0.42,
        to.dy - uy * tip - py * tip * 0.42,
      )
      ..closePath()
      ..fillPath();
  }

  static void _paintLabel(
    PdfGraphics canvas,
    PdfFont font,
    String text,
    Offset center,
    double fontSize,
    PdfColor color,
  ) {
    final label = text.length > 3 ? text.substring(0, 3) : text;
    final metrics = font.stringMetrics(label) * fontSize;
    canvas
      ..setFillColor(color)
      ..drawString(
        font,
        fontSize,
        label,
        center.dx - metrics.advanceWidth / 2,
        center.dy - metrics.ascent * 0.32,
      );
  }

  static PdfColor _inkOn(Color background) {
    final argb = background.toARGB32();
    final r = ((argb >> 16) & 0xff) / 255;
    final g = ((argb >> 8) & 0xff) / 255;
    final b = (argb & 0xff) / 255;
    final luminance = 0.299 * r + 0.587 * g + 0.114 * b;
    return luminance > 0.62 ? PdfColors.black : PdfColors.white;
  }

  static String _slug(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }
}

class _PdfGeom {
  _PdfGeom(this.size, this.options);

  final Size size;
  final FieldViewOptions options;

  Offset toLocal(double xYards, double yYards) {
    final x = (xYards / options.widthYards) * size.width;
    final yTop =
        ((yYards - options.viewTopYards) / options.viewLengthYards) *
        size.height;
    return Offset(x, size.height - yTop);
  }

  double dx(double yards) => (yards / options.widthYards) * size.width;
  double dy(double yards) => (yards / options.viewLengthYards) * size.height;
}
