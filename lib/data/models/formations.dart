import 'package:flutter/material.dart';

import 'ids.dart';
import 'play.dart';

enum OffenseFormation {
  spread('Spread'),
  bunch('Bunch'),
  trips('Trips'),
  stack('Stack'),
  fiveWr('Five WR');

  const OffenseFormation(this.label);
  final String label;

  /// Ordem das posições no cartão de wrist coach.
  List<String> get positions => switch (this) {
    OffenseFormation.spread => const ['X', 'S', 'C', 'Z', 'QB'],
    OffenseFormation.bunch => const ['X', 'S', 'C', 'Z', 'QB'],
    OffenseFormation.trips => const ['C', 'X', 'S', 'Z', 'QB'],
    OffenseFormation.stack => const ['X', 'C', 'S', 'Z', 'QB'],
    OffenseFormation.fiveWr => const ['X', 'S', 'C', 'QB', 'Z'],
  };

  static Color colorFor(String label) {
    return switch (label) {
      'X' => const Color(0xFFC53030),
      'Z' => const Color(0xFF2F9E44),
      'S' => const Color(0xFFDD6B20),
      'C' => const Color(0xFF2B6CB0),
      'QB' => const Color(0xFFE7C15A),
      _ => const Color(0xFF334155),
    };
  }

  static OffenseFormation byLabel(String label) {
    for (final formation in OffenseFormation.values) {
      if (formation.label == label) return formation;
    }
    return OffenseFormation.spread;
  }

  List<FieldPlayer> buildOffense({double los = 55}) {
    FieldPlayer player(String label, Color color, double x, double y) {
      return FieldPlayer(
        id: newId(),
        side: TeamSide.offense,
        label: label,
        color: color,
        x: x,
        y: y,
      );
    }

    const center = Color(0xFF2B6CB0);
    const qb = Color(0xFFE7C15A);
    const xColor = Color(0xFFC53030);
    const zColor = Color(0xFF2F9E44);
    const sColor = Color(0xFFDD6B20);

    const back = 2.3;
    return switch (this) {
      OffenseFormation.spread => [
        player('X', xColor, 4.8, los),
        player('S', sColor, 9.4, los),
        player('C', center, 15, los),
        player('Z', zColor, 25.2, los),
        player('QB', qb, 15, los + back),
      ],
      OffenseFormation.bunch => [
        player('X', xColor, 11.7, los),
        player('S', sColor, 13.9, los),
        player('C', center, 16.1, los),
        player('Z', zColor, 18.3, los),
        player('QB', qb, 15, los + back),
      ],
      OffenseFormation.trips => [
        player('C', center, 10.6, los),
        player('X', xColor, 14.6, los),
        player('S', sColor, 18.4, los),
        player('Z', zColor, 22.4, los),
        player('QB', qb, 10.6, los + back),
      ],
      OffenseFormation.stack => [
        player('X', xColor, 6.2, los),
        player('C', center, 15, los),
        player('S', sColor, 23.6, los),
        player('Z', zColor, 23.6, los + back),
        player('QB', qb, 15, los + back),
      ],
      OffenseFormation.fiveWr => [
        player('X', xColor, 4.2, los),
        player('S', sColor, 9.6, los),
        player('C', center, 15, los),
        player('QB', qb, 20.4, los),
        player('Z', zColor, 25.8, los),
      ],
    };
  }

  static List<FieldPlayer> buildDefense(
    List<FieldPlayer> offense, {
    double los = 55,
  }) {
    return DefenseFormation.cover1.build(los: los, offense: offense);
  }

  Play create({required String playbookId, double los = 55, String? name}) {
    return Play(
      id: newId(),
      playbookId: playbookId,
      name: name ?? label,
      losYards: los,
      formation: label,
      players: buildOffense(los: los),
    );
  }
}

/// Formações defensivas comuns de flag football 5v5.
enum DefenseFormation {
  cover1('Cover 1'),
  cover2('Cover 2'),
  cover3('Cover 3'),
  press('Press'),
  softZone('Soft Zone'),
  cover0('Cover 0');

  const DefenseFormation(this.label);
  final String label;

