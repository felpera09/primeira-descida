import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/championship.dart';

class FlagStatsPanel extends StatefulWidget {
  const FlagStatsPanel({
    super.key,
    required this.players,
    required this.events,
    this.emptyHint = 'Nenhum lance registrado ainda.',
  });

  final List<ChampionshipPlayer> players;
  final List<GameStatEvent> events;
  final String emptyHint;

  @override
  State<FlagStatsPanel> createState() => _FlagStatsPanelState();
}

class _FlagStatsPanelState extends State<FlagStatsPanel> {
  bool _showDefense = false;

  @override
  Widget build(BuildContext context) {
    final lines = StatsCalculator.aggregate(widget.players, widget.events);

    final offenseLines = lines.where((line) => line.hasOffenseStats).toList()
      ..sort((a, b) {
        final byTd = b.totalOffenseTds.compareTo(a.totalOffenseTds);
        if (byTd != 0) return byTd;
        final byYds = b.totalOffenseYards.compareTo(a.totalOffenseYards);
        if (byYds != 0) return byYds;
        return a.player.name.compareTo(b.player.name);
      });

    final defenseLines = lines.where((line) => line.hasDefenseStats).toList()
      ..sort((a, b) {
        final byPick6 = b.pickSixes.compareTo(a.pickSixes);
        if (byPick6 != 0) return byPick6;
        final byInt = b.interceptions.compareTo(a.interceptions);
        if (byInt != 0) return byInt;
        final bySack = b.sacks.compareTo(a.sacks);
        if (bySack != 0) return bySack;
        final byFlag = b.flagPulls.compareTo(a.flagPulls);
        if (byFlag != 0) return byFlag;
        return a.player.name.compareTo(b.player.name);
      });

    final activeLines = _showDefense ? defenseLines : offenseLines;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              showCheckmark: false,
              label: Text('Ataque (${offenseLines.length})'),
              selected: !_showDefense,
              onSelected: (_) => setState(() => _showDefense = false),
            ),
            ChoiceChip(
              showCheckmark: false,
              label: Text('Defesa (${defenseLines.length})'),
              selected: _showDefense,
              onSelected: (_) => setState(() => _showDefense = true),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (widget.players.isEmpty)
          const _EmptyBox(
            message:
                'Adicione jogadores ao campeonato para acompanhar estatísticas.',
          )
        else if (activeLines.isEmpty)
          _EmptyBox(
            message: _showDefense
                ? 'Sem estatísticas de defesa registradas ainda.'
                : widget.emptyHint,
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              color: TaticsColors.panel,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: TaticsColors.line),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: _showDefense
                  ? _buildDefenseTable(defenseLines)
                  : _buildOffenseTable(offenseLines),
            ),
          ),
      ],
    );
  }

  DataTable _buildOffenseTable(List<PlayerStatLine> lines) {
    return DataTable(
      columnSpacing: 18,
      headingTextStyle: const TextStyle(
        color: TaticsColors.mist,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      columns: const [
        DataColumn(label: Text('Jogador')),
        DataColumn(label: Text('Passes'), numeric: true),
        DataColumn(label: Text('Jds Passe'), numeric: true),
        DataColumn(label: Text('TD Passe'), numeric: true),
        DataColumn(label: Text('INT'), numeric: true),
        DataColumn(label: Text('Rec.'), numeric: true),
        DataColumn(label: Text('Jds Rec.'), numeric: true),
        DataColumn(label: Text('TD Rec.'), numeric: true),
        DataColumn(label: Text('Corr.'), numeric: true),
        DataColumn(label: Text('Jds Corr.'), numeric: true),
        DataColumn(label: Text('TD Corr.'), numeric: true),
        DataColumn(label: Text('XP'), numeric: true),
      ],
      rows: [
        for (final line in lines)
          DataRow(
            cells: [
              DataCell(_PlayerCell(player: line.player)),
              DataCell(Text('${line.passCompletions}/${line.passAttempts}')),
              DataCell(Text('${line.passYards}')),
              DataCell(_HighlightCell(line.passTds)),
              DataCell(Text('${line.interceptionsThrown}')),
              DataCell(Text('${line.receptions}')),
              DataCell(Text('${line.recYards}')),
              DataCell(_HighlightCell(line.recTds)),
              DataCell(Text('${line.rushes}')),
              DataCell(Text('${line.rushYards}')),
              DataCell(_HighlightCell(line.rushTds)),
              DataCell(Text('${line.totalXp}')),
            ],
          ),
      ],
    );
  }

  DataTable _buildDefenseTable(List<PlayerStatLine> lines) {
    return DataTable(
      columnSpacing: 20,
      headingTextStyle: const TextStyle(
        color: TaticsColors.mist,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      columns: const [
        DataColumn(label: Text('Jogador')),
        DataColumn(label: Text('Flags'), numeric: true),
        DataColumn(label: Text('Sacks'), numeric: true),
        DataColumn(label: Text('Desvios'), numeric: true),
        DataColumn(label: Text('INT'), numeric: true),
        DataColumn(label: Text('Jds Ret.'), numeric: true),
        DataColumn(label: Text('Pick Six'), numeric: true),
        DataColumn(label: Text('Safety'), numeric: true),
      ],
      rows: [
        for (final line in lines)
          DataRow(
            cells: [
              DataCell(_PlayerCell(player: line.player)),
              DataCell(Text('${line.flagPulls}')),
              DataCell(_HighlightCell(line.sacks)),
              DataCell(Text('${line.passDeflections}')),
              DataCell(_HighlightCell(line.interceptions)),
              DataCell(Text('${line.intReturnYards}')),
              DataCell(_HighlightCell(line.pickSixes)),
              DataCell(_HighlightCell(line.safeties)),
            ],
          ),
      ],
    );
  }
}

class _PlayerCell extends StatelessWidget {
  const _PlayerCell({required this.player});

  final ChampionshipPlayer player;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          player.displayLabel,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        if (player.position.isNotEmpty) ...[
          const SizedBox(width: 6),
          Text(
            player.position,
            style: const TextStyle(color: TaticsColors.mist, fontSize: 11),
          ),
        ],
      ],
    );
  }
}

class _HighlightCell extends StatelessWidget {
  const _HighlightCell(this.value);

  final int value;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$value',
      style: value > 0
          ? const TextStyle(
              color: TaticsColors.gold,
              fontWeight: FontWeight.w800,
            )
          : null,
    );
  }
}

class _EmptyBox extends StatelessWidget {
  const _EmptyBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TaticsColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TaticsColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(message, style: const TextStyle(color: TaticsColors.mist)),
      ),
    );
  }
}
