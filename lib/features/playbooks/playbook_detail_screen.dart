import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_chrome.dart';
import '../../data/local/app_store.dart';
import '../../data/models/field_spec.dart';
import '../../data/models/formations.dart';
import '../../data/models/play.dart';
import '../../data/models/playbook.dart';
import '../../data/models/team.dart';
import '../export/wrist_coach_pdf.dart';
import '../field/flag_football_field.dart';

class PlaybookDetailScreen extends StatefulWidget {
  const PlaybookDetailScreen({super.key, required this.playbookId});

  final String playbookId;

  @override
  State<PlaybookDetailScreen> createState() => _PlaybookDetailScreenState();
}

class _PlaybookDetailScreenState extends State<PlaybookDetailScreen> {
  final Set<String> _selected = {};
  bool _ordering = false;

  @override
  Widget build(BuildContext context) {
    final store = AppStoreScope.of(context);
    final book = store.playbookById(widget.playbookId);
    if (book == null) {
      return AppChrome(
        title: 'Playbook',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/teams'),
        ),
        child: const Center(child: Text('Playbook não encontrado.')),
      );
    }
    if (!store.canUseTeam(book.teamId)) {
      return AppChrome(
        title: book.name,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/teams'),
        ),
        child: const Center(child: Text('Você não tem acesso a este time.')),
      );
    }
    final plays = store.playsOf(book.id);
    final wrist = book.isWrist;
    final canEdit = store.canEditTeamContent(book.teamId);
    const maxSelect = 48;
    final hasSelection = canEdit && _selected.isNotEmpty;
    final targets = store
        .playbooksOfTeam(book.teamId)
        .where((item) => item.id != book.id && item.kind == book.kind)
        .toList();

    final compact = MediaQuery.sizeOf(context).width < 700;
    return AppChrome(
      title: book.name,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => context.go(
          book.teamId.isEmpty ? '/teams' : '/teams/${book.teamId}',
        ),
      ),
      actions: [
        if (compact) ...[
          if (canEdit && hasSelection)
            IconButton(
              tooltip: 'Copiar para outro playbook',
              onPressed: targets.isEmpty
                  ? null
                  : () => _copySelected(context, book, plays, targets),
              icon: const Icon(Icons.copy_all_outlined),
            ),
          if (canEdit)
            IconButton(
              tooltip: _ordering ? 'Concluir ordem' : 'Ordenar jogadas',
              onPressed: plays.length < 2
                  ? null
                  : () => setState(() => _ordering = !_ordering),
              icon: Icon(_ordering ? Icons.check : Icons.swap_vert),
            ),
          IconButton(
            tooltip: 'Exportar',
            onPressed: plays.isEmpty
                ? null
                : () => _export(context, book.name, plays, routeCards: wrist),
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
          if (canEdit)
            IconButton.filled(
              tooltip: 'Nova jogada',
              onPressed: () => _newPlay(context, book),
              icon: const Icon(Icons.add),
            ),
        ] else ...[
          if (canEdit && hasSelection) ...[
            OutlinedButton.icon(
              onPressed: targets.isEmpty
                  ? null
                  : () => _copySelected(context, book, plays, targets),
              icon: const Icon(Icons.copy_all_outlined, size: 18),
              label: Text('Copiar (${_selected.length})'),
            ),
            const SizedBox(width: 8),
          ],
          if (canEdit) ...[
            OutlinedButton.icon(
              onPressed: plays.length < 2
                  ? null
                  : () => setState(() => _ordering = !_ordering),
              icon: Icon(_ordering ? Icons.check : Icons.swap_vert, size: 18),
              label: Text(_ordering ? 'Concluir ordem' : 'Ordenar jogadas'),
            ),
            const SizedBox(width: 8),
          ],
          OutlinedButton.icon(
            onPressed: plays.isEmpty
                ? null
                : () => _export(context, book.name, plays, routeCards: wrist),
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: Text(
              _selected.isEmpty ? 'Exportar' : 'Exportar (${_selected.length})',
            ),
          ),
          if (canEdit) ...[
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => _newPlay(context, book),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Nova jogada'),
            ),
          ],
        ],
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: Text(
              !canEdit
                  ? '${plays.length} jogada(s). Abra para visualizar e dar play.'
                  : _ordering
                  ? 'Arraste as jogadas para mudar a ordem do playbook.'
                  : hasSelection
                  ? '${_selected.length} selecionada(s). Copie para outro playbook ou exporte.'
                  : wrist
                  ? '${plays.length == 1 ? '1 cartão' : '${plays.length} cartões'}. Selecione para copiar ou exportar.'
                  : book.description.isEmpty
                  ? '${plays.length} jogada(s). Selecione para copiar ou exportar.'
                  : '${book.description}  ·  ${plays.length} jogada(s)',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: TaticsColors.mist),
            ),
          ),
          Expanded(
            child: plays.isEmpty
                ? _EmptyPlays(
                    wrist: wrist,
                    canEdit: canEdit,
                    onCreate: () => _newPlay(context, book),
                    onOffense: () => context.go(
                      '/playbooks/${book.id}/plays/new?side=offense',
                    ),
                    onDefense: () => context.go(
                      '/playbooks/${book.id}/plays/new?side=defense',
                    ),
                    onBlank: () =>
                        context.go('/playbooks/${book.id}/plays/new?blank=1'),
                  )
                : canEdit && _ordering
                ? ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                    itemCount: plays.length,
                    onReorder: (oldIndex, newIndex) {
                      if (newIndex > oldIndex) newIndex -= 1;
                      final ids = plays.map((play) => play.id).toList();
                      final moved = ids.removeAt(oldIndex);
                      ids.insert(newIndex, moved);
                      store.reorderPlays(book.id, ids);
                    },
                    itemBuilder: (context, index) {
                      final play = plays[index];
                      return Card(
                        key: ValueKey(play.id),
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: ReorderableDragStartListener(
                            index: index,
                            child: const Icon(Icons.drag_handle),
                          ),
                          title: Text(
                            play.name,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          trailing: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: TaticsColors.gold,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      );
                    },
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 320,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.78,
                        ),
                    itemCount: plays.length,
                    itemBuilder: (context, index) {
                      final play = plays[index];
                      return _PlayCard(
                        play: play,
                        wrist: wrist,
                        number: index + 1,
                        canEdit: canEdit,
                        selected: _selected.contains(play.id),
                        onToggle: canEdit
                            ? () {
                                setState(() {
                                  if (_selected.contains(play.id)) {
                                    _selected.remove(play.id);
                                  } else if (_selected.length < maxSelect) {
                                    _selected.add(play.id);
                                  }
                                });
                              }
                            : null,
                        onOpen: () => context.go(
                          '/playbooks/${book.id}/plays/${play.id}',
                        ),
                        onCopy: () => store.duplicatePlay(play),
                        onDelete: () => store.deletePlay(play.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _newPlay(BuildContext context, PlaybookRecord book) async {
    final store = AppStoreScope.of(context);
    if (!store.canEditTeamContent(book.teamId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Só técnico ou gerente podem criar jogadas.'),
        ),
      );
      return;
    }
    if (book.isWrist) {
      context.go('/playbooks/${book.id}/plays/new');
      return;
    }
    final choice = await showDialog<_NewPlayChoice>(
      context: context,
      builder: (context) => const _NewPlayDialog(),
    );
    if (choice == null || !context.mounted) return;
    final query = switch (choice) {
      _NewPlayChoice.offense => 'side=offense',
      _NewPlayChoice.defense => 'side=defense',
      _NewPlayChoice.blank => 'blank=1',
    };
    context.go('/playbooks/${book.id}/plays/new?$query');
  }

  Future<void> _export(
    BuildContext context,
    String playbookName,
    List<Play> all, {
    required bool routeCards,
  }) async {
    final selected = all.where((play) => _selected.contains(play.id)).toList();
    final plays = selected.isEmpty ? [...all] : selected;
    final request = await showDialog<_ExportRequest>(
      context: context,
      builder: (context) => _ExportDialog(plays: plays),
    );
    if (request == null) return;
    await WristCoachPdf.export(
      playbookName: playbookName,
      plays: request.plays,
      layout: request.layout,
      routeCards: routeCards,
      wristbandSize: request.wristbandSize,
      playsPerPage: request.playsPerPage,
    );
  }

  Future<void> _copySelected(
    BuildContext context,
    PlaybookRecord book,
    List<Play> all,
    List<PlaybookRecord> targets,
  ) async {
    final selected = all.where((play) => _selected.contains(play.id)).toList();
    if (selected.isEmpty) return;
    if (targets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            book.isWrist
                ? 'Crie outro playbook Wrist coach neste time para copiar.'
                : 'Crie outro playbook de Campo neste time para copiar.',
          ),
        ),
      );
      return;
    }
    final targetId = await showDialog<String>(
      context: context,
      builder: (context) =>
          _CopyPlaysDialog(count: selected.length, targets: targets),
    );
    if (targetId == null || !context.mounted) return;
    final store = AppStoreScope.of(context);
    try {
      final copied = await store.copyPlaysToPlaybook(
        playIds: selected.map((play) => play.id).toList(),
        targetPlaybookId: targetId,
      );
      if (!context.mounted) return;
      setState(() => _selected.clear());
      final target = store.playbookById(targetId);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            copied == 1
                ? '1 jogada copiada para ${target?.name ?? 'o playbook'}.'
                : '$copied jogadas copiadas para ${target?.name ?? 'o playbook'}.',
          ),
          action: SnackBarAction(
            label: 'Abrir',
            onPressed: () => context.go('/playbooks/$targetId'),
          ),
        ),
      );
    } on TeamException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

