import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_chrome.dart';
import '../../data/local/app_store.dart';
import '../../data/models/field_spec.dart';
import '../../data/models/formations.dart';
import '../../data/models/ids.dart';
import '../../data/models/play.dart';
import '../field/flag_football_field.dart';
import '../playback/play_playback.dart';

class PlayEditorScreen extends StatefulWidget {
  const PlayEditorScreen({
    super.key,
    required this.playbookId,
    this.playId,
    this.shotgun = false,
    this.blank = false,
    this.defensePlay = false,
  });

  final String playbookId;
  final String? playId;
  final bool shotgun;
  final bool blank;
  final bool defensePlay;

  @override
  State<PlayEditorScreen> createState() => _PlayEditorScreenState();
}

class _PlayEditorScreenState extends State<PlayEditorScreen>
    with TickerProviderStateMixin {
  late Play _draft;
  EditorTool _tool = EditorTool.move;
  PositionTemplate _offenseTemplate = PositionTemplate.offense.first;
  PositionTemplate _defenseTemplate = PositionTemplate.defense.first;
  String? _selectedPlayerId;
  String? _selectedZoneId;
  List<Offset> _draftPoints = [];
  RouteKind? _draftKind;
  Color _draftColor = Colors.white;
  CoverageZone? _draftZone;
  Offset? _zoneStart;
  String? _draggingId;
  String? _draggingZoneId;
  Play? _dragOrigin;
  bool _handledGesture = false;
  final List<Play> _undo = [];
  late final TextEditingController _name;
  late final AnimationController _playback;
  FieldViewOptions _options = const FieldViewOptions.editor();
  OffenseFormation _offenseFormation = OffenseFormation.spread;
  DefenseFormation _defenseFormation = DefenseFormation.cover1;
  bool _defenseFocus = false;
  bool _drawingRoute = false;
  bool _ready = false;
  bool _readOnly = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _playback = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    final store = AppStoreScope.of(context);
    final book = store.playbookById(widget.playbookId);
    _readOnly = book == null || !store.canEditTeamContent(book.teamId);
    if (widget.playId != null) {
      _draft =
          store.playById(widget.playId!)?.copyWith() ??
          Play.blank(playbookId: widget.playbookId);
      _defenseFocus = _draft.offenseCount == 0 && _draft.defenseCount > 0;
      _offenseFormation = OffenseFormation.byLabel(_draft.formation);
      _defenseFormation = DefenseFormation.byLabel(_draft.formation);
    } else if (_readOnly) {
      _draft = Play.blank(playbookId: widget.playbookId);
    } else if (widget.blank && !widget.shotgun) {
      _draft = Play.blank(playbookId: widget.playbookId);
      _defenseFocus = widget.defensePlay;
    } else if (widget.defensePlay) {
      _defenseFocus = true;
      _defenseFormation = DefenseFormation.cover1;
      _draft = _defenseFormation.create(playbookId: widget.playbookId);
    } else {
      _defenseFocus = false;
      _offenseFormation = OffenseFormation.spread;
      _draft = _offenseFormation.create(playbookId: widget.playbookId);
    }
    _name.text = _draft.name;
    _ready = true;
    if (_readOnly && widget.playId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Só técnico ou gerente podem criar jogadas.'),
          ),
        );
        context.go('/playbooks/${widget.playbookId}');
      });
    }
  }

  @override
  void dispose() {
    _playback.dispose();
    _name.dispose();
    super.dispose();
  }

  FieldPlayer? get _selectedPlayer {
    for (final player in _draft.players) {
      if (player.id == _selectedPlayerId) return player;
    }
    return null;
  }

  void _pushUndo(Play snapshot) {
    _undo.add(snapshot);
    if (_undo.length > 40) _undo.removeAt(0);
  }

  void _resetPlayback() {
    if (_playback.isAnimating || _playback.value != 0) {
      _playback
        ..stop()
        ..reset();
    }
  }

  void _commit(Play next) {
    _resetPlayback();
    _pushUndo(_draft.snapshot());
    setState(() => _draft = next);
  }

  void _replace(Play next) => setState(() => _draft = next);

  void _undoLast() {
    if (_undo.isEmpty) return;
    setState(() {
      _draft = _undo.removeLast();
      _draftPoints = [];
      _draftZone = null;
      _draggingId = null;
      _selectedPlayerId = null;
    });
  }

  FieldPlayer? _hitPlayer(Offset yards, {double radius = 1.25}) {
    FieldPlayer? best;
    var bestDistance = radius;
    for (final player in _draft.players) {
      final distance = (player.yards - yards).distance;
      if (distance <= bestDistance) {
        best = player;
        bestDistance = distance;
      }
    }
    return best;
  }

  CoverageZone? _hitZone(Offset yards) {
    for (final zone in _draft.zones.reversed) {
      if (zone.contains(yards)) return zone;
    }
    return null;
  }

  String? _hitRoute(Offset yards, {double radius = 1.4}) {
    for (final route in _draft.routes.reversed) {
      for (var i = 1; i < route.points.length; i++) {
        if (_distanceToSegment(yards, route.points[i - 1], route.points[i]) <=
            radius) {
          return route.id;
        }
      }
    }
    return null;
  }

  double _distanceToSegment(Offset point, Offset a, Offset b) {
    final length2 = (b - a).distanceSquared;
    if (length2 == 0) return (point - a).distance;
    final t =
        ((point.dx - a.dx) * (b.dx - a.dx) +
            (point.dy - a.dy) * (b.dy - a.dy)) /
        length2;
    final clamped = t.clamp(0.0, 1.0);
    return (point -
            Offset(
              a.dx + (b.dx - a.dx) * clamped,
              a.dy + (b.dy - a.dy) * clamped,
            ))
        .distance;
  }

  void _onTap(Offset yards) {
    if (_handledGesture) return;
    _resetPlayback();
    switch (_tool) {
      case EditorTool.pan:
        break;
      case EditorTool.move:
        final player = _hitPlayer(yards);
        setState(() {
          _selectedPlayerId = player?.id;
          _selectedZoneId = player == null ? _hitZone(yards)?.id : null;
        });
      case EditorTool.addOffense:
        _addPlayer(_offenseTemplate, yards);
      case EditorTool.addDefense:
        _addPlayer(_defenseTemplate, yards);
      case EditorTool.route:
        _handleRouteTap(yards);
      case EditorTool.pass:
        _handlePassTap(yards);
      case EditorTool.man:
        _handleManTap(yards);
      case EditorTool.zone:
        break;
      case EditorTool.erase:
        _eraseAt(yards);
    }
  }

  void _addPlayer(PositionTemplate template, Offset yards) {
    final player = FieldPlayer(
      id: newId(),
      side: template.side,
      label: template.label,
      color: template.color,
      x: yards.dx,
      y: yards.dy,
    );
    _commit(_draft.copyWith(players: [..._draft.players, player]));
    setState(() => _selectedPlayerId = player.id);
  }

  void _handleRouteTap(Offset yards) {
    if (_draftPoints.isEmpty) {
      final player = _hitPlayer(yards);
      if (player == null) return;
      setState(() {
        _selectedPlayerId = player.id;
        _draftPoints = [player.yards];
        _draftKind = RouteKind.route;
        _draftColor = TaticsColors.route;
      });
      return;
    }
    setState(() => _draftPoints = [..._draftPoints, yards]);
  }

  void _handlePassTap(Offset yards) {
    final start = _hitPlayer(yards)?.yards ?? yards;
    if (_draftPoints.isEmpty) {
      setState(() {
        _draftPoints = [start];
        _draftKind = RouteKind.pass;
        _draftColor = TaticsColors.pass;
        _selectedPlayerId = _hitPlayer(yards)?.id;
      });
      return;
    }
    _finishStroke([..._draftPoints, start], RouteKind.pass, TaticsColors.pass);
  }

  void _handleManTap(Offset yards) {
    final player = _hitPlayer(yards);
    if (player == null) return;
    if (_draftPoints.isEmpty) {
      if (player.side != TeamSide.defense) return;
      setState(() {
        _selectedPlayerId = player.id;
        _draftPoints = [player.yards];
        _draftKind = RouteKind.man;
        _draftColor = TaticsColors.manCoverage;
      });
      return;
    }
    if (player.side != TeamSide.offense) return;
    final defenderId = _selectedPlayerId;
    _finishStroke(
      [..._draftPoints, player.yards],
      RouteKind.man,
      TaticsColors.manCoverage,
    );
    if (defenderId != null) {
      _replace(
        _draft.copyWith(
          players: [
            for (final item in _draft.players)
              if (item.id == defenderId)
                item.copyWith(coverage: 'MAN')
              else
                item,
          ],
        ),
      );
    }
  }

  void _finishStroke(List<Offset> points, RouteKind kind, Color color) {
    if (points.length < 2) {
      setState(() => _draftPoints = []);
      return;
    }
    _commit(
      _draft.copyWith(
        routes: [
          ..._draft.routes,
          RouteStroke(
            id: newId(),
            kind: kind,
            color: color,
            points: points,
            playerId: _selectedPlayerId,
          ),
        ],
      ),
    );
    setState(() {
      _draftPoints = [];
      _draftKind = null;
    });
  }

  void _completeDraft() {
    if (_draftPoints.length < 2) {
      setState(() => _draftPoints = []);
      return;
    }
    _finishStroke(_draftPoints, _draftKind ?? RouteKind.route, _draftColor);
  }

  void _eraseAt(Offset yards) {
    final player = _hitPlayer(yards);
    if (player != null) {
      _commit(
        _draft.copyWith(
          players: _draft.players
              .where((item) => item.id != player.id)
              .toList(),
          routes: _draft.routes
              .where((route) => route.playerId != player.id)
              .toList(),
        ),
      );
      setState(() {
        if (_selectedPlayerId == player.id) _selectedPlayerId = null;
      });
      return;
    }
    final zone = _hitZone(yards);
    if (zone != null) {
      _commit(
        _draft.copyWith(
          zones: _draft.zones.where((item) => item.id != zone.id).toList(),
        ),
      );
      return;
    }
    final routeId = _hitRoute(yards);
    if (routeId != null) {
      _commit(
        _draft.copyWith(
          routes: _draft.routes.where((route) => route.id != routeId).toList(),
        ),
      );
    }
  }

  void _onPanStart(Offset yards) {
    if (_tool == EditorTool.addOffense || _tool == EditorTool.addDefense) {
      _onTap(yards);
      _handledGesture = true;
      return;
    }
    if (_tool == EditorTool.zone) {
      _zoneStart = yards;
      setState(() => _draftZone = CoverageZone.fromCorners(yards, yards));
      return;
    }
    if (_tool == EditorTool.move) {
      final player = _hitPlayer(yards);
      if (player != null) {
        _dragOrigin = _draft.snapshot();
        _draggingId = player.id;
        setState(() {
          _selectedPlayerId = player.id;
          _selectedZoneId = null;
        });
        return;
      }
      final zone = _hitZone(yards);
      if (zone != null) {
        _dragOrigin = _draft.snapshot();
        _draggingZoneId = zone.id;
        setState(() => _selectedZoneId = zone.id);
      }
      return;
    }
    if (_tool == EditorTool.route) {
      _drawingRoute = true;
      if (_draftPoints.isEmpty) {
        _handleRouteTap(yards);
      } else {
        setState(() => _draftPoints = [..._draftPoints, yards]);
      }
    }
  }

  void _onPanUpdate(Offset yards) {
    if (_tool == EditorTool.zone && _zoneStart != null) {
      setState(() => _draftZone = CoverageZone.fromCorners(_zoneStart!, yards));
      return;
    }
    if (_tool == EditorTool.move && _draggingId != null) {
      _replace(
        _draft.copyWith(
          players: [
            for (final player in _draft.players)
              if (player.id == _draggingId)
                player.copyWith(x: yards.dx, y: yards.dy)
              else
                player,
          ],
        ),
      );
      return;
    }
    if (_tool == EditorTool.move && _draggingZoneId != null) {
      _replace(
        _draft.copyWith(
          zones: [
            for (final zone in _draft.zones)
              if (zone.id == _draggingZoneId)
                zone.copyWith(x: yards.dx, y: yards.dy)
              else
                zone,
          ],
        ),
      );
      return;
    }
    if (_tool == EditorTool.route && _draftPoints.isNotEmpty) {
      final last = _draftPoints.last;
      if ((yards - last).distance >= 0.35) {
        setState(() => _draftPoints = [..._draftPoints, yards]);
      }
    }
  }

  Future<void> _onPanEnd() async {
    _handledGesture = false;
    if (_tool == EditorTool.zone && _draftZone != null) {
      final zone = _draftZone!;
      setState(() {
        _draftZone = null;
        _zoneStart = null;
      });
      if (zone.rx >= 1.2 && zone.ry >= 1.2 && mounted) {
        final label = await _askZoneLabel();
        if (label != null && mounted) {
          _commit(
            _draft.copyWith(
              zones: [
                ..._draft.zones,
                zone.copyWith(label: label),
              ],
            ),
          );
        }
      }
    }
    if (_draggingId != null || _draggingZoneId != null) {
      if (_dragOrigin != null) _pushUndo(_dragOrigin!);
      _draggingId = null;
      _draggingZoneId = null;
      _dragOrigin = null;
    }
    if (_drawingRoute) {
      setState(() => _drawingRoute = false);
    }
  }

  Future<String?> _askZoneLabel() async {
    String selected = PositionTemplate.zoneLabels.first;
    final custom = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Cobertura'),
          content: StatefulBuilder(
            builder: (context, setLocal) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final label in PositionTemplate.zoneLabels)
                        ChoiceChip(
                          showCheckmark: false,
                          label: Text(label),
                          selected: selected == label,
                          onSelected: (_) => setLocal(() => selected = label),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: custom,
                    decoration: const InputDecoration(
                      labelText: 'Ou nome personalizado',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                custom.text.trim().isEmpty ? selected : custom.text.trim(),
              ),
              child: const Text('Aplicar'),
            ),
          ],
        );
      },
    );
    custom.dispose();
    return result;
  }

  Future<void> _customPlayer(TeamSide side) async {
    final label = TextEditingController(
      text: side == TeamSide.offense ? 'WR' : 'DB',
    );
    Color color = side == TeamSide.offense
        ? const Color(0xFF38BDF8)
        : const Color(0xFF94A3B8);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            side == TeamSide.offense
                ? 'Jogador de ataque'
                : 'Jogador de defesa',
          ),
          content: StatefulBuilder(
            builder: (context, setLocal) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: label,
                    maxLength: 4,
                    decoration: const InputDecoration(
                      labelText: 'Sigla no campo',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final swatch in const [
                        Color(0xFFE7C15A),
                        Color(0xFF2B6CB0),
                        Color(0xFFC53030),
                        Color(0xFF2F9E44),
                        Color(0xFFDD6B20),
                        Color(0xFF7C3AED),
                        Color(0xFF334155),
                        Color(0xFF38BDF8),
                      ])
                        GestureDetector(
                          onTap: () => setLocal(() => color = swatch),
                          child: CircleAvatar(
                            radius: 14,
                            backgroundColor: swatch,
                            child: color == swatch
                                ? const Icon(
                                    Icons.check,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Usar'),
            ),
          ],
        );
      },
    );
    final text = label.text.trim().isEmpty
        ? 'P'
        : label.text.trim().toUpperCase();
    label.dispose();
    if (ok == true && mounted) {
      setState(() {
        final template = PositionTemplate(
          label: text,
          color: color,
          side: side,
        );
        if (side == TeamSide.offense) {
          _tool = EditorTool.addOffense;
          _offenseTemplate = template;
        } else {
          _tool = EditorTool.addDefense;
          _defenseTemplate = template;
        }
      });
    }
  }

  Future<void> _save() async {
    _completeDraft();
    if (_readOnly) return;
    final named = _draft.copyWith(
      name: _name.text.trim().isEmpty ? 'Nova jogada' : _name.text.trim(),
    );
    await AppStoreScope.of(context).savePlay(named);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Jogada salva no playbook.')));
    context.go('/playbooks/${widget.playbookId}');
  }

  void _selectTool(EditorTool tool) {
    setState(() {
      _tool = tool;
      _draftPoints = [];
      _drawingRoute = false;
      _draftZone = null;
      _draftKind = switch (tool) {
        EditorTool.pass => RouteKind.pass,
        EditorTool.man => RouteKind.man,
        _ => null,
      };
    });
  }

  void _applyOffenseFormation(OffenseFormation formation) {
    final offense = formation.buildOffense(los: _draft.losYards);
    final keepDefense = _draft.defenseCount > 0;
    final defense = keepDefense
        ? _defenseFormation.build(los: _draft.losYards, offense: offense)
        : const <FieldPlayer>[];
    _commit(
      _draft.copyWith(
        formation: formation.label,
        players: [...offense, ...defense],
        routes: const [],
        zones: const [],
      ),
    );
    setState(() {
      _offenseFormation = formation;
      _defenseFocus = false;
    });
  }

  void _applyDefenseFormation(DefenseFormation formation) {
    final offense = [
      for (final player in _draft.players)
        if (player.side == TeamSide.offense) player,
    ];
    final defense = formation.build(los: _draft.losYards, offense: offense);
    _commit(
      _draft.copyWith(
        formation: formation.label,
        players: [...offense, ...defense],
        routes: [
          for (final route in _draft.routes)
            if (route.kind != RouteKind.man) route,
        ],
        zones: const [],
      ),
    );
    setState(() {
      _defenseFormation = formation;
      _defenseFocus = true;
    });
  }

  void _addDefense() {
    if (_draft.defenseCount > 0) return;
    final offense = [
      for (final player in _draft.players)
        if (player.side == TeamSide.offense) player,
    ];
    final defense = _defenseFormation.build(
      los: _draft.losYards,
      offense: offense,
    );
    if (defense.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível montar a defesa.')),
      );
      return;
    }
    _commit(
      _draft.copyWith(
        players: [..._draft.players, ...defense],
        formation: _defenseFocus ? _defenseFormation.label : _draft.formation,
      ),
    );
  }

  void _addOffense() {
    if (_draft.offenseCount > 0) return;
    final offense = _offenseFormation.buildOffense(los: _draft.losYards);
    final defense = [
      for (final player in _draft.players)
        if (player.side == TeamSide.defense) player,
    ];
    final alignedDefense = defense.isEmpty
        ? defense
        : _defenseFormation.build(los: _draft.losYards, offense: offense);
    _commit(
      _draft.copyWith(
        players: [...offense, ...alignedDefense],
        formation: _offenseFormation.label,
      ),
    );
  }

  void _removeDefense() {
    final defenseIds = {
      for (final player in _draft.players)
        if (player.side == TeamSide.defense) player.id,
    };
    if (defenseIds.isEmpty && _draft.zones.isEmpty) return;
    _commit(
      _draft.copyWith(
        players: [
          for (final player in _draft.players)
            if (player.side != TeamSide.defense) player,
        ],
        routes: [
          for (final route in _draft.routes)
            if (route.kind != RouteKind.man &&
                (route.playerId == null ||
                    !defenseIds.contains(route.playerId)))
              route,
        ],
        zones: const [],
      ),
    );
    setState(() {
      if (_selectedPlayerId != null && defenseIds.contains(_selectedPlayerId)) {
        _selectedPlayerId = null;
      }
      _selectedZoneId = null;
    });
  }

  void _togglePlayback() {
    if (_playback.isAnimating) {
      _playback
        ..stop()
        ..reset();
      setState(() {});
      return;
    }
    _completeDraft();
    final hasRoutes = _draft.routes.any(
      (route) => route.kind == RouteKind.route && route.points.length >= 2,
    );
    final hasPrimary = _draft.players.any((player) => player.isPrimary);
    if (!hasRoutes && !hasPrimary) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Desenhe as rotas e marque um alvo principal para o passe.',
          ),
        ),
      );
      return;
    }
    if (PlayPlayback.quarterback(_draft) == null || !hasPrimary) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'O passe sai do QB para o jogador marcado como alvo principal.',
          ),
        ),
      );
    }
    _playback.forward(from: 0);
  }

  void _updateSelected(FieldPlayer Function(FieldPlayer) fn) {
    final current = _selectedPlayer;
    if (current == null) return;
    _commit(
      _draft.copyWith(
        players: [
          for (final player in _draft.players)
            if (player.id == current.id) fn(player) else player,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final screenWidth = MediaQuery.sizeOf(context).width;
    final wide = screenWidth >= 980;
    final compact = screenWidth < 700;
    final field = AnimatedBuilder(
      animation: _playback,
      builder: (context, _) {
        final playing = _playback.isAnimating || _playback.value > 0;
        final frame = playing ? PlayPlayback.at(_draft, _playback.value) : null;
        return FlagFootballField(
          options: _options,
          play: _draft,
          selectedPlayerId: _selectedPlayerId,
          selectedZoneId: _selectedZoneId,
          draftPoints: _draftPoints,
          draftKind: _draftKind,
          draftColor: _draftColor,
          draftZone: _draftZone,
          livePositions: frame?.positions,
          ballYards: frame?.ball,
          interactive: true,
          editorEnabled:
              !_readOnly && !_playback.isAnimating && _tool != EditorTool.pan,
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          onTapYards: _readOnly ? null : _onTap,
          onPanStartYards: _readOnly ? null : _onPanStart,
          onPanUpdateYards: _readOnly ? null : _onPanUpdate,
          onPanEnd: _readOnly ? null : _onPanEnd,
          showRouteActions:
              !_readOnly &&
              !_drawingRoute &&
              _tool == EditorTool.route &&
              _draftKind == RouteKind.route &&
              _draftPoints.length >= 2,
          onConfirmRoute: _completeDraft,
          onCancelRoute: () => setState(() {
            _draftPoints = [];
            _draftKind = null;
          }),
        );
      },
    );

    return AppChrome(
      title: 'Jogada',
      maxWidth: null,
      leading: IconButton(
        tooltip: 'Voltar',
        icon: const Icon(Icons.arrow_back),
        onPressed: () => context.go('/playbooks/${widget.playbookId}'),
      ),
      titleWidget: TextField(
        controller: _name,
        readOnly: _readOnly,
        decoration: InputDecoration(
          hintText: _readOnly ? _draft.name : 'Nome da jogada',
          border: InputBorder.none,
          isDense: true,
        ),
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
      ),
      actions: [
        AnimatedBuilder(
          animation: _playback,
          builder: (context, _) {
            final playing = _playback.isAnimating;
            return IconButton.filledTonal(
              tooltip: playing ? 'Parar' : 'Play da jogada',
              onPressed: _togglePlayback,
              icon: Icon(playing ? Icons.stop : Icons.play_arrow),
            );
          },
        ),
        if (!_readOnly) ...[
          IconButton(
            tooltip: 'Desfazer',
            onPressed: _undo.isEmpty ? null : _undoLast,
            icon: const Icon(Icons.undo),
          ),
          if (compact)
            IconButton.filled(
              tooltip: 'Salvar',
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
            )
          else ...[
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Salvar'),
            ),
          ],
        ],
      ],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: Text(
              _readOnly
                  ? 'Modo visualização. Use o play para ver as rotas.'
                  : _hint,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: TaticsColors.mist),
            ),
          ),
          Expanded(
            child: _readOnly
                ? field
                : wide
                ? Row(
                    children: [
                      SizedBox(width: 270, child: _palette(vertical: true)),
                      Expanded(child: field),
                      SizedBox(width: 260, child: _inspector()),
                    ],
                  )
                : Column(
                    children: [
                      _palette(vertical: false),
                      Expanded(child: field),
                    ],
                  ),
          ),
          if (!_readOnly && !wide && _selectedPlayer != null)
            SizedBox(height: 150, child: _inspector()),
        ],
      ),
    );
  }

  Widget _palette({required bool vertical}) {
    final tools = [
      (EditorTool.move, 'Mover', Icons.open_with),
      (EditorTool.addOffense, 'Ataque', Icons.circle),
      (EditorTool.addDefense, 'Defesa', Icons.crop_square),
      (EditorTool.route, 'Rota', Icons.timeline),
      (EditorTool.pass, 'Passe', Icons.arrow_outward),
      (EditorTool.zone, 'Zona', Icons.bubble_chart_outlined),
      (EditorTool.man, 'Homem', Icons.sync_alt),
      (EditorTool.erase, 'Apagar', Icons.delete_outline),
      (EditorTool.pan, 'Campo', Icons.pan_tool_alt_outlined),
    ];

    final chips = [
      for (final item in tools)
        Padding(
          padding: const EdgeInsets.only(right: 6, bottom: 6),
          child: ChoiceChip(
            showCheckmark: false,
            label: Text(item.$2),
            avatar: Icon(item.$3, size: 16),
            selected: _tool == item.$1,
            onSelected: (_) => _selectTool(item.$1),
          ),
        ),
      if (_draft.defenseCount == 0)
        Padding(
          padding: const EdgeInsets.only(right: 6, bottom: 6),
          child: FilledButton.tonalIcon(
            onPressed: _addDefense,
            icon: const Icon(Icons.shield_outlined, size: 16),
            label: const Text('Adicionar defesa'),
          ),
        ),
      if (_draft.defenseCount > 0)
        Padding(
          padding: const EdgeInsets.only(right: 6, bottom: 6),
          child: OutlinedButton.icon(
            onPressed: _removeDefense,
            icon: const Icon(Icons.shield_outlined, size: 16),
            label: const Text('Retirar defesa'),
          ),
        ),
      if (_draft.offenseCount == 0)
        Padding(
          padding: const EdgeInsets.only(right: 6, bottom: 6),
          child: FilledButton.tonalIcon(
            onPressed: _addOffense,
            icon: const Icon(Icons.groups_2_outlined, size: 16),
            label: const Text('Adicionar ataque'),
          ),
        ),
    ];

    final extras = [
      if (_tool == EditorTool.addOffense || _tool == EditorTool.addDefense) ...[
        const SizedBox(height: 8),
        Text(
          _tool == EditorTool.addOffense
              ? 'Posição de ataque'
              : 'Posição de defesa',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          children: [
            for (final template
                in _tool == EditorTool.addOffense
                    ? PositionTemplate.offense
                    : PositionTemplate.defense)
              ChoiceChip(
                showCheckmark: false,
                label: Text(template.label),
                selected: _tool == EditorTool.addOffense
                    ? _offenseTemplate.label == template.label &&
                          _offenseTemplate.color == template.color
                    : _defenseTemplate.label == template.label &&
                          _defenseTemplate.color == template.color,
                selectedColor: template.color,
                onSelected: (_) {
                  setState(() {
                    if (_tool == EditorTool.addOffense) {
                      _offenseTemplate = template;
                    } else {
                      _defenseTemplate = template;
                    }
                  });
                },
              ),
            ActionChip(
              label: const Text('Personalizar'),
              onPressed: () => _customPlayer(
                _tool == EditorTool.addOffense
                    ? TeamSide.offense
                    : TeamSide.defense,
              ),
            ),
          ],
        ),
      ],
    ];

    if (!vertical) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _formationPicker(),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: chips),
            ),
            ...extras,
            _fieldScaleSlider(),
          ],
        ),
      );
    }

    return Material(
      color: TaticsColors.panel,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          const Text(
            'Ferramentas',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          _formationPicker(),
          const SizedBox(height: 10),
          Wrap(children: chips),
          ...extras,
          const SizedBox(height: 16),
          FilterChip(
            label: const Text('Mostrar no-run'),
            selected: _options.showNoRunZones,
            onSelected: (value) {
              setState(
                () => _options = _options.copyWith(showNoRunZones: value),
              );
            },
          ),
          const SizedBox(height: 16),
          _fieldScaleSlider(),
          const SizedBox(height: 12),
          Text(
            'Ataque ${_draft.offenseCount}  ·  Defesa ${_draft.defenseCount}  ·  '
            'Zonas ${_draft.zones.length}',
            style: const TextStyle(color: TaticsColors.mist),
          ),
        ],
      ),
    );
  }

  Widget _formationPicker() {
    if (_defenseFocus) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<DefenseFormation>(
            key: ValueKey('def-${_defenseFormation.name}'),
            initialValue: _defenseFormation,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Formação da defesa',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            items: [
              for (final formation in DefenseFormation.values)
                DropdownMenuItem(
                  value: formation,
                  child: Text(formation.label),
                ),
            ],
            onChanged: (value) {
              if (value != null) _applyDefenseFormation(value);
            },
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() => _defenseFocus = false),
            child: const Text('Trocar para formações de ataque'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<OffenseFormation>(
          key: ValueKey('off-${_offenseFormation.name}'),
          initialValue: _offenseFormation,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Formação do ataque',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: [
            for (final formation in OffenseFormation.values)
              DropdownMenuItem(value: formation, child: Text(formation.label)),
          ],
          onChanged: (value) {
            if (value != null) _applyOffenseFormation(value);
          },
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => setState(() => _defenseFocus = true),
          child: const Text('Trocar para formações de defesa'),
        ),
      ],
    );
  }

  Widget _fieldScaleSlider() {
    final percent = (_options.displayScale * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tamanho do campo  $percent%',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        Slider(
          min: 0.5,
          max: 1,
          divisions: 10,
          value: _options.displayScale.clamp(0.5, 1),
          label: '$percent%',
          onChanged: (value) {
            setState(() => _options = _options.copyWith(displayScale: value));
          },
        ),
      ],
    );
  }

  Widget _inspector() {
    final player = _selectedPlayer;
    if (player == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Selecione um jogador para editar sigla, cor e cobertura.',
          style: TextStyle(color: TaticsColors.mist),
        ),
      );
    }
    return Material(
      color: TaticsColors.panel,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Text(
            player.side == TeamSide.offense ? 'Ataque' : 'Defesa',
            style: const TextStyle(
              color: TaticsColors.gold,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(
            key: ValueKey('label-${player.id}-${player.label}'),
            initialValue: player.label,
            maxLength: 4,
            decoration: const InputDecoration(
              labelText: 'Sigla',
              border: OutlineInputBorder(),
            ),
            onFieldSubmitted: (value) {
              if (value.trim().isNotEmpty) {
                _updateSelected(
                  (p) => p.copyWith(label: value.trim().toUpperCase()),
                );
              }
            },
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: ValueKey('cov-${player.id}-${player.coverage}'),
            initialValue: player.coverage,
            decoration: const InputDecoration(
              labelText: 'Cobertura / papel',
              hintText: 'MAN, HOOK, RUSH...',
              border: OutlineInputBorder(),
            ),
            onFieldSubmitted: (value) {
              _updateSelected(
                (p) => p.copyWith(coverage: value.trim().toUpperCase()),
              );
            },
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Alvo principal'),
            subtitle: const Text('O passe do QB vai para este jogador'),
            value: player.isPrimary,
            onChanged: (value) {
              _commit(
                _draft.copyWith(
                  players: [
                    for (final item in _draft.players)
                      item.copyWith(isPrimary: value && item.id == player.id),
                  ],
                ),
              );
            },
          ),
          TextButton.icon(
            onPressed: () {
              _eraseAt(player.yards);
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Remover jogador'),
          ),
        ],
      ),
    );
  }

  String get _hint {
    return switch (_tool) {
      EditorTool.pan => 'Arraste o campo e use a pinça para zoom.',
      EditorTool.move => 'Arraste jogadores ou zonas. Clique para inspecionar.',
      EditorTool.addOffense =>
        'Escolha a sigla (ou Personalizar) e toque no campo.',
      EditorTool.addDefense =>
        'Escolha a sigla (ou Personalizar) e toque no campo.',
      EditorTool.route =>
        'Arraste a rota a partir do jogador. Ao soltar, confirme no próprio traço.',
      EditorTool.pass => 'Toque na origem e no destino do passe.',
      EditorTool.zone =>
        'Arraste no campo para desenhar uma zona de cobertura.',
      EditorTool.man => 'Toque no defensor e depois no atacante marcado.',
      EditorTool.erase => 'Toque em jogador, rota ou zona para apagar.',
    };
  }
}
