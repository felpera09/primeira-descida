import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/web_media.dart';
import '../../data/models/championship.dart';

class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.player,
    this.size = 44,
    this.borderRadius = 12,
    this.goldBorder = false,
  });

  final ChampionshipPlayer player;
  final double size;
  final double borderRadius;
  final bool goldBorder;

  @override
  Widget build(BuildContext context) {
    final bytes = player.photoBytes;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: TaticsColors.panelLift,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: goldBorder ? TaticsColors.gold : TaticsColors.line,
          width: goldBorder ? 1.8 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: bytes != null
          ? Image.memory(
              bytes,
              fit: BoxFit.cover,
              width: size,
              height: size,
              gaplessPlayback: true,
            )
          : Center(
              child: Text(
                player.number.isNotEmpty
                    ? '#${player.number}'
                    : (player.name.isEmpty
                          ? '?'
                          : player.name.trim()[0].toUpperCase()),
                style: TextStyle(
                  color: TaticsColors.gold,
                  fontWeight: FontWeight.w900,
                  fontSize: size * 0.34,
                ),
              ),
            ),
    );
  }
}

class _StatTileData {
  const _StatTileData(this.label, this.value, {this.highlight = false});

  final String label;
  final String value;
  final bool highlight;
}

class PlayerStatCard extends StatefulWidget {
  const PlayerStatCard({
    super.key,
    required this.line,
    required this.teamName,
    required this.subtitle,
    required this.badge,
    this.gamesCount,
  });

  final PlayerStatLine line;
  final String teamName;
  final String subtitle;
  final String badge;
  final int? gamesCount;

  @override
  State<PlayerStatCard> createState() => _PlayerStatCardState();
}

class _PlayerStatCardState extends State<PlayerStatCard> {
  final _boundaryKey = GlobalKey();
  bool _exporting = false;

  List<_StatTileData> _buildStats() {
    final l = widget.line;
    final items = <_StatTileData>[];
    if (widget.gamesCount != null) {
      items.add(_StatTileData('Jogos', '${widget.gamesCount}'));
    }
    if (l.passAttempts > 0 || l.passYards != 0 || l.passTds > 0) {
      items.add(
        _StatTileData('Passes', '${l.passCompletions}/${l.passAttempts}'),
      );
      items.add(_StatTileData('Jds Passe', '${l.passYards}'));
      if (l.passTds > 0) {
        items.add(_StatTileData('TD Passe', '${l.passTds}', highlight: true));
      }
      if (l.interceptionsThrown > 0) {
        items.add(_StatTileData('INT Sofr.', '${l.interceptionsThrown}'));
      }
    }
    if (l.receptions > 0 || l.recYards != 0 || l.recTds > 0) {
      items.add(_StatTileData('Rec.', '${l.receptions}'));
      items.add(_StatTileData('Jds Rec.', '${l.recYards}'));
      if (l.recTds > 0) {
        items.add(_StatTileData('TD Rec.', '${l.recTds}', highlight: true));
      }
    }
    if (l.rushes > 0 || l.rushYards != 0 || l.rushTds > 0) {
      items.add(_StatTileData('Corridas', '${l.rushes}'));
      items.add(_StatTileData('Jds Corr.', '${l.rushYards}'));
      if (l.rushTds > 0) {
        items.add(_StatTileData('TD Corr.', '${l.rushTds}', highlight: true));
      }
    }
    if (l.flagPulls > 0) {
      items.add(_StatTileData('Flags', '${l.flagPulls}'));
    }
    if (l.sacks > 0) {
      items.add(_StatTileData('Sacks', '${l.sacks}', highlight: true));
    }
    if (l.interceptions > 0) {
      items.add(_StatTileData('INTs', '${l.interceptions}', highlight: true));
    }
    if (l.pickSixes > 0) {
      items.add(_StatTileData('Pick Six', '${l.pickSixes}', highlight: true));
    }
    if (l.passDeflections > 0) {
      items.add(_StatTileData('Desvios', '${l.passDeflections}'));
    }
    if (l.safeties > 0) {
      items.add(_StatTileData('Safeties', '${l.safeties}', highlight: true));
    }
    if (l.totalXp > 0) {
      items.add(_StatTileData('XP', '+${l.totalXp}', highlight: true));
    }
    if (l.intReturnYards != 0) {
      items.add(_StatTileData('Jds Ret.', '${l.intReturnYards}'));
    }
    return items;
  }

