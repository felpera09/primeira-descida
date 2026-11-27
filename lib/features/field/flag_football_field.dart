import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/field_spec.dart';
import '../../data/models/play.dart';
import 'play_overlay_painter.dart';

class FlagFootballField extends StatelessWidget {
  const FlagFootballField({
    super.key,
    required this.options,
    this.play,
    this.selectedPlayerId,
    this.selectedZoneId,
    this.draftPoints = const [],
    this.draftKind,
    this.draftColor,
    this.draftZone,
    this.interactive = true,
    this.editorEnabled = false,
    this.padding = const EdgeInsets.all(28),
    this.onTapYards,
    this.onPanStartYards,
    this.onPanUpdateYards,
    this.onPanEnd,
    this.livePositions,
    this.ballYards,
    this.showRouteActions = false,
    this.onConfirmRoute,
    this.onCancelRoute,
  });

  final FieldViewOptions options;
  final Play? play;
  final String? selectedPlayerId;
  final String? selectedZoneId;
  final List<Offset> draftPoints;
  final RouteKind? draftKind;
  final Color? draftColor;
  final CoverageZone? draftZone;
  final bool interactive;
  final bool editorEnabled;
  final EdgeInsets padding;
  final ValueChanged<Offset>? onTapYards;
  final ValueChanged<Offset>? onPanStartYards;
  final ValueChanged<Offset>? onPanUpdateYards;
  final VoidCallback? onPanEnd;
  final Map<String, Offset>? livePositions;
  final Offset? ballYards;
  final bool showRouteActions;
  final VoidCallback? onConfirmRoute;
  final VoidCallback? onCancelRoute;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = Size(
          math.max(constraints.maxWidth, 1.0),
          math.max(constraints.maxHeight, 1.0),
        );

        final scale = options.displayScale.clamp(0.4, 1.0);
        // Encaixa no espaço disponível respeitando a proporção do campo.
        var height = available.height * scale;
        var width = height * options.aspectRatio;
        if (width > available.width) {
          width = available.width * scale;
          height = width / options.aspectRatio;
        }
        if (height > available.height) {
          height = available.height * scale;
          width = height * options.aspectRatio;
        }

        final canvas = SizedBox(
          width: width,
          height: height,
          child: Padding(
            padding: padding,
            child: _FieldSurface(
              options: options,
              play: play,
              selectedPlayerId: selectedPlayerId,
              selectedZoneId: selectedZoneId,
              draftZone: draftZone,
              draftPoints: draftPoints,
              draftKind: draftKind,
              draftColor: draftColor,
              editorEnabled: editorEnabled,
              onTapYards: onTapYards,
              onPanStartYards: onPanStartYards,
              onPanUpdateYards: onPanUpdateYards,
              onPanEnd: onPanEnd,
              livePositions: livePositions,
              ballYards: ballYards,
              showRouteActions: showRouteActions,
              onConfirmRoute: onConfirmRoute,
              onCancelRoute: onCancelRoute,
            ),
          ),
        );

        if (!interactive) {
          return Center(child: canvas);
        }

        return InteractiveViewer(
          minScale: 0.7,
          maxScale: 4,
          panEnabled: !editorEnabled,
          scaleEnabled: !editorEnabled,
          boundaryMargin: const EdgeInsets.all(80),
          child: Center(child: canvas),
        );
      },
    );
  }
}

class _FieldSurface extends StatelessWidget {
  const _FieldSurface({
    required this.options,
    required this.play,
    required this.selectedPlayerId,
    required this.selectedZoneId,
    required this.draftZone,
    required this.draftPoints,
    required this.draftKind,
    required this.draftColor,
    required this.editorEnabled,
    required this.onTapYards,
    required this.onPanStartYards,
    required this.onPanUpdateYards,
    required this.onPanEnd,
    required this.livePositions,
    required this.ballYards,
    required this.showRouteActions,
    required this.onConfirmRoute,
    required this.onCancelRoute,
  });

