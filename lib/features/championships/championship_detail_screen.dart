import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/web_media.dart';
import '../../core/widgets/app_chrome.dart';
import '../../data/local/app_store.dart';
import '../../data/models/championship.dart';
import '../../data/models/team.dart';
import '../../data/models/user.dart';
import 'stat_cards.dart';
import 'stats_table.dart';

class ChampionshipDetailScreen extends StatefulWidget {
  const ChampionshipDetailScreen({
    super.key,
    required this.teamId,
    required this.championshipId,
  });

  final String teamId;
  final String championshipId;

  @override
  State<ChampionshipDetailScreen> createState() =>
      _ChampionshipDetailScreenState();
}

class _ChampionshipDetailScreenState extends State<ChampionshipDetailScreen> {
  int _tab = 0; // 0 = Jogos, 1 = Estatísticas, 2 = Elenco

  @override
  Widget build(BuildContext context) {
    final store = AppStoreScope.of(context);
    final team = store.teamById(widget.teamId);
    final champ = store.championshipById(widget.championshipId);
    if (team == null || !store.canUseTeam(widget.teamId)) {
      return AppChrome(
        title: 'Campeonato',
        leading: IconButton(
          tooltip: 'Times',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/teams'),
        ),
        child: const Center(child: Text('Você não tem acesso a este time.')),
      );
    }
    if (champ == null) {
      return AppChrome(
        title: 'Campeonato',
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/teams/${widget.teamId}'),
        ),
        child: const Center(child: Text('Campeonato não encontrado.')),
      );
    }

    final canEdit = store.canEditTeamContent(widget.teamId);
    final compact = MediaQuery.sizeOf(context).width < 700;
    final games = store.gamesOfChampionship(champ.id);
    final allEvents = store.eventsOfChampionship(champ.id);