  Future<void> _download() async {
    setState(() => _exporting = true);
    try {
      final boundary =
          _boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final safeName = widget.line.player.name
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'^_|_$'), '');
      downloadPngBytes(
        byteData.buffer.asUint8List(),
        'card_${safeName.isEmpty ? 'jogador' : safeName}.png',
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.line.player;
    final stats = _buildStats();
    final totalPts = widget.line.totalPoints;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          key: _boundaryKey,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1F1F23), Color(0xFF101013)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: TaticsColors.gold, width: 1.6),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.teamName.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TaticsColors.mist,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: TaticsColors.gold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: TaticsColors.gold),
                      ),
                      child: Text(
                        widget.badge,
                        style: const TextStyle(
                          color: TaticsColors.gold,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    PlayerAvatar(
                      player: player,
                      size: 72,
                      borderRadius: 16,
                      goldBorder: true,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (player.number.isNotEmpty ||
                              player.position.isNotEmpty)
                            Text(
                              [
                                if (player.number.isNotEmpty)
                                  '#${player.number}',
                                if (player.position.isNotEmpty) player.position,
                              ].join('  ·  '),
                              style: const TextStyle(
                                color: TaticsColors.gold,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          Text(
                            player.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: TaticsColors.mist,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (totalPts > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: TaticsColors.gold,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '$totalPts',
                              style: const TextStyle(
                                color: Color(0xFF09090B),
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                height: 1,
                              ),
                            ),
                            const Text(
                              'PTS',
                              style: TextStyle(
                                color: Color(0xFF09090B),
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: TaticsColors.line),
                const SizedBox(height: 12),
                if (stats.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Sem estatísticas registradas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: TaticsColors.mist, fontSize: 12),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final stat in stats)
                        Container(
                          constraints: const BoxConstraints(minWidth: 82),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: TaticsColors.night.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: stat.highlight
                                  ? TaticsColors.gold.withValues(alpha: 0.7)
                                  : TaticsColors.line,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                stat.value,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: stat.highlight
                                      ? TaticsColors.gold
                                      : TaticsColors.cream,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                stat.label,
                                style: const TextStyle(
                                  color: TaticsColors.mist,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 12),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'PRIMEIRA DESCIDA  ·  FLAG FOOTBALL',
                      style: TextStyle(
                        color: TaticsColors.mist,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _exporting ? null : _download,
            icon: const Icon(Icons.download_outlined, size: 16),
            label: Text(_exporting ? 'Gerando...' : 'Baixar card PNG'),
          ),
        ),
      ],
    );
  }
}

class ChampionshipSummaryCard extends StatefulWidget {
  const ChampionshipSummaryCard({
    super.key,
    required this.championship,
    required this.teamName,
    required this.games,
    required this.eventsForGame,
  });

  final ChampionshipRecord championship;
  final String teamName;
  final List<GameRecord> games;
  final List<GameStatEvent> Function(String gameId) eventsForGame;

  @override
  State<ChampionshipSummaryCard> createState() =>
      _ChampionshipSummaryCardState();
}

class _ChampionshipSummaryCardState extends State<ChampionshipSummaryCard> {
  final _boundaryKey = GlobalKey();
  bool _exporting = false;

  Future<void> _download() async {
    setState(() => _exporting = true);
    try {
      final boundary =
          _boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final safeName = widget.championship.name
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'^_|_$'), '');
      downloadPngBytes(
        byteData.buffer.asUint8List(),
        'campeonato_${safeName.isEmpty ? 'card' : safeName}.png',
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    var wins = 0;
    var draws = 0;
    var losses = 0;
    var pointsFor = 0;
    var pointsAgainst = 0;
    var finishedCount = 0;

    for (final game in widget.games) {
      final myScore = StatsCalculator.teamScore(widget.eventsForGame(game.id));
      pointsFor += myScore;
      pointsAgainst += game.opponentScore;
      if (!game.isLive) {
        finishedCount++;
        if (myScore > game.opponentScore) {
          wins++;
        } else if (myScore < game.opponentScore) {
          losses++;
        } else {
          draws++;
        }
      }
    }

    final tiles = <_StatTileData>[
      _StatTileData('Jogos', '${widget.games.length}', highlight: true),
      _StatTileData('Encerrados', '$finishedCount'),
      _StatTileData('V - E - D', '$wins-$draws-$losses'),
      _StatTileData('Pts Pró', '$pointsFor', highlight: pointsFor > 0),
      _StatTileData('Pts Contra', '$pointsAgainst'),
      _StatTileData('Jogadores', '${widget.championship.players.length}'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          key: _boundaryKey,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF201F18), Color(0xFF121215)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: TaticsColors.gold, width: 1.6),
            ),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.emoji_events_outlined,
                      color: TaticsColors.gold,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.teamName.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TaticsColors.mist,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    if (widget.championship.season.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: TaticsColors.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: TaticsColors.gold),
                        ),
                        child: Text(
                          widget.championship.season,
                          style: const TextStyle(
                            color: TaticsColors.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  widget.championship.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
                if (widget.championship.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    widget.championship.description,
                    style: const TextStyle(
                      color: TaticsColors.mist,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final tile in tiles)
                      Container(
                        constraints: const BoxConstraints(minWidth: 96),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: TaticsColors.night.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: tile.highlight
                                ? TaticsColors.gold.withValues(alpha: 0.75)
                                : TaticsColors.line,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              tile.value,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: tile.highlight
                                    ? TaticsColors.gold
                                    : TaticsColors.cream,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tile.label,
                              style: const TextStyle(
                                color: TaticsColors.mist,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _exporting ? null : _download,
            icon: const Icon(Icons.download_outlined, size: 16),
            label: Text(
              _exporting ? 'Gerando...' : 'Baixar card do campeonato',
            ),
          ),
        ),
      ],
    );
  }
}