  final FieldViewOptions options;
  final Play? play;
  final String? selectedPlayerId;
  final String? selectedZoneId;
  final CoverageZone? draftZone;
  final List<Offset> draftPoints;
  final RouteKind? draftKind;
  final Color? draftColor;
  final bool editorEnabled;
  final ValueChanged<Offset>? onTapYards;
  final ValueChanged<Offset>? onPanStartYards;
  final ValueChanged<Offset>? onPanUpdateYards;
  final VoidCallback? onPanEnd;
  final Map<String, Offset>? livePositions;
  final Offset? ballYards;
  final bool showRouteActions;
  final VoidCallback? onConfirmRoute;
  final VoidCallback? onCancelRoute;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final geom = FieldGeometry(size: constraints.biggest, options: options);
        final showActions =
            showRouteActions &&
            draftPoints.length >= 2 &&
            onConfirmRoute != null;
        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: FlagFieldPainter(options: options),
              child: const SizedBox.expand(),
            ),
            if (play != null)
              CustomPaint(
                painter: PlayOverlayPainter(
                  play: play!,
                  options: options,
                  selectedPlayerId: selectedPlayerId,
                  selectedZoneId: selectedZoneId,
                  draftPoints: draftPoints,
                  draftKind: draftKind,
                  draftColor: draftColor,
                  draftZone: draftZone,
                  livePositions: livePositions,
                  ballYards: ballYards,
                ),
                child: const SizedBox.expand(),
              ),
            if (editorEnabled)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  onTapYards?.call(geom.toYards(details.localPosition));
                },
                onPanStart: (details) {
                  onPanStartYards?.call(geom.toYards(details.localPosition));
                },
                onPanUpdate: (details) {
                  onPanUpdateYards?.call(geom.toYards(details.localPosition));
                },
                onPanEnd: (_) => onPanEnd?.call(),
                onPanCancel: onPanEnd,
              ),
            if (showActions)
              _RouteActions(
                anchor: geom.toLocal(draftPoints.last.dx, draftPoints.last.dy),
                bounds: constraints.biggest,
                onConfirm: onConfirmRoute!,
                onCancel: onCancelRoute ?? () {},
              ),
          ],
        );
      },
    );
  }
}

class _RouteActions extends StatelessWidget {
  const _RouteActions({
    required this.anchor,
    required this.bounds,
    required this.onConfirm,
    required this.onCancel,
  });

  final Offset anchor;
  final Size bounds;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final left = (anchor.dx + 8)
        .clamp(4.0, math.max(4.0, bounds.width - 108))
        .toDouble();
    final top = (anchor.dy - 20)
        .clamp(4.0, math.max(4.0, bounds.height - 52))
        .toDouble();
    return Positioned(
      left: left,
      top: top,
      child: Material(
        color: const Color(0xF0111827),
        elevation: 8,
        borderRadius: BorderRadius.circular(22),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Manter rota',
              visualDensity: VisualDensity.compact,
              onPressed: onConfirm,
              icon: const Icon(Icons.check_rounded, color: TaticsColors.route),
            ),
            IconButton(
              tooltip: 'Descartar rota',
              visualDensity: VisualDensity.compact,
              onPressed: onCancel,
              icon: const Icon(Icons.close_rounded, color: TaticsColors.pass),
            ),
          ],
        ),
      ),
    );
  }
}

class FlagFieldPainter extends CustomPainter {
  FlagFieldPainter({required this.options});

  final FieldViewOptions options;

  static const _turfA = Color(0xFF168A40);
  static const _turfB = Color(0xFF127536);
  static const _endZoneA = Color(0xFF0C5A2A);
  static const _endZoneB = Color(0xFF0A4C24);
  static const _line = Color(0xFFF7F7F2);
  static const _noRun = Color(0xE6E0B445);
  static const _pylon = Color(0xFFFF7A18);
  static const _shadow = Color(0x66000000);

  FieldGeometry _geom(Size size) => FieldGeometry(size: size, options: options);