enum _NewPlayChoice { offense, defense, blank }

class _NewPlayDialog extends StatelessWidget {
  const _NewPlayDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Nova jogada',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Escolha se a jogada começa pelo ataque ou pela defesa.',
                style: TextStyle(color: TaticsColors.mist),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, _NewPlayChoice.offense),
                icon: const Icon(Icons.groups_2_outlined),
                label: const Text('Ataque'),
              ),
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: () => Navigator.pop(context, _NewPlayChoice.defense),
                icon: const Icon(Icons.shield_outlined),
                label: const Text('Defesa'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.pop(context, _NewPlayChoice.blank),
                child: const Text('Campo em branco'),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CopyPlaysDialog extends StatelessWidget {
  const _CopyPlaysDialog({required this.count, required this.targets});

  final int count;
  final List<PlaybookRecord> targets;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Copiar para playbook',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                count == 1
                    ? 'Escolha o playbook que vai receber 1 jogada.'
                    : 'Escolha o playbook que vai receber $count jogadas.',
                style: const TextStyle(color: TaticsColors.mist),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: targets.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final target = targets[index];
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: TaticsColors.line),
                      ),
                      title: Text(
                        target.name,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(target.kind.label),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pop(context, target.id),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExportRequest {
  const _ExportRequest({
    required this.plays,
    required this.layout,
    this.wristbandSize = WristbandSize.adulto,
    this.playsPerPage = 6,
  });

  final List<Play> plays;
  final ExportLayout layout;
  final WristbandSize wristbandSize;
  final int playsPerPage;
}

class _ExportDialog extends StatefulWidget {
  const _ExportDialog({required this.plays});

  final List<Play> plays;

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  late final List<Play> _plays = [...widget.plays];
  ExportLayout _layout = ExportLayout.wristband;
  WristbandSize _wristSize = WristbandSize.adulto;
  int _playsPerPage = 6;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 640, maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Exportar jogadas',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Arraste para mudar a ordem só desta exportação.',
                style: TextStyle(color: TaticsColors.mist),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final narrow = constraints.maxWidth < 420;
                          Widget card({
                            required String label,
                            required ExportLayout layout,
                          }) {
                            return _LayoutCard(
                              label: label,
                              selected: _layout == layout,
                              onTap: () => setState(() => _layout = layout),
                            );
                          }

                          if (narrow) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                card(
                                  label: '1 por página',
                                  layout: ExportLayout.onePerPage,
                                ),
                                const SizedBox(height: 8),
                                card(
                                  label: '4 por página',
                                  layout: ExportLayout.fourPerPage,
                                ),
                                const SizedBox(height: 8),
                                card(
                                  label: 'Wristband template',
                                  layout: ExportLayout.wristband,
                                ),
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(
                                child: card(
                                  label: '1 por página',
                                  layout: ExportLayout.onePerPage,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: card(
                                  label: '4 por página',
                                  layout: ExportLayout.fourPerPage,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: card(
                                  label: 'Wristband\ntemplate',
                                  layout: ExportLayout.wristband,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      if (_layout == ExportLayout.wristband) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Tamanho da wristband',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final size in WristbandSize.values)
                              ChoiceChip(
                                showCheckmark: false,
                                label: Text(size.label),
                                selected: _wristSize == size,
                                onSelected: (_) =>
                                    setState(() => _wristSize = size),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _wristSize.hint,
                          style: const TextStyle(
                            color: TaticsColors.mist,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<int>(
                          initialValue: _playsPerPage,
                          decoration: const InputDecoration(
                            labelText: 'Jogadas por cartão',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: [
                            for (final count in WristCoachPdf.wristPlayCounts)
                              DropdownMenuItem(
                                value: count,
                                child: Text('$count jogadas'),
                              ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _playsPerPage = value);
                            }
                          },
                        ),
                      ],
                      const SizedBox(height: 14),
                      SizedBox(
                        height: (_plays.length * 52.0)
                            .clamp(64, 220)
                            .toDouble(),
                        child: ReorderableListView.builder(
                          itemCount: _plays.length,
                          onReorder: (oldIndex, newIndex) {
                            setState(() {
                              if (newIndex > oldIndex) newIndex -= 1;
                              final play = _plays.removeAt(oldIndex);
                              _plays.insert(newIndex, play);
                            });
                          },
                          itemBuilder: (context, index) {
                            final play = _plays[index];
                            return ListTile(
                              key: ValueKey(play.id),
                              contentPadding: EdgeInsets.zero,
                              leading: ReorderableDragStartListener(
                                index: index,
                                child: const Icon(Icons.drag_handle),
                              ),
                              title: Text(play.name),
                              trailing: Text('${index + 1}'),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(
                      context,
                      _ExportRequest(
                        plays: _plays,
                        layout: _layout,
                        wristbandSize: _wristSize,
                        playsPerPage: _playsPerPage,
                      ),
                    ),
                    child: const Text('Exportar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LayoutCard extends StatelessWidget {
  const _LayoutCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? const Color(0xFF2563EB) : const Color(0xFFE5E7EB),
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF2563EB),
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyPlays extends StatelessWidget {
  const _EmptyPlays({
    required this.onCreate,
    required this.onBlank,
    required this.wrist,
    this.canEdit = true,
    this.onOffense,
    this.onDefense,
  });

  final VoidCallback onCreate;
  final VoidCallback onBlank;
  final VoidCallback? onOffense;
  final VoidCallback? onDefense;
  final bool wrist;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.sports_football_outlined,
                size: 52,
                color: TaticsColors.gold,
              ),
              const SizedBox(height: 16),
              Text(
                'Nenhuma jogada neste playbook',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              if (!canEdit)
                const Text(
                  'Aguarde o técnico ou o gerente criar as jogadas.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: TaticsColors.mist),
                )
              else if (wrist)
                FilledButton.icon(
                  onPressed: onCreate,
                  icon: const Icon(Icons.edit_note_outlined),
                  label: const Text('Novo cartão'),
                )
              else ...[
                FilledButton.icon(
                  onPressed: onOffense ?? onCreate,
                  icon: const Icon(Icons.groups_2_outlined),
                  label: const Text('Jogada de ataque'),
                ),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  onPressed: onDefense,
                  icon: const Icon(Icons.shield_outlined),
                  label: const Text('Jogada de defesa'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: onBlank,
                  child: const Text('Campo em branco'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteScriptPreview extends StatelessWidget {
  const _RouteScriptPreview({required this.formation, required this.script});

  final String formation;
  final String script;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (formation.trim().isNotEmpty)
              Text(
                formation.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF1E3A5F),
                  fontWeight: FontWeight.w800,
                ),
              ),
            if (script.trim().isEmpty)
              const Text(
                'Sem rotas ainda',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w700,
                ),
              )
            else
              for (final line in script.split('\n'))
                if (line.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: _RouteLine(line: line.trim()),
                  ),
          ],
        ),
      ),
    );
  }
}

class _RouteLine extends StatelessWidget {
  const _RouteLine({required this.line});

  final String line;

  @override
  Widget build(BuildContext context) {
    final match = RegExp(
      r'^([A-Za-z0-9]{1,4})\s*[—\-:]\s*(.*)$',
    ).firstMatch(line);
    if (match == null) {
      return Text(
        line,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Color(0xFF111827),
          fontWeight: FontWeight.w700,
        ),
      );
    }
    final label = match.group(1)!.toUpperCase();
    final route = match.group(2)!.trim();
    final color = OffenseFormation.colorFor(label);
    return Row(
      children: [
        Container(
          width: 28,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: label == 'QB' ? const Color(0xFF1A1408) : Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            route.isEmpty ? '—' : route,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _PlayCard extends StatelessWidget {
  const _PlayCard({
    required this.play,
    required this.wrist,
    required this.number,
    required this.canEdit,
    required this.selected,
    required this.onToggle,
    required this.onOpen,
    required this.onCopy,
    required this.onDelete,
  });

  final Play play;
  final bool wrist;
  final int number;
  final bool canEdit;
  final bool selected;
  final VoidCallback? onToggle;
  final VoidCallback onOpen;
  final VoidCallback onCopy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TaticsColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? TaticsColors.gold : TaticsColors.line,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: Color(0xFF0F1A14)),
                ),
                Positioned.fill(
                  child: wrist
                      ? _RouteScriptPreview(
                          formation: play.formation,
                          script: play.script,
                        )
                      : FlagFootballField(
                          options: const FieldViewOptions.playFocus(
                            showNoRunZones: false,
                            showYardNumbers: false,
                            showYardTicks: false,
                          ),
                          play: play,
                          interactive: false,
                          padding: const EdgeInsets.all(10),
                        ),
                ),
                if (canEdit && onToggle != null)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton.filledTonal(
                      tooltip: 'Incluir no PDF',
                      onPressed: onToggle,
                      icon: Icon(
                        selected
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Text(
              play.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: onOpen,
                    child: Text(canEdit ? 'Editar' : 'Abrir'),
                  ),
                ),
                if (canEdit) ...[
                  Expanded(
                    child: TextButton(
                      onPressed: onCopy,
                      child: const Text('Copiar'),
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: onDelete,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFE07070),
                      ),
                      child: const Text('Apagar'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          ColoredBox(
            color: const Color(0xFF0B3A66),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                '$number',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
