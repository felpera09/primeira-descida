import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_chrome.dart';
import '../../data/local/app_store.dart';
import '../../data/models/formations.dart';
import '../../data/models/play.dart';

class WristPlayScreen extends StatefulWidget {
  const WristPlayScreen({super.key, required this.playbookId, this.playId});

  final String playbookId;
  final String? playId;

  @override
  State<WristPlayScreen> createState() => _WristPlayScreenState();
}

class _WristPlayScreenState extends State<WristPlayScreen> {
  final _name = TextEditingController();
  final _routes = <String, TextEditingController>{};
  OffenseFormation _formation = OffenseFormation.spread;
  bool _ready = false;
  bool _readOnly = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    final store = AppStoreScope.of(context);
    final book = store.playbookById(widget.playbookId);
    _readOnly = book == null || !store.canEditTeamContent(book.teamId);
    final existing = widget.playId == null
        ? null
        : store.playById(widget.playId!);
    _name.text = existing?.name ?? '';
    _formation = OffenseFormation.byLabel(existing?.formation ?? '');
    _bindRoutes(
      _routesFromScript(existing?.script ?? ''),
      disposePrevious: false,
    );
    _ready = true;
    if (_readOnly && widget.playId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.go('/playbooks/${widget.playbookId}');
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    for (final controller in _routes.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _bindRoutes(Map<String, String> kept, {bool disposePrevious = true}) {
    final previous = Map<String, TextEditingController>.from(_routes);
    _routes
      ..clear()
      ..addEntries([
        for (final label in _formation.positions)
          MapEntry(label, TextEditingController(text: kept[label] ?? '')),
      ]);
    if (!disposePrevious) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final controller in previous.values) {
        controller.dispose();
      }
    });
  }

  Map<String, String> _currentRoutes() {
    return {
      for (final entry in _routes.entries) entry.key: entry.value.text.trim(),
    };
  }

  void _selectFormation(OffenseFormation formation) {
    if (formation == _formation) return;
    final kept = _currentRoutes();
    setState(() {
      _formation = formation;
      _bindRoutes(kept);
    });
  }

  Future<void> _save() async {
    if (_readOnly) return;
    final store = AppStoreScope.of(context);
    final book = store.playbookById(widget.playbookId);
    if (book == null) return;
    final existing = widget.playId == null
        ? null
        : store.playById(widget.playId!);
    final play = (existing ?? Play.blank(playbookId: book.id)).copyWith(
      name: _name.text.trim().isEmpty ? 'Nova jogada' : _name.text.trim(),
      formation: _formation.label,
      script: _scriptFromRoutes(_formation, _currentRoutes()),
    );
    await store.savePlay(play);
    if (mounted) context.go('/playbooks/${book.id}');
  }

  @override
  Widget build(BuildContext context) {
    final book = AppStoreScope.of(context).playbookById(widget.playbookId);
    return AppChrome(
      title: book?.name ?? 'Wrist coach',
      maxWidth: null,
      leading: IconButton(
        tooltip: 'Voltar',
        icon: const Icon(Icons.arrow_back),
        onPressed: () =>
            context.go(book == null ? '/teams' : '/teams/${book.teamId}'),
      ),
      actions: [
        if (!_readOnly)
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('Salvar'),
          ),
      ],
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              Text(
                _readOnly ? 'Visualizar cartão' : 'Cartão de rotas',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                _readOnly
                    ? 'Modo visualização. Jogadores não alteram o cartão.'
                    : 'As posições já vêm da formação. Escreva só o nome de cada rota.',
                style: const TextStyle(color: TaticsColors.mist, height: 1.4),
              ),
              const SizedBox(height: 16),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x66000000),
                      blurRadius: 28,
                      offset: Offset(0, 16),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _name,
                        readOnly: _readOnly,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                        decoration: _lightField('Nome da jogada'),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          for (final formation in OffenseFormation.values)
                            ChoiceChip(
                              label: Text(formation.label),
                              selected: formation == _formation,
                              onSelected: _readOnly
                                  ? null
                                  : (_) => _selectFormation(formation),
                              selectedColor: const Color(0xFF16324F),
                              labelStyle: TextStyle(
                                color: formation == _formation
                                    ? Colors.white
                                    : const Color(0xFF334155),
                                fontWeight: FontWeight.w700,
                              ),
                              backgroundColor: const Color(0xFFF1F5F9),
                              side: BorderSide(
                                color: formation == _formation
                                    ? const Color(0xFF16324F)
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      for (final label in _formation.positions) ...[
                        _RouteRow(
                          label: label,
                          controller: _routes[label]!,
                          readOnly: _readOnly,
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _lightField(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF94A3B8),
        fontWeight: FontWeight.w600,
      ),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF16324F), width: 1.6),
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({
    required this.label,
    required this.controller,
    this.readOnly = false,
  });

  final String label;
  final TextEditingController controller;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final color = OffenseFormation.colorFor(label);
    final ink = label == 'QB' ? const Color(0xFF1A1408) : Colors.white;
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: ink,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            readOnly: readOnly,
            style: const TextStyle(
              color: Color(0xFF0F172A),
              fontWeight: FontWeight.w600,
            ),
            decoration: const InputDecoration(
              hintText: 'Nome da rota',
              hintStyle: TextStyle(color: Color(0xFF94A3B8)),
              filled: true,
              fillColor: Color(0xFFF8FAFC),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
                borderSide: BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
                borderSide: BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
                borderSide: BorderSide(color: Color(0xFF16324F), width: 1.6),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Map<String, String> _routesFromScript(String script) {
  final routes = <String, String>{};
  for (final raw in script.split('\n')) {
    final match = RegExp(
      r'^([A-Za-z0-9]{1,4})\s*[—\-:]\s*(.*)$',
    ).firstMatch(raw.trim());
    if (match == null) continue;
    routes[match.group(1)!.toUpperCase()] = match.group(2)!.trim();
  }
  return routes;
}

String _scriptFromRoutes(
  OffenseFormation formation,
  Map<String, String> routes,
) {
  return [
    for (final label in formation.positions)
      if ((routes[label] ?? '').trim().isNotEmpty)
        '$label — ${routes[label]!.trim()}',
  ].join('\n');
}