  @override
  void paint(Canvas canvas, Size size) {
    final spec = options.spec;
    final field = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(field, const Radius.circular(10));

    canvas.drawRRect(rrect.shift(const Offset(0, 5)), Paint()..color = _shadow);

    canvas.save();
    canvas.clipRRect(rrect);

    _paintStripes(canvas, field, spec);
    _paintEndZones(canvas, field, spec);
    if (options.showNoRunZones) {
      _paintNoRunZones(canvas, field, spec);
    }
    _paintLines(canvas, field, spec);
    if (options.showYardTicks) {
      _paintYardTicks(canvas, field, spec);
    }
    if (options.showYardNumbers) {
      _paintYardNumbers(canvas, field, spec);
    }
    _paintMidfieldMark(canvas, field, spec);
    _paintEndZoneLettering(canvas, field, spec);

    canvas.restore();

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = _line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    _paintPylons(canvas, field, spec);
  }

  void _paintStripes(Canvas canvas, Rect field, FlagFieldSpec spec) {
    final start = (options.viewTopYards / 5).floor() * 5.0;
    final end = options.viewTopYards + options.viewLengthYards;
    var stripeIndex = (start / 5).round();
    for (var yards = start; yards < end; yards += 5) {
      final top = _y(field, spec, yards);
      final bottom = _y(field, spec, yards + 5);
      canvas.drawRect(
        Rect.fromLTRB(field.left, top, field.right, bottom + 0.5),
        Paint()..color = stripeIndex.isEven ? _turfA : _turfB,
      );
      stripeIndex++;
    }
  }

  void _paintEndZones(Canvas canvas, Rect field, FlagFieldSpec spec) {
    _paintEndZoneBody(
      canvas,
      Rect.fromLTRB(
        field.left,
        _y(field, spec, 0),
        field.right,
        _y(field, spec, FlagFieldSpec.endZoneYards),
      ),
    );
    _paintEndZoneBody(
      canvas,
      Rect.fromLTRB(
        field.left,
        _y(field, spec, FlagFieldSpec.lengthYards - FlagFieldSpec.endZoneYards),
        field.right,
        _y(field, spec, FlagFieldSpec.lengthYards),
      ),
    );
  }

