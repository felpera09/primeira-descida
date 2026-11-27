import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/field_spec.dart';
import '../../data/models/play.dart';

class PlayOverlayPainter extends CustomPainter {
  PlayOverlayPainter({
    required this.play,
    required this.options,
    this.selectedPlayerId,
    this.selectedZoneId,
    this.draftPoints = const [],
    this.draftKind,
    this.draftColor,
    this.draftZone,
    this.livePositions,
    this.ballYards,
  });

  final Play play;
  final FieldViewOptions options;
  final String? selectedPlayerId;
  final String? selectedZoneId;
  final List<Offset> draftPoints;
  final RouteKind? draftKind;
  final Color? draftColor;
  final CoverageZone? draftZone;
  final Map<String, Offset>? livePositions;
  final Offset? ballYards;

  @override
  void paint(Canvas canvas, Size size) {
    final geom = FieldGeometry(size: size, options: options);
    _paintLos(canvas, geom);
    for (final zone in play.zones) {
      _paintZone(canvas, geom, zone, zone.id == selectedZoneId);
    }
    if (draftZone != null) {
      _paintZone(canvas, geom, draftZone!, true);
    }
    for (final player in play.players.where(
      (item) => item.side == TeamSide.defense,
    )) {
      final live = livePositions?[player.id];
      final drawn = live == null
          ? player
          : player.copyWith(x: live.dx, y: live.dy);
      _paintPlayer(canvas, geom, drawn, player.id == selectedPlayerId);
    }
    for (final route in play.routes) {
      if (ballYards != null && route.kind == RouteKind.pass) continue;
      _paintStroke(canvas, geom, route.points, route.kind);
    }
    if (draftPoints.length >= 2) {
      _paintStroke(canvas, geom, draftPoints, draftKind ?? RouteKind.route);
    } else if (draftPoints.length == 1) {
      _paintHandle(
        canvas,
        geom.toLocal(draftPoints.first.dx, draftPoints.first.dy),
      );
    }
    for (final player in play.players.where(
      (item) => item.side == TeamSide.offense,
    )) {
      final live = livePositions?[player.id];
      final drawn = live == null
          ? player
          : player.copyWith(x: live.dx, y: live.dy);
      _paintPlayer(canvas, geom, drawn, player.id == selectedPlayerId);
    }
    if (ballYards != null) {
      _paintFootball(canvas, geom.toLocal(ballYards!.dx, ballYards!.dy));
    }
  }

  void _paintLos(Canvas canvas, FieldGeometry geom) {
    final left = geom.toLocal(0, play.losYards);
    final right = geom.toLocal(geom.spec.widthYards, play.losYards);
    canvas.drawLine(
      left,
      right,
      Paint()
        ..color = const Color(0xFFFFC14A)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.butt,
    );
    _paintLabel(
      canvas,
      'LOS',
      left.translate(geom.yardToDx(1.6), -10),
      fontSize: math.max(9, geom.yardToDx(1.1)),
      color: const Color(0xFFFFC14A),
    );
  }

  void _paintStroke(
    Canvas canvas,
    FieldGeometry geom,
    List<Offset> points,
    RouteKind kind,
  ) {
    if (points.length < 2) return;
    final locals = [
      for (final point in points) geom.toLocal(point.dx, point.dy),
    ];
    final path = Path()..moveTo(locals.first.dx, locals.first.dy);
    for (var i = 1; i < locals.length; i++) {
      path.lineTo(locals[i].dx, locals[i].dy);
    }

    final ink = switch (kind) {
      RouteKind.route => TaticsColors.route,
      RouteKind.pass => TaticsColors.pass,
      RouteKind.man => TaticsColors.manCoverage,
    };
    final paint = Paint()
      ..color = ink
      ..strokeWidth = kind == RouteKind.pass ? 2.4 : 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (kind == RouteKind.pass) {
      _drawDashedPath(canvas, path, paint);
      _paintFootball(canvas, locals[locals.length ~/ 2]);
    } else if (kind == RouteKind.man) {
      _drawDashedPath(canvas, path, paint);
    } else {
      canvas.drawPath(path, paint);
    }
    _paintArrow(canvas, locals[locals.length - 2], locals.last, ink);
  }