  static DefenseFormation byLabel(String label) {
    for (final formation in DefenseFormation.values) {
      if (formation.label == label) return formation;
    }
    return DefenseFormation.cover1;
  }

  List<FieldPlayer> build({double los = 55, List<FieldPlayer>? offense}) {
    final skill = [
      for (final player in offense ?? const <FieldPlayer>[])
        if (player.side == TeamSide.offense && player.label != 'QB') player,
    ];
    final left = skill.isEmpty
        ? 5.0
        : skill.map((p) => p.x).reduce((a, b) => a < b ? a : b);
    final right = skill.isEmpty
        ? 25.0
        : skill.map((p) => p.x).reduce((a, b) => a > b ? a : b);
    final mid = skill.isEmpty
        ? 15.0
        : skill.map((p) => p.x).reduce((a, b) => a + b) / skill.length;

    FieldPlayer defender(
      String label,
      double x,
      double y,
      String coverage, {
      Color color = const Color(0xFF334155),
    }) {
      return FieldPlayer(
        id: newId(),
        side: TeamSide.defense,
        label: label,
        color: color,
        x: x.clamp(1.2, 28.8),
        y: y,
        coverage: coverage,
      );
    }

    const cb = Color(0xFF3F4B63);
    const lb = Color(0xFF475569);
    const rush = Color(0xFF64748B);
    const safety = Color(0xFF1E293B);

    return switch (this) {
      DefenseFormation.cover1 => [
        defender('CB', left, los - 3.4, 'MAN', color: cb),
        defender('CB', right, los - 3.4, 'MAN', color: cb),
        defender('LB', mid - 2.4, los - 3.0, 'HOOK', color: lb),
        defender('R', mid + 0.4, los - 4.2, 'RUSH', color: rush),
        defender('S', mid, los - 7.2, 'DEEP', color: safety),
      ],
      DefenseFormation.cover2 => [
        defender('CB', left, los - 2.8, 'FLAT', color: cb),
        defender('CB', right, los - 2.8, 'FLAT', color: cb),
        defender('R', mid, los - 3.8, 'RUSH', color: rush),
        defender('S', mid - 5.5, los - 7.0, 'DEEP', color: safety),
        defender('S', mid + 5.5, los - 7.0, 'DEEP', color: safety),
      ],
      DefenseFormation.cover3 => [
        defender('CB', left, los - 3.2, 'DEEP', color: cb),
        defender('CB', right, los - 3.2, 'DEEP', color: cb),
        defender('LB', mid, los - 3.0, 'HOOK', color: lb),
        defender('R', mid + 2.2, los - 4.0, 'RUSH', color: rush),
        defender('S', mid, los - 7.4, 'DEEP', color: safety),
      ],
      DefenseFormation.press => [
        defender('CB', left, los - 1.6, 'PRESS', color: cb),
        defender('CB', right, los - 1.6, 'PRESS', color: cb),
        defender('LB', mid - 1.8, los - 2.6, 'MAN', color: lb),
        defender('R', mid + 1.2, los - 3.6, 'RUSH', color: rush),
        defender('S', mid, los - 7.6, 'DEEP', color: safety),
      ],
      DefenseFormation.softZone => [
        defender('CB', left, los - 4.2, 'CURL', color: cb),
        defender('CB', right, los - 4.2, 'CURL', color: cb),
        defender('LB', mid, los - 3.6, 'HOOK', color: lb),
        defender('R', mid - 2.0, los - 2.8, 'SPY', color: rush),
        defender('S', mid + 1.0, los - 7.0, 'DEEP', color: safety),
      ],
      DefenseFormation.cover0 => [
        defender('CB', left, los - 2.4, 'MAN', color: cb),
        defender('CB', right, los - 2.4, 'MAN', color: cb),
        defender('LB', mid - 2.6, los - 2.2, 'MAN', color: lb),
        defender('LB', mid + 2.6, los - 2.2, 'MAN', color: lb),
        defender('R', mid, los - 3.8, 'RUSH', color: rush),
      ],
    };
  }

  Play create({required String playbookId, double los = 55, String? name}) {
    return Play(
      id: newId(),
      playbookId: playbookId,
      name: name ?? label,
      losYards: los,
      formation: label,
      players: build(los: los),
    );
  }
}