    return AppChrome(
      title: champ.name,
      leading: IconButton(
        tooltip: team.name,
        icon: const Icon(Icons.arrow_back),
        onPressed: () => context.go('/teams/${widget.teamId}'),
      ),
      actions: [
        if (canEdit) ...[
          if (compact) ...[
            IconButton(
              tooltip: 'Adicionar jogador',
              onPressed: () => _addPlayer(context, champ),
              icon: const Icon(Icons.person_add_alt_1_outlined),
            ),
            IconButton.filled(
              tooltip: 'Novo jogo',
              onPressed: () => _createGame(context, champ),
              icon: const Icon(Icons.add),
            ),
          ] else ...[
            OutlinedButton.icon(
              onPressed: () => _addPlayer(context, champ),
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
              label: const Text('Adicionar jogador'),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => _createGame(context, champ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Novo jogo'),
            ),
          ],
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
          ChampionshipSummaryCard(
            championship: champ,
            teamName: team.name,
            games: games,
            eventsForGame: store.eventsOfGame,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                showCheckmark: false,
                label: Text('Jogos (${games.length})'),
                avatar: const Icon(Icons.sports_football_outlined, size: 16),
                selected: _tab == 0,
                onSelected: (_) => setState(() => _tab = 0),
              ),
              ChoiceChip(
                showCheckmark: false,
                label: const Text('Estatísticas'),
                avatar: const Icon(Icons.bar_chart_outlined, size: 16),
                selected: _tab == 1,
                onSelected: (_) => setState(() => _tab = 1),
              ),
              ChoiceChip(
                showCheckmark: false,
                label: Text('Elenco (${champ.players.length})'),
                avatar: const Icon(Icons.groups_outlined, size: 16),
                selected: _tab == 2,
                onSelected: (_) => setState(() => _tab = 2),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_tab == 0)
            _GamesSection(
              teamName: team.name,
              champ: champ,
              games: games,
              canEdit: canEdit,
              onCreateGame: () => _createGame(context, champ),
              onOpenGame: (game) => context.go(
                '/teams/${widget.teamId}/championships/${champ.id}/games/${game.id}',
              ),
              onDeleteGame: (game) => _confirmDeleteGame(context, game),
            )
          else if (_tab == 1)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FlagStatsPanel(
                  players: champ.players,
                  events: allEvents,
                  emptyHint:
                      'Abra um jogo e registre lances para ver as estatísticas do campeonato.',
                ),
                if (champ.players.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _ChampionshipPlayerCards(
                    teamName: team.name,
                    champ: champ,
                    games: games,
                    events: allEvents,
                  ),
                ],
              ],
            )
          else
            _RosterSection(
              champ: champ,
              canEdit: canEdit,
              onAddPlayer: () => _addPlayer(context, champ),
              onEditPlayer: (player) => _editPlayer(context, champ, player),
              onRemovePlayer: (player) => _removePlayer(context, champ, player),
            ),
        ],
      ),
    );
  }

  Future<void> _createGame(
    BuildContext context,
    ChampionshipRecord champ,
  ) async {
    final draft = await showDialog<_GameDraft>(
      context: context,
      builder: (context) => const _GameDialog(),
    );
    if (draft == null || !context.mounted) return;
    final store = AppStoreScope.of(context);
    try {
      final game = await store.createGame(
        championshipId: champ.id,
        opponent: draft.opponent,
        round: draft.round,
      );
      if (!context.mounted) return;
      context.go(
        '/teams/${widget.teamId}/championships/${champ.id}/games/${game.id}',
      );
    } on TeamException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _confirmDeleteGame(BuildContext context, GameRecord game) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir jogo'),
        content: Text(
          'Deseja excluir o jogo contra ${game.opponent} e todos os lances registrados?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await AppStoreScope.of(context).deleteGame(game.id);
    } on TeamException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _addPlayer(
    BuildContext context,
    ChampionshipRecord champ,
  ) async {
    final store = AppStoreScope.of(context);
    final teamMembers = <UserAccount>[
      for (final access in store.accessesOf(widget.teamId))
        if (access.isActive && store.userById(access.userId) != null)
          store.userById(access.userId)!,
    ];
    final existingUserIds = {
      for (final p in champ.players)
        if (p.userId.isNotEmpty) p.userId,
    };
    final availableMembers = [
      for (final member in teamMembers)
        if (!existingUserIds.contains(member.id)) member,
    ];

    final draft = await showDialog<_PlayerDraft>(
      context: context,
      builder: (context) => _PlayerDialog(members: availableMembers),
    );
    if (draft == null || !context.mounted) return;
    try {
      await store.addChampionshipPlayer(
        championshipId: champ.id,
        name: draft.name,
        number: draft.number,
        position: draft.position,
        userId: draft.userId,
        photoDataUrl: draft.photoDataUrl,
      );
    } on TeamException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _editPlayer(
    BuildContext context,
    ChampionshipRecord champ,
    ChampionshipPlayer player,
  ) async {
    final draft = await showDialog<_PlayerDraft>(
      context: context,
      builder: (context) => _PlayerDialog(members: const [], existing: player),
    );
    if (draft == null || !context.mounted) return;
    try {
      await AppStoreScope.of(context).updateChampionshipPlayer(
        championshipId: champ.id,
        player: player.copyWith(
          name: draft.name,
          number: draft.number,
          position: draft.position,
          photoDataUrl: draft.photoDataUrl,
        ),
      );
    } on TeamException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _removePlayer(
    BuildContext context,
    ChampionshipRecord champ,
    ChampionshipPlayer player,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover jogador'),
        content: Text('Remover ${player.displayLabel} deste campeonato?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await AppStoreScope.of(
        context,
      ).removeChampionshipPlayer(championshipId: champ.id, playerId: player.id);
    } on TeamException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

class _ChampionshipPlayerCards extends StatelessWidget {
  const _ChampionshipPlayerCards({
    required this.teamName,
    required this.champ,
    required this.games,
    required this.events,
  });

  final String teamName;
  final ChampionshipRecord champ;
  final List<GameRecord> games;
  final List<GameStatEvent> events;

  @override
  Widget build(BuildContext context) {
    final allLines = StatsCalculator.aggregate(champ.players, events);
    final activeLines = allLines
        .where((l) => l.hasOffenseStats || l.hasDefenseStats)
        .toList();
    final lines = activeLines.isNotEmpty ? activeLines : allLines;
    final gamesLabel = games.length == 1 ? '1 JOGO' : '${games.length} JOGOS';
    final subtitle = champ.season.isEmpty
        ? champ.name
        : '${champ.name}  ·  ${champ.season}';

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
                'Cards dos jogadores no campeonato',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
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
                      badge: gamesLabel,
                      gamesCount: games.length,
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

class _GamesSection extends StatelessWidget {
  const _GamesSection({
    required this.teamName,
    required this.champ,
    required this.games,
    required this.canEdit,
    required this.onCreateGame,
    required this.onOpenGame,
    required this.onDeleteGame,
  });

  final String teamName;
  final ChampionshipRecord champ;
  final List<GameRecord> games;
  final bool canEdit;
  final VoidCallback onCreateGame;
  final ValueChanged<GameRecord> onOpenGame;
  final ValueChanged<GameRecord> onDeleteGame;

  @override
  Widget build(BuildContext context) {
    final store = AppStoreScope.of(context);
    if (games.isEmpty) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: TaticsColors.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: TaticsColors.line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nenhum jogo cadastrado neste campeonato.',
                style: TextStyle(color: TaticsColors.mist),
              ),
              if (canEdit) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onCreateGame,
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar jogo'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < games.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final game = games[i];
              final events = store.eventsOfGame(game.id);
              final myScore = StatsCalculator.teamScore(events);
              return Material(
                color: TaticsColors.panel,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: game.isLive ? TaticsColors.gold : TaticsColors.line,
                  ),
                ),
                child: InkWell(
                  onTap: () => onOpenGame(game),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: game.isLive
                                          ? TaticsColors.gold.withValues(
                                              alpha: 0.16,
                                            )
                                          : TaticsColors.panelLift,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      game.status.label,
                                      style: TextStyle(
                                        color: game.isLive
                                            ? TaticsColors.gold
                                            : TaticsColors.mist,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (game.round.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      game.round,
                                      style: const TextStyle(
                                        color: TaticsColors.mist,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '$teamName  $myScore × ${game.opponentScore}  ${game.opponent}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${events.length} lance(s) registrado(s)',
                                style: const TextStyle(
                                  color: TaticsColors.mist,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (canEdit)
                          IconButton(
                            tooltip: 'Excluir jogo',
                            onPressed: () => onDeleteGame(game),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        const Icon(
                          Icons.chevron_right,
                          color: TaticsColors.mist,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _RosterSection extends StatelessWidget {
  const _RosterSection({
    required this.champ,
    required this.canEdit,
    required this.onAddPlayer,
    required this.onEditPlayer,
    required this.onRemovePlayer,
  });

  final ChampionshipRecord champ;
  final bool canEdit;
  final VoidCallback onAddPlayer;
  final ValueChanged<ChampionshipPlayer> onEditPlayer;
  final ValueChanged<ChampionshipPlayer> onRemovePlayer;

  @override
  Widget build(BuildContext context) {
    if (champ.players.isEmpty) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: TaticsColors.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: TaticsColors.line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nenhum jogador inscrito neste campeonato.',
                style: TextStyle(color: TaticsColors.mist),
              ),
              if (canEdit) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onAddPlayer,
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: const Text('Adicionar jogador'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < champ.players.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              color: TaticsColors.panel,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: TaticsColors.line),
            ),
            child: ListTile(
              leading: PlayerAvatar(player: champ.players[i], size: 42),
              title: Text(
                champ.players[i].displayLabel,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: champ.players[i].position.isEmpty
                  ? null
                  : Text(
                      champ.players[i].position,
                      style: const TextStyle(color: TaticsColors.mist),
                    ),
              trailing: canEdit
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Editar jogador',
                          onPressed: () => onEditPlayer(champ.players[i]),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: 'Remover jogador',
                          onPressed: () => onRemovePlayer(champ.players[i]),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    )
                  : null,
            ),
          ),
        ],
      ],
    );
  }
}

class _GameDraft {
  const _GameDraft({required this.opponent, required this.round});

  final String opponent;
  final String round;
}

class _GameDialog extends StatefulWidget {
  const _GameDialog();

  @override
  State<_GameDialog> createState() => _GameDialogState();
}

class _GameDialogState extends State<_GameDialog> {
  final _opponent = TextEditingController();
  final _round = TextEditingController();

  @override
  void dispose() {
    _opponent.dispose();
    _round.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Novo jogo'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _opponent,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Adversário',
                  hintText: 'Ex.: São Paulo Storm',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _round,
                decoration: const InputDecoration(
                  labelText: 'Rodada / Fase (opcional)',
                  hintText: 'Ex.: Rodada 1, Semifinal',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (_opponent.text.trim().isEmpty) return;
            Navigator.pop(
              context,
              _GameDraft(opponent: _opponent.text, round: _round.text),
            );
          },
          child: const Text('Criar jogo'),
        ),
      ],
    );
  }
}

class _PlayerDraft {
  const _PlayerDraft({
    required this.name,
    required this.number,
    required this.position,
    required this.userId,
    required this.photoDataUrl,
  });

  final String name;
  final String number;
  final String position;
  final String userId;
  final String photoDataUrl;
}

class _PlayerDialog extends StatefulWidget {
  const _PlayerDialog({required this.members, this.existing});

  final List<UserAccount> members;
  final ChampionshipPlayer? existing;

  @override
  State<_PlayerDialog> createState() => _PlayerDialogState();
}

class _PlayerDialogState extends State<_PlayerDialog> {
  late final TextEditingController _name;
  late final TextEditingController _number;
  late final TextEditingController _position;
  late String _selectedUserId;
  late String _photoDataUrl;
  bool _pickingPhoto = false;

  static const _quickPositions = [
    'QB',
    'WR',
    'C',
    'RB',
    'CB',
    'LB',
    'RUSH',
    'S',
  ];

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _number = TextEditingController(text: widget.existing?.number ?? '');
    _position = TextEditingController(text: widget.existing?.position ?? '');
    _selectedUserId = widget.existing?.userId ?? '';
    _photoDataUrl = widget.existing?.photoDataUrl ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    _position.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    setState(() => _pickingPhoto = true);
    try {
      final dataUrl = await pickPlayerPhotoDataUrl();
      if (dataUrl != null && mounted) {
        setState(() => _photoDataUrl = dataUrl);
      }
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final preview = ChampionshipPlayer(
      id: widget.existing?.id ?? 'preview',
      name: _name.text.trim().isEmpty ? 'Jogador' : _name.text.trim(),
      number: _number.text.trim(),
      position: _position.text.trim(),
      photoDataUrl: _photoDataUrl,
    );

    return AlertDialog(
      title: Text(
        editing ? 'Editar jogador' : 'Adicionar jogador ao campeonato',
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  PlayerAvatar(
                    player: preview,
                    size: 64,
                    borderRadius: 16,
                    goldBorder: _photoDataUrl.isNotEmpty,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickingPhoto ? null : _pickPhoto,
                          icon: const Icon(
                            Icons.photo_camera_outlined,
                            size: 18,
                          ),
                          label: Text(
                            _pickingPhoto
                                ? 'Carregando...'
                                : (_photoDataUrl.isEmpty
                                      ? 'Adicionar foto'
                                      : 'Trocar foto'),
                          ),
                        ),
                        if (_photoDataUrl.isNotEmpty)
                          TextButton(
                            onPressed: () => setState(() => _photoDataUrl = ''),
                            child: const Text('Remover foto'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (!editing && widget.members.isNotEmpty) ...[
                const Text(
                  'Membros do time (opcional)',
                  style: TextStyle(color: TaticsColors.mist, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final member in widget.members)
                      ChoiceChip(
                        showCheckmark: false,
                        label: Text(member.name),
                        selected: _selectedUserId == member.id,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedUserId = member.id;
                              _name.text = member.name;
                            } else {
                              _selectedUserId = '';
                            }
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _name,
                autofocus: editing || widget.members.isEmpty,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Nome do jogador'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 100,
                    child: TextField(
                      controller: _number,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Número',
                        hintText: '12',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _position,
                      decoration: const InputDecoration(
                        labelText: 'Posição',
                        hintText: 'QB, WR, CB...',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final pos in _quickPositions)
                    ActionChip(
                      label: Text(pos),
                      onPressed: () => setState(() => _position.text = pos),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (_name.text.trim().isEmpty) return;
            Navigator.pop(
              context,
              _PlayerDraft(
                name: _name.text,
                number: _number.text,
                position: _position.text,
                userId: _selectedUserId,
                photoDataUrl: _photoDataUrl,
              ),
            );
          },
          child: Text(editing ? 'Salvar' : 'Adicionar'),
        ),
      ],
    );
  }
}
