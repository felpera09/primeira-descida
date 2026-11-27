import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_chrome.dart';
import '../../data/local/app_store.dart';
import '../../data/models/championship.dart';
import '../../data/models/team.dart';
import 'stat_cards.dart';
import 'stats_table.dart';

class LiveGameScreen extends StatefulWidget {
  const LiveGameScreen({
    super.key,
    required this.teamId,
    required this.championshipId,
    required this.gameId,
  });

  final String teamId;
  final String championshipId;
  final String gameId;

  @override
  State<LiveGameScreen> createState() => _LiveGameScreenState();
}

class _LiveGameScreenState extends State<LiveGameScreen> {
  Stream<ChampionshipRecord?>? _champStream;
  Stream<GameRecord?>? _gameStream;
  Stream<List<GameStatEvent>>? _eventsStream;

  int _viewTab = 0; // 0 = Estatísticas, 1 = Lance a lance

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gameStream != null) return;
    final store = AppStoreScope.of(context);
    _champStream = store.watchChampionship(
      widget.teamId,
      widget.championshipId,
    );
    _gameStream = store.watchGame(
      widget.teamId,
      widget.championshipId,
      widget.gameId,
    );
    _eventsStream = store.watchGameEvents(
      widget.teamId,
      widget.championshipId,
      widget.gameId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStoreScope.of(context);
    final team = store.teamById(widget.teamId);
    if (team == null || !store.canUseTeam(widget.teamId)) {
      return AppChrome(
        title: 'Jogo',
        leading: IconButton(
          tooltip: 'Times',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/teams'),
        ),
        child: const Center(child: Text('Você não tem acesso a este time.')),
      );
    }

    final canEdit = store.canEditTeamContent(widget.teamId);
    final compact = MediaQuery.sizeOf(context).width < 700;

    return StreamBuilder<ChampionshipRecord?>(
      stream: _champStream,
      initialData: store.championshipById(widget.championshipId),
      builder: (context, champSnap) {
        final champ =
            champSnap.data ?? store.championshipById(widget.championshipId);
        return StreamBuilder<GameRecord?>(
          stream: _gameStream,
          initialData: store.gameById(widget.gameId),
          builder: (context, gameSnap) {
            final game = gameSnap.data ?? store.gameById(widget.gameId);
            if (champ == null || game == null) {
              return AppChrome(
                title: 'Jogo',
                leading: IconButton(
                  tooltip: 'Voltar',
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => context.go(
                    '/teams/${widget.teamId}/championships/${widget.championshipId}',
                  ),
                ),
                child: const Center(child: Text('Jogo não encontrado.')),
              );
            }

            return StreamBuilder<List<GameStatEvent>>(
              stream: _eventsStream,
              initialData: store.eventsOfGame(game.id),
              builder: (context, eventsSnap) {
                final events = eventsSnap.data ?? store.eventsOfGame(game.id);
                final myScore = StatsCalculator.teamScore(events);
                final playerMap = {for (final p in champ.players) p.id: p};

                return AppChrome(
                  title: '${team.name} × ${game.opponent}',
                  leading: IconButton(
                    tooltip: champ.name,
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.go(
                      '/teams/${widget.teamId}/championships/${widget.championshipId}',
                    ),
                  ),
                  actions: [
                    if (canEdit) ...[
                      if (events.isNotEmpty || game.opponentScore > 0)
                        compact
                            ? IconButton(
                                tooltip: 'Limpar lances e placar',
                                onPressed: () =>
                                    _confirmClearGame(context, game),
                                icon: const Icon(Icons.restart_alt),
                              )
                            : OutlinedButton.icon(
                                onPressed: () =>
                                    _confirmClearGame(context, game),
                                icon: const Icon(Icons.restart_alt, size: 18),
                                label: const Text('Limpar lances'),
                              ),
                      if (events.isNotEmpty || game.opponentScore > 0)
                        const SizedBox(width: 8),
                      compact
                          ? IconButton(
                              tooltip: game.isLive
                                  ? 'Encerrar jogo'
                                  : 'Reabrir jogo',
                              onPressed: () => _toggleStatus(context, game),
                              icon: Icon(
                                game.isLive
                                    ? Icons.flag_outlined
                                    : Icons.play_arrow_outlined,
                              ),
                            )
                          : OutlinedButton.icon(
                              onPressed: () => _toggleStatus(context, game),
                              icon: Icon(
                                game.isLive
                                    ? Icons.flag_outlined
                                    : Icons.play_arrow_outlined,
                                size: 18,
                              ),
                              label: Text(
                                game.isLive ? 'Encerrar jogo' : 'Reabrir jogo',
                              ),
                            ),
                    ],
                  ],
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 12 : 24,
                      8,
                      compact ? 12 : 24,
                      32,
                    ),
                    children: [
                      _ScoreboardCard(
                        teamName: team.name,
                        game: game,
                        myScore: myScore,
                        canEdit: canEdit,
                        canClear: events.isNotEmpty || game.opponentScore > 0,
                        onAdjustOpponent: (delta) =>
                            _adjustOpponent(context, game, delta),
                        onClear: () => _confirmClearGame(context, game),
                        onToggleStatus: () => _toggleStatus(context, game),
                      ),
                      if (canEdit && game.isLive) ...[
                        const SizedBox(height: 16),
                        _LivePlayLogger(
                          game: game,
                          players: champ.players,
                          onManageRoster: () => context.go(
                            '/teams/${widget.teamId}/championships/${widget.championshipId}',
                          ),
                        ),
                      ],
                      if (!game.isLive) ...[
                        const SizedBox(height: 20),
                        _FinishedGameCardsSection(
                          teamName: team.name,
                          game: game,
                          myScore: myScore,
                          players: champ.players,
                          events: events,
                        ),
                      ],
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            showCheckmark: false,
                            label: const Text('Estatísticas ao vivo'),
                            avatar: const Icon(
                              Icons.bar_chart_outlined,
                              size: 16,
                            ),
                            selected: _viewTab == 0,
                            onSelected: (_) => setState(() => _viewTab = 0),
                          ),
                          ChoiceChip(
                            showCheckmark: false,
                            label: Text('Lance a lance (${events.length})'),
                            avatar: const Icon(Icons.timeline, size: 16),
                            selected: _viewTab == 1,
                            onSelected: (_) => setState(() => _viewTab = 1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_viewTab == 0)
                        FlagStatsPanel(players: champ.players, events: events)
                      else
                        _TimelineSection(
                          events: events,
                          playerMap: playerMap,
                          canEdit: canEdit,
                          onDelete: (event) =>
                              _deleteEvent(context, game, event),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _toggleStatus(BuildContext context, GameRecord game) async {
    final next = game.isLive ? GameStatus.finished : GameStatus.live;
    try {
      await AppStoreScope.of(context).updateGame(game.copyWith(status: next));
    } on TeamException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _adjustOpponent(
    BuildContext context,
    GameRecord game,
    int delta,
  ) async {
    final nextScore = (game.opponentScore + delta).clamp(0, 999);
    try {
      await AppStoreScope.of(
        context,
      ).updateGame(game.copyWith(opponentScore: nextScore));
    } on TeamException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _deleteEvent(
    BuildContext context,
    GameRecord game,
    GameStatEvent event,
  ) async {
    try {
      await AppStoreScope.of(
        context,
      ).deleteGameEvent(game: game, eventId: event.id);
    } on TeamException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _confirmClearGame(BuildContext context, GameRecord game) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Limpar lances e pontuação?'),
        content: const Text(
          'Isso remove todos os lances registrados neste jogo e zera o placar das duas equipes.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Limpar tudo'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await AppStoreScope.of(context).clearGame(game);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lances e pontuação zerados.')),
      );
    } on TeamException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

class _ScoreboardCard extends StatelessWidget {
  const _ScoreboardCard({
    required this.teamName,
    required this.game,
    required this.myScore,
    required this.canEdit,
    required this.canClear,
    required this.onAdjustOpponent,
    required this.onClear,
    required this.onToggleStatus,
  });

  final String teamName;
  final GameRecord game;
  final int myScore;
  final bool canEdit;
  final bool canClear;
  final ValueChanged<int> onAdjustOpponent;
  final VoidCallback onClear;
  final VoidCallback onToggleStatus;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TaticsColors.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: game.isLive ? TaticsColors.gold : TaticsColors.line,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (game.isLive) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: TaticsColors.gold,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  game.round.isEmpty
                      ? game.status.label
                      : '${game.status.label}  ·  ${game.round}',
                  style: TextStyle(
                    color: game.isLive ? TaticsColors.gold : TaticsColors.mist,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        teamName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: TaticsColors.mist,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$myScore',
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          color: TaticsColors.gold,
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '×',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: TaticsColors.mist,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        game.opponent,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: TaticsColors.mist,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${game.opponentScore}',
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (canEdit) ...[
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Placar adversário:',
                    style: TextStyle(color: TaticsColors.mist, fontSize: 12),
                  ),
                  ActionChip(
                    label: const Text('+6 TD'),
                    onPressed: () => onAdjustOpponent(6),
                  ),
                  ActionChip(
                    label: const Text('+1 XP'),
                    onPressed: () => onAdjustOpponent(1),
                  ),
                  ActionChip(
                    label: const Text('+2'),
                    onPressed: () => onAdjustOpponent(2),
                  ),
                  ActionChip(
                    label: const Text('-1'),
                    onPressed: game.opponentScore > 0
                        ? () => onAdjustOpponent(-1)
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: canClear ? onClear : null,
                    icon: const Icon(Icons.restart_alt, size: 18),
                    label: const Text('Limpar lances e placar'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onToggleStatus,
                    icon: Icon(
                      game.isLive
                          ? Icons.flag_outlined
                          : Icons.play_arrow_outlined,
                      size: 18,
                    ),
                    label: Text(
                      game.isLive ? 'Finalizar jogo' : 'Reabrir jogo',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FinishedGameCardsSection extends StatelessWidget {
  const _FinishedGameCardsSection({
    required this.teamName,
    required this.game,
    required this.myScore,
    required this.players,
    required this.events,
  });

  final String teamName;
  final GameRecord game;
  final int myScore;
  final List<ChampionshipPlayer> players;
  final List<GameStatEvent> events;

  @override
  Widget build(BuildContext context) {
    final allLines = StatsCalculator.aggregate(players, events);
    final activeLines = allLines
        .where((l) => l.hasOffenseStats || l.hasDefenseStats)
        .toList();
    final lines = activeLines.isNotEmpty ? activeLines : allLines;
    final subtitle =
        '$teamName $myScore × ${game.opponentScore} ${game.opponent}'
        '${game.round.isNotEmpty ? '  ·  ${game.round}' : ''}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.style_outlined,
              color: TaticsColors.gold,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Cards dos jogadores (${lines.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (lines.isEmpty)
          DecoratedBox(
            decoration: BoxDecoration(
              color: TaticsColors.panel,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: TaticsColors.line),
            ),
            child: const Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'Cadastre jogadores no elenco para gerar os cards do jogo.',
                style: TextStyle(color: TaticsColors.mist),
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900
                  ? 3
                  : (constraints.maxWidth >= 560 ? 2 : 1);
              final cardWidth =
                  (constraints.maxWidth - (columns - 1) * 14) / columns;
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final line in lines)
                    SizedBox(
                      width: cardWidth,
                      child: PlayerStatCard(
                        line: line,
                        teamName: teamName,
                        subtitle: subtitle,
                        badge: 'JOGO FINALIZADO',
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

enum _ScoringMode { none, td, xp1, xp2 }

class _LivePlayLogger extends StatefulWidget {
  const _LivePlayLogger({
    required this.game,
    required this.players,
    required this.onManageRoster,
  });

  final GameRecord game;
  final List<ChampionshipPlayer> players;
  final VoidCallback onManageRoster;

  @override
  State<_LivePlayLogger> createState() => _LivePlayLoggerState();
}

class _LivePlayLoggerState extends State<_LivePlayLogger> {
  bool _defense = false;
  StatEventType _type = StatEventType.passComplete;
  String? _primaryId;
  String? _secondaryId;
  final _yards = TextEditingController(text: '10');
  _ScoringMode _scoring = _ScoringMode.none;
  bool _busy = false;

  static const _offenseTypes = [
    StatEventType.passComplete,
    StatEventType.passIncomplete,
    StatEventType.rush,
    StatEventType.interceptionThrown,
  ];

  static const _defenseTypes = [
    StatEventType.flagPull,
    StatEventType.sack,
    StatEventType.passDeflection,
    StatEventType.interception,
    StatEventType.safety,
  ];

  static const _quickYards = [-5, 0, 5, 10, 15, 20, 25, 30];

  @override
  void dispose() {
    _yards.dispose();
    super.dispose();
  }

  void _switchSide(bool defense) {
    setState(() {
      _defense = defense;
      _type = defense ? StatEventType.flagPull : StatEventType.passComplete;
      _scoring = _ScoringMode.none;
      _secondaryId = null;
      if (defense) {
        _yards.text = '0';
      } else {
        _yards.text = '10';
      }
    });
  }

  void _selectType(StatEventType type) {
    setState(() {
      _type = type;
      _scoring = _ScoringMode.none;
      if (type != StatEventType.passComplete &&
          type != StatEventType.passIncomplete) {
        _secondaryId = null;
      }
      if (type == StatEventType.interception) {
        _yards.text = '0';
      } else if (type == StatEventType.passComplete ||
          type == StatEventType.rush) {
        if (_yards.text.trim().isEmpty || _yards.text == '0') {
          _yards.text = '10';
        }
      }
    });
  }

  bool get _needsSecondary => _type == StatEventType.passComplete;
  bool get _optionalSecondary => _type == StatEventType.passIncomplete;
  bool get _needsYards =>
      _type == StatEventType.passComplete ||
      _type == StatEventType.rush ||
      _type == StatEventType.interception;
  bool get _hasScoring =>
      _type == StatEventType.passComplete ||
      _type == StatEventType.rush ||
      _type == StatEventType.interception;

  String get _primaryLabel => switch (_type) {
    StatEventType.passComplete ||
    StatEventType.passIncomplete ||
    StatEventType.interceptionThrown => 'Quarterback (Passador)',
    StatEventType.rush => 'Corredor',
    _ => 'Defensor',
  };

  String get _secondaryLabel =>
      _type == StatEventType.passComplete ? 'Recebedor' : 'Alvo (opcional)';

  Future<void> _submit() async {
    final primaryId = _primaryId;
    if (primaryId == null || primaryId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Selecione o $_primaryLabel.')));
      return;
    }
    if (_needsSecondary && (_secondaryId == null || _secondaryId!.isEmpty)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Selecione o Recebedor.')));
      return;
    }

    final yards = _needsYards ? (int.tryParse(_yards.text.trim()) ?? 0) : 0;
    final touchdown = _scoring == _ScoringMode.td;
    final extraPoint = switch (_scoring) {
      _ScoringMode.xp1 => 1,
      _ScoringMode.xp2 => 2,
      _ => 0,
    };

    setState(() => _busy = true);
    try {
      await AppStoreScope.of(context).addGameEvent(
        game: widget.game,
        type: _type,
        primaryPlayerId: primaryId,
        secondaryPlayerId: _secondaryId ?? '',
        yards: yards,
        touchdown: touchdown,
        extraPoint: extraPoint,
      );
      if (!mounted) return;
      setState(() {
        _scoring = _ScoringMode.none;
        if (_defense) {
          _primaryId = null;
          _yards.text = '0';
        } else {
          _secondaryId = null;
        }
      });
    } on TeamException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.players.isEmpty) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: TaticsColors.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: TaticsColors.line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Cadastre os jogadores do campeonato na aba Elenco para registrar estatísticas ao vivo.',
                  style: TextStyle(color: TaticsColors.mist),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: widget.onManageRoster,
                child: const Text('Ir ao elenco'),
              ),
            ],
          ),
        ),
      );
    }

    final availableTypes = _defense ? _defenseTypes : _offenseTypes;
    final playerIds = {for (final p in widget.players) p.id};
    if (_primaryId != null && !playerIds.contains(_primaryId)) {
      _primaryId = null;
    }
    if (_secondaryId != null && !playerIds.contains(_secondaryId)) {
      _secondaryId = null;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: TaticsColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TaticsColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                const Text(
                  'Registrar lance',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ChoiceChip(
                      showCheckmark: false,
                      label: const Text('Ataque'),
                      selected: !_defense,
                      onSelected: (_) => _switchSide(false),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      showCheckmark: false,
                      label: const Text('Defesa'),
                      selected: _defense,
                      onSelected: (_) => _switchSide(true),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final type in availableTypes)
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text(type.label),
                    selected: _type == type,
                    onSelected: (_) => _selectType(type),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              _primaryLabel,
              style: const TextStyle(
                color: TaticsColors.mist,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final player in widget.players)
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text(player.displayLabel),
                    selected: _primaryId == player.id,
                    onSelected: (_) => setState(() => _primaryId = player.id),
                  ),
              ],
            ),
            if (_needsSecondary || _optionalSecondary) ...[
              const SizedBox(height: 14),
              Text(
                _secondaryLabel,
                style: const TextStyle(
                  color: TaticsColors.mist,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final player in widget.players)
                    if (player.id != _primaryId)
                      ChoiceChip(
                        showCheckmark: false,
                        label: Text(player.displayLabel),
                        selected: _secondaryId == player.id,
                        onSelected: (sel) => setState(
                          () => _secondaryId = sel ? player.id : null,
                        ),
                      ),
                ],
              ),
            ],
            if (_needsYards) ...[
              const SizedBox(height: 14),
              Text(
                _type == StatEventType.interception
                    ? 'Jardas de retorno'
                    : 'Jardas',
                style: const TextStyle(
                  color: TaticsColors.mist,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 86,
                    child: TextField(
                      controller: _yards,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                      ),
                      decoration: const InputDecoration(
                        isDense: true,
                        suffixText: 'jd',
                      ),
                    ),
                  ),
                  for (final y in _quickYards)
                    ActionChip(
                      label: Text(y > 0 ? '+$y' : '$y'),
                      onPressed: () => setState(() => _yards.text = '$y'),
                    ),
                ],
              ),
            ],
            if (_hasScoring) ...[
              const SizedBox(height: 14),
              const Text(
                'Pontuação',
                style: TextStyle(
                  color: TaticsColors.mist,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    showCheckmark: false,
                    label: const Text('Normal'),
                    selected: _scoring == _ScoringMode.none,
                    onSelected: (_) =>
                        setState(() => _scoring = _ScoringMode.none),
                  ),
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text(
                      _type == StatEventType.interception
                          ? 'Pick Six (+6)'
                          : 'Touchdown (+6)',
                    ),
                    selected: _scoring == _ScoringMode.td,
                    onSelected: (_) =>
                        setState(() => _scoring = _ScoringMode.td),
                  ),
                  if (_type != StatEventType.interception)
                    ChoiceChip(
                      showCheckmark: false,
                      label: const Text('XP (+1)'),
                      selected: _scoring == _ScoringMode.xp1,
                      onSelected: (_) =>
                          setState(() => _scoring = _ScoringMode.xp1),
                    ),
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text(
                      _type == StatEventType.interception
                          ? 'Retorno XP (+2)'
                          : 'XP (+2)',
                    ),
                    selected: _scoring == _ScoringMode.xp2,
                    onSelected: (_) =>
                        setState(() => _scoring = _ScoringMode.xp2),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy ? null : _submit,
              icon: const Icon(Icons.check, size: 18),
              label: Text(
                _busy
                    ? 'Registrando...'
                    : 'Registrar ${_type.label.toLowerCase()}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineSection extends StatelessWidget {
  const _TimelineSection({
    required this.events,
    required this.playerMap,
    required this.canEdit,
    required this.onDelete,
  });

  final List<GameStatEvent> events;
  final Map<String, ChampionshipPlayer> playerMap;
  final bool canEdit;
  final ValueChanged<GameStatEvent> onDelete;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: TaticsColors.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: TaticsColors.line),
        ),
        child: const Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'Nenhum lance registrado neste jogo.',
            style: TextStyle(color: TaticsColors.mist),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < events.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Builder(
            builder: (context) {
              final ev = events[i];
              final primary =
                  playerMap[ev.primaryPlayerId]?.displayLabel ?? 'Jogador';
              final secondary =
                  playerMap[ev.secondaryPlayerId]?.displayLabel ?? '';
              final summary = _describe(ev, primary, secondary);
              final pts = ev.pointsScored;
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: TaticsColors.panel,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: pts > 0 ? TaticsColors.gold : TaticsColors.line,
                  ),
                ),
                child: ListTile(
                  leading: Icon(
                    ev.type.isOffense
                        ? Icons.sports_football_outlined
                        : Icons.shield_outlined,
                    color: pts > 0 ? TaticsColors.gold : TaticsColors.mist,
                  ),
                  title: Text(
                    summary,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${ev.type.label}${pts > 0 ? '  ·  +$pts pts' : ''}',
                    style: TextStyle(
                      color: pts > 0 ? TaticsColors.gold : TaticsColors.mist,
                      fontSize: 12,
                    ),
                  ),
                  trailing: canEdit
                      ? IconButton(
                          tooltip: 'Desfazer lance',
                          onPressed: () => onDelete(ev),
                          icon: const Icon(Icons.delete_outline, size: 20),
                        )
                      : null,
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  String _describe(GameStatEvent ev, String primary, String secondary) {
    final yds = ev.yards >= 0 ? '+${ev.yards} jd' : '${ev.yards} jd';
    final scoreTag = ev.touchdown
        ? (ev.type == StatEventType.interception ? ' · PICK SIX' : ' · TD')
        : ev.extraPoint > 0
        ? ' · XP +${ev.extraPoint}'
        : '';

    return switch (ev.type) {
      StatEventType.passComplete => '$primary → $secondary ($yds)$scoreTag',
      StatEventType.passIncomplete =>
        secondary.isEmpty
            ? '$primary — passe incompleto'
            : '$primary → $secondary (incompleto)',
      StatEventType.rush => '$primary — corrida ($yds)$scoreTag',
      StatEventType.interceptionThrown => '$primary — interceptado',
      StatEventType.flagPull => '$primary — flag retirada',
      StatEventType.sack => '$primary — sack',
      StatEventType.passDeflection => '$primary — passe desviado',
      StatEventType.interception =>
        ev.yards != 0
            ? '$primary — interceptação ($yds)$scoreTag'
            : '$primary — interceptação$scoreTag',
      StatEventType.safety => '$primary — safety (+2)',
    };
  }
}
