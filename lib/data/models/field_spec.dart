import 'package:flutter/material.dart';

/// Dimensões oficiais de um campo de flag football 5v5 (NFL FLAG).
class FlagFieldSpec {
  const FlagFieldSpec({this.widthYards = 30});

  /// Largura padrão de torneio: 30 jardas. Algumas ligas usam 25.
  final double widthYards;

  /// Comprimento total, incluindo as duas end zones de 10 jardas.
  static const double lengthYards = 70;
  static const double endZoneYards = 10;
  static const double playingFieldYards = 50;
  static const double noRunZoneYards = 5;
  static const double midfieldFromGoalYards = 25;

  double get aspectRatio => widthYards / lengthYards;

  FlagFieldSpec copyWith({double? widthYards}) {
    return FlagFieldSpec(widthYards: widthYards ?? this.widthYards);
  }
}

class FieldViewOptions {
  const FieldViewOptions({
    this.showNoRunZones = true,
    this.showYardNumbers = true,
    this.showYardTicks = true,
    this.widthYards = 30,
    this.viewTopYards = 0,
    this.viewLengthYards = FlagFieldSpec.lengthYards,
    this.displayScale = 1,
  });

  /// Recorte em volta da linha de scrimmage (~30 jardas de altura).
  const FieldViewOptions.editor({
    this.showNoRunZones = false,
    this.showYardNumbers = true,
    this.showYardTicks = true,
    this.widthYards = 30,
    this.displayScale = 0.82,
  }) : viewTopYards = 32,
       viewLengthYards = 30;

  /// Recorte perto da LOS — miniaturas e PDF wrist coach.
  const FieldViewOptions.playFocus({
    this.showNoRunZones = false,
    this.showYardNumbers = true,
    this.showYardTicks = true,
    this.widthYards = 30,
    this.displayScale = 1,
  }) : viewTopYards = 32,
       viewLengthYards = 30;

  final bool showNoRunZones;
  final bool showYardNumbers;
  final bool showYardTicks;
  final double widthYards;
  final double viewTopYards;
  final double viewLengthYards;
  final double displayScale;

  FlagFieldSpec get spec => FlagFieldSpec(widthYards: widthYards);

  double get aspectRatio => widthYards / viewLengthYards;

  FieldViewOptions copyWith({
    bool? showNoRunZones,
    bool? showYardNumbers,
    bool? showYardTicks,
    double? widthYards,
    double? viewTopYards,
    double? viewLengthYards,
    double? displayScale,
  }) {
    return FieldViewOptions(
      showNoRunZones: showNoRunZones ?? this.showNoRunZones,
      showYardNumbers: showYardNumbers ?? this.showYardNumbers,
      showYardTicks: showYardTicks ?? this.showYardTicks,
      widthYards: widthYards ?? this.widthYards,
      viewTopYards: viewTopYards ?? this.viewTopYards,
      viewLengthYards: viewLengthYards ?? this.viewLengthYards,
      displayScale: displayScale ?? this.displayScale,
    );
  }
}

/// Conversão entre jardas do campo e pixels do canvas.
class FieldGeometry {
  const FieldGeometry({required this.size, required this.options});

  final Size size;
  final FieldViewOptions options;

  FlagFieldSpec get spec => options.spec;
  Rect get field => Offset.zero & size;

  Offset toLocal(double xYards, double yYards) {
    return Offset(
      (xYards / spec.widthYards) * size.width,
      ((yYards - options.viewTopYards) / options.viewLengthYards) * size.height,
    );
  }

  Offset toYards(Offset local) {
    final nx = (local.dx / size.width).clamp(0.0, 1.0);
    final ny = (local.dy / size.height).clamp(0.0, 1.0);
    return Offset(
      nx * spec.widthYards,
      options.viewTopYards + ny * options.viewLengthYards,
    );
  }

  double yardToDx(double yards) => (yards / spec.widthYards) * size.width;

  double yardToDy(double yards) =>
      (yards / options.viewLengthYards) * size.height;
}