  void _paintPlayer(
    Canvas canvas,
    FieldGeometry geom,
    FieldPlayer player,
    bool selected,
  ) {
    final center = geom.toLocal(player.x, player.y);
    final radius = geom.yardToDx(0.98);

    if (selected) {
      canvas.drawCircle(
        center,
        radius + 5,
        Paint()
          ..color = const Color(0xFFFFC14A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    final defense = player.side == TeamSide.defense;
    final fill = defense ? player.color.withValues(alpha: 0.48) : player.color;
    final stroke = defense
        ? Colors.white.withValues(alpha: 0.55)
        : Colors.white;
    final labelColor = defense
        ? Colors.white.withValues(alpha: 0.85)
        : Colors.white;

    if (player.side == TeamSide.offense) {
      canvas.drawCircle(center, radius, Paint()..color = fill);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    } else {
      final rect = RRect.fromRectAndRadius(
        Rect.fromCircle(center: center, radius: radius),
        const Radius.circular(4),
      );
      canvas.drawRRect(rect, Paint()..color = fill);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    _paintLabel(
      canvas,
      player.label,
      center,
      fontSize: math.max(7, radius * 0.78),
      color: labelColor,
    );

    if (player.isPrimary) {
      _paintStar(canvas, center.translate(radius * 0.85, -radius * 0.85), 6);
    }
    if (player.coverage.isNotEmpty && !defense) {
      _paintLabel(
        canvas,
        player.coverage,
        center.translate(0, radius + 9),
        fontSize: math.max(8, radius * 0.48),
        color: const Color(0xFFE8C97A),
      );
    }
  }

  void _paintZone(
    Canvas canvas,
    FieldGeometry geom,
    CoverageZone zone,
    bool selected,
  ) {
    final center = geom.toLocal(zone.x, zone.y);
    final rect = Rect.fromCenter(
      center: center,
      width: geom.yardToDx(zone.rx * 2),
      height: geom.yardToDy(zone.ry * 2),
    );
    canvas.drawOval(rect, Paint()..color = const Color(0x66C9A227));
    canvas.drawOval(
      rect,
      Paint()
        ..color = selected ? const Color(0xFFFFC14A) : const Color(0xE6E8C97A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 2.6 : 1.8,
    );
    _paintLabel(
      canvas,
      zone.label,
      center,
      fontSize: math.max(9, geom.yardToDx(1.05)),
      color: const Color(0xFFFFF3C4),
    );
  }

  void _paintStar(Canvas canvas, Offset center, double r) {
    final path = Path();
    for (var i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + i * 4 * math.pi / 5;
      final point = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFC14A));
  }

  void _paintFootball(Canvas canvas, Offset center) {
    final rect = Rect.fromCenter(center: center, width: 16, height: 9);
    canvas.drawOval(rect, Paint()..color = const Color(0xFF6B3A1F));
    canvas.drawOval(
      rect,
      Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      Offset(rect.left + 4, center.dy),
      Offset(rect.right - 4, center.dy),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 1.2,
    );
  }

  void _paintArrow(Canvas canvas, Offset from, Offset to, Color color) {
    final angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    const size = 11.0;
    final path = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(
        to.dx - size * math.cos(angle - 0.45),
        to.dy - size * math.sin(angle - 0.45),
      )
      ..lineTo(
        to.dx - size * math.cos(angle + 0.45),
        to.dy - size * math.sin(angle + 0.45),
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _paintHandle(Canvas canvas, Offset center) {
    canvas.drawCircle(center, 5, Paint()..color = Colors.white);
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      const dash = 8.0;
      const gap = 6.0;
      while (distance < metric.length) {
        final next = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gap;
      }
    }
  }

  void _paintLabel(
    Canvas canvas,
    String text,
    Offset center, {
    required double fontSize,
    required Color color,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(covariant PlayOverlayPainter oldDelegate) => true;
}