  void _paintEndZoneBody(Canvas canvas, Rect rect) {
    if (rect.height <= 0) return;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, const [
          _endZoneA,
          _endZoneB,
        ]),
    );

    final paint = Paint()
      ..color = const Color(0x14FFFFFF)
      ..strokeWidth = 2;
    for (
      var x = rect.left - rect.height;
      x < rect.right + rect.height;
      x += 14
    ) {
      canvas.drawLine(
        Offset(x, rect.top),
        Offset(x + rect.height, rect.bottom),
        paint,
      );
    }
  }

  void _paintNoRunZones(Canvas canvas, Rect field, FlagFieldSpec spec) {
    const zones = <(double, double)>[(10, 15), (30, 35), (35, 40), (55, 60)];

    for (final zone in zones) {
      final rect = Rect.fromLTRB(
        field.left,
        _y(field, spec, zone.$1),
        field.right,
        _y(field, spec, zone.$2),
      );
      if (rect.height <= 1) continue;
      canvas.drawRect(rect, Paint()..color = _noRun.withValues(alpha: 0.22));

      final hatch = Paint()
        ..color = _noRun.withValues(alpha: 0.35)
        ..strokeWidth = 1.4;
      canvas.save();
      canvas.clipRect(rect);
      for (var x = rect.left - rect.height; x < rect.right + 8; x += 10) {
        canvas.drawLine(
          Offset(x, rect.top),
          Offset(x + rect.height, rect.bottom),
          hatch,
        );
      }
      canvas.restore();

      canvas.drawRect(
        rect,
        Paint()
          ..color = _noRun.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );

      _paintText(
        canvas,
        'NO RUN',
        rect.center,
        fontSize: math.max(8.0, field.width * 0.035),
        color: const Color(0xFFF8E7A4),
        weight: FontWeight.w800,
        letterSpacing: 1.6,
      );
    }
  }

  void _paintLines(Canvas canvas, Rect field, FlagFieldSpec spec) {
    final thin = Paint()
      ..color = _line.withValues(alpha: 0.78)
      ..strokeWidth = 1.2;
    final mid = Paint()
      ..color = _line
      ..strokeWidth = 1.8;
    final thick = Paint()
      ..color = _line
      ..strokeWidth = 2.6;

    final start = (options.viewTopYards / 5).ceil() * 5.0;
    final end = options.viewTopYards + options.viewLengthYards;
    for (var yards = start; yards <= end; yards += 5) {
      if (yards <= 0 || yards >= FlagFieldSpec.lengthYards) continue;
      final y = _y(field, spec, yards);
      final isGoal = yards == 10 || yards == 60;
      final isMid = yards == 35;
      final paint = isGoal || isMid ? thick : (yards % 10 == 0 ? mid : thin);
      canvas.drawLine(Offset(field.left, y), Offset(field.right, y), paint);
    }
  }

  void _paintYardTicks(Canvas canvas, Rect field, FlagFieldSpec spec) {
    final paint = Paint()
      ..color = _line.withValues(alpha: 0.7)
      ..strokeWidth = 1.1;
    final tick = _dx(field, spec, 1.1);
    final start = options.viewTopYards.ceilToDouble();
    final end = options.viewTopYards + options.viewLengthYards;

    for (var yards = start; yards < end; yards += 1) {
      if (yards % 5 == 0) continue;
      final y = _y(field, spec, yards);
      canvas.drawLine(
        Offset(field.left, y),
        Offset(field.left + tick, y),
        paint,
      );
      canvas.drawLine(
        Offset(field.right - tick, y),
        Offset(field.right, y),
        paint,
      );
    }
  }

  void _paintYardNumbers(Canvas canvas, Rect field, FlagFieldSpec spec) {
    const fromGoal = [10.0, 20.0];
    final fontSize = math.max(11.0, field.width * 0.07);
    final inset = _dx(field, spec, 3.2);

    void drawPair(double fromTopGoal) {
      final yYards = FlagFieldSpec.endZoneYards + fromTopGoal;
      if (yYards < options.viewTopYards - 1 ||
          yYards > options.viewTopYards + options.viewLengthYards + 1) {
        return;
      }
      final y = _y(field, spec, yYards);
      final label = fromTopGoal.toInt().toString();
      _paintText(
        canvas,
        label,
        Offset(field.left + inset, y),
        fontSize: fontSize,
        weight: FontWeight.w800,
        color: _line.withValues(alpha: 0.92),
      );
      _paintText(
        canvas,
        label,
        Offset(field.right - inset, y),
        fontSize: fontSize,
        weight: FontWeight.w800,
        color: _line.withValues(alpha: 0.92),
      );
    }

    for (final n in fromGoal) {
      drawPair(n);
      drawPair(FlagFieldSpec.playingFieldYards - n);
    }
  }

  void _paintMidfieldMark(Canvas canvas, Rect field, FlagFieldSpec spec) {
    final midYards =
        FlagFieldSpec.endZoneYards + FlagFieldSpec.midfieldFromGoalYards;
    if (midYards < options.viewTopYards ||
        midYards > options.viewTopYards + options.viewLengthYards) {
      return;
    }
    final center = Offset(field.center.dx, _y(field, spec, midYards));
    final radius = field.width * 0.11;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = _line.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      center,
      radius * 0.78,
      Paint()
        ..color = const Color(0x33000000)
        ..style = PaintingStyle.fill,
    );

    _paintText(
      canvas,
      'FLAG',
      center.translate(0, -radius * 0.16),
      fontSize: math.max(9.0, radius * 0.38),
      weight: FontWeight.w900,
      letterSpacing: 1.4,
    );
    _paintText(
      canvas,
      '5v5',
      center.translate(0, radius * 0.28),
      fontSize: math.max(8.0, radius * 0.28),
      weight: FontWeight.w700,
      color: const Color(0xFFE8C97A),
      letterSpacing: 1.2,
    );
  }

  void _paintEndZoneLettering(Canvas canvas, Rect field, FlagFieldSpec spec) {
    final fontSize = math.max(12.0, field.width * 0.09);
    final topCenter = Offset(
      field.center.dx,
      _y(field, spec, FlagFieldSpec.endZoneYards / 2),
    );
    final bottomCenter = Offset(
      field.center.dx,
      _y(
        field,
        spec,
        FlagFieldSpec.lengthYards - FlagFieldSpec.endZoneYards / 2,
      ),
    );

    canvas.save();
    canvas.translate(topCenter.dx, topCenter.dy);
    canvas.rotate(math.pi);
    _paintText(
      canvas,
      'END ZONE',
      Offset.zero,
      fontSize: fontSize,
      weight: FontWeight.w900,
      letterSpacing: 3,
      color: _line.withValues(alpha: 0.88),
    );
    canvas.restore();

    _paintText(
      canvas,
      'END ZONE',
      bottomCenter,
      fontSize: fontSize,
      weight: FontWeight.w900,
      letterSpacing: 3,
      color: _line.withValues(alpha: 0.88),
    );
  }

  void _paintPylons(Canvas canvas, Rect field, FlagFieldSpec spec) {
    final geom = _geom(field.size);
    bool visible(double yYards) {
      return yYards >= options.viewTopYards - 0.5 &&
          yYards <= options.viewTopYards + options.viewLengthYards + 0.5;
    }

    final goalTop = FlagFieldSpec.endZoneYards;
    final goalBottom = FlagFieldSpec.lengthYards - FlagFieldSpec.endZoneYards;
    final points = <Offset>[
      if (visible(0)) geom.toLocal(0, 0),
      if (visible(0)) geom.toLocal(spec.widthYards, 0),
      if (visible(goalTop)) geom.toLocal(0, goalTop),
      if (visible(goalTop)) geom.toLocal(spec.widthYards, goalTop),
      if (visible(goalBottom)) geom.toLocal(0, goalBottom),
      if (visible(goalBottom)) geom.toLocal(spec.widthYards, goalBottom),
      if (visible(FlagFieldSpec.lengthYards))
        geom.toLocal(0, FlagFieldSpec.lengthYards),
      if (visible(FlagFieldSpec.lengthYards))
        geom.toLocal(spec.widthYards, FlagFieldSpec.lengthYards),
    ];

    final size = math.max(5.0, field.width * 0.018);
    for (final point in points) {
      final path = Path()
        ..moveTo(point.dx, point.dy - size)
        ..lineTo(point.dx + size * 0.7, point.dy + size * 0.55)
        ..lineTo(point.dx - size * 0.7, point.dy + size * 0.55)
        ..close();
      canvas.drawPath(path, Paint()..color = _pylon);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xAA000000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset center, {
    required double fontSize,
    FontWeight weight = FontWeight.w700,
    Color color = _line,
    double letterSpacing = 0,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: weight,
          letterSpacing: letterSpacing,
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

  double _y(Rect field, FlagFieldSpec spec, double yards) {
    return field.top +
        ((yards - options.viewTopYards) / options.viewLengthYards) *
            field.height;
  }

  double _dx(Rect field, FlagFieldSpec spec, double yards) {
    return (yards / spec.widthYards) * field.width;
  }

  @override
  bool shouldRepaint(covariant FlagFieldPainter oldDelegate) {
    return oldDelegate.options.showNoRunZones != options.showNoRunZones ||
        oldDelegate.options.showYardNumbers != options.showYardNumbers ||
        oldDelegate.options.showYardTicks != options.showYardTicks ||
        oldDelegate.options.widthYards != options.widthYards ||
        oldDelegate.options.viewTopYards != options.viewTopYards ||
        oldDelegate.options.viewLengthYards != options.viewLengthYards;
  }
}
