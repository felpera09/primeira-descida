import 'package:flutter/material.dart';

import '../../data/models/play.dart';

class PlayFrame {
  const PlayFrame({required this.positions, this.ball});

  final Map<String, Offset> positions;
  final Offset? ball;
}

abstract final class PlayPlayback {
  static const throwStart = 0.52;
  static const throwEnd = 0.84;

  static FieldPlayer? quarterback(Play play) {
    for (final player in play.players) {
      if (player.label.toUpperCase() == 'QB') return player;
    }
    return null;
  }

  static FieldPlayer? primaryTarget(Play play) {
    for (final player in play.players) {
      if (player.isPrimary) return player;
    }
    return null;
  }

  static PlayFrame at(Play play, double t) {
    final progress = Curves.easeInOut.transform(t.clamp(0.0, 1.0));
    final positions = <String, Offset>{
      for (final player in play.players) player.id: player.yards,
    };

    for (final route in play.routes) {
      if (route.kind != RouteKind.route ||
          route.playerId == null ||
          route.points.length < 2) {
        continue;
      }
      positions[route.playerId!] = along(route.points, progress);
    }

    Offset? ball;
    final qb = quarterback(play);
    final target = primaryTarget(play);
    if (qb != null && target != null && qb.id != target.id && t >= throwStart) {
      final from = _playerAt(play, qb, throwStart);
      final to = positions[target.id] ?? target.yards;
      final ballT = ((t - throwStart) / (throwEnd - throwStart)).clamp(
        0.0,
        1.0,
      );
      ball = Offset.lerp(from, to, Curves.easeIn.transform(ballT));
    }

    return PlayFrame(positions: positions, ball: ball);
  }

  static Offset _playerAt(Play play, FieldPlayer player, double t) {
    final progress = Curves.easeInOut.transform(t.clamp(0.0, 1.0));
    for (final route in play.routes) {
      if (route.kind == RouteKind.route &&
          route.playerId == player.id &&
          route.points.length >= 2) {
        return along(route.points, progress);
      }
    }
    return player.yards;
  }

  static Offset along(List<Offset> points, double t) {
    if (points.isEmpty) return Offset.zero;
    if (points.length == 1 || t <= 0) return points.first;
    if (t >= 1) return points.last;

    var total = 0.0;
    final lengths = <double>[];
    for (var i = 1; i < points.length; i++) {
      final length = (points[i] - points[i - 1]).distance;
      lengths.add(length);
      total += length;
    }
    if (total == 0) return points.last;

    var remain = t * total;
    for (var i = 1; i < points.length; i++) {
      final length = lengths[i - 1];
      if (remain <= length) {
        final u = length == 0 ? 1.0 : remain / length;
        return Offset.lerp(points[i - 1], points[i], u)!;
      }
      remain -= length;
    }
    return points.last;
  }
}
