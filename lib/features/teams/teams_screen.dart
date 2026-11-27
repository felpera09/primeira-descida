import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_chrome.dart';
import '../../data/local/app_store.dart';
import '../../data/models/team.dart';

class TeamsScreen extends StatelessWidget {
  const TeamsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppStoreScope.of(context);
    final entries = store.myAccesses;

    final compact = MediaQuery.sizeOf(context).width < 700;
    return AppChrome(
      title: 'Times',
      actions: [
        if (compact) ...[
          IconButton(
            tooltip: 'Entrar com código',
            onPressed: () => _join(context),
            icon: const Icon(Icons.vpn_key_outlined),
          ),
          IconButton.filled(
            tooltip: 'Criar time',
            onPressed: () => _create(context),
            icon: const Icon(Icons.add),
          ),
        ] else ...[
          OutlinedButton.icon(
            onPressed: () => _join(context),
            icon: const Icon(Icons.vpn_key_outlined, size: 18),
            label: const Text('Entrar com código'),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: () => _create(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Criar time'),
          ),
        ],
      ],
      child: entries.isEmpty
          ? const _Empty()
          : ListView.separated(
              padding: EdgeInsets.fromLTRB(
                compact ? 12 : 24,
                8,
                compact ? 12 : 24,
                32,
              ),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final access = entries[index];
                final team = store.teamById(access.teamId);
                if (team == null) return const SizedBox.shrink();
                final count = store.playbooksOfTeam(team.id).length;
                return _TeamTile(
                  team: team,
                  access: access,
                  playbookCount: count,
                  onOpen: access.isActive
                      ? () => context.go('/teams/${team.id}')
                      : null,
                );
              },
            ),
    );
  }

  Future<void> _create(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _CreateTeamDialog(),
    );
    if (name == null || !context.mounted) return;
    final team = await AppStoreScope.of(context).createTeam(name: name);
    if (context.mounted) context.go('/teams/${team.id}');
  }

  Future<void> _join(BuildContext context) async {
    final code = await showDialog<String>(
      context: context,
      builder: (context) => const _JoinTeamDialog(),
    );
    if (code == null || !context.mounted) return;
    final store = AppStoreScope.of(context);
    try {
      final result = await store.requestAccess(code);
      if (!context.mounted) return;
      if (result.outcome == AccessRequestOutcome.opened) {
        context.go('/teams/${result.team.id}');
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pedido enviado para ${result.team.name}. O gerente precisa aceitar.',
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

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: const Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.groups_outlined, size: 42, color: TaticsColors.gold),
              SizedBox(height: 12),
              Text(
                'Crie um time para cadastrar os playbooks.',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 8),
              Text(
                'Quem cria o time vira gerente e recebe um código. Outra pessoa entra com esse código e aguarda a aprovação.',
                textAlign: TextAlign.center,
                style: TextStyle(color: TaticsColors.mist, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamTile extends StatelessWidget {
  const _TeamTile({
    required this.team,
    required this.access,
    required this.playbookCount,
    required this.onOpen,
  });

  final TeamRecord team;
  final TeamAccess access;
  final int playbookCount;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final waiting = !access.isActive;
    return Material(
      color: TaticsColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: TaticsColors.line),
      ),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              const Icon(Icons.groups_outlined, color: TaticsColors.gold),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      team.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      waiting
                          ? 'Aguardando o gerente'
                          : '${access.role.label}  ·  $playbookCount playbook(s)',
                      style: const TextStyle(color: TaticsColors.mist),
                    ),
                  ],
                ),
              ),
              if (access.isGerente)
                const Text(
                  'Gerente',
                  style: TextStyle(
                    color: TaticsColors.gold,
                    fontWeight: FontWeight.w800,
                  ),
                )
              else if (waiting)
                const Text(
                  'Pendente',
                  style: TextStyle(color: TaticsColors.mist),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateTeamDialog extends StatefulWidget {
  const _CreateTeamDialog();

  @override
  State<_CreateTeamDialog> createState() => _CreateTeamDialogState();
}

class _CreateTeamDialogState extends State<_CreateTeamDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Criar time'),
      content: TextField(
        controller: _name,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Nome do time',
          border: OutlineInputBorder(),
        ),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _save, child: const Text('Criar')),
      ],
    );
  }

  void _save() {
    final name = _name.text.trim();
    Navigator.pop(context, name.isEmpty ? 'Novo time' : name);
  }
}

class _JoinTeamDialog extends StatefulWidget {
  const _JoinTeamDialog();

  @override
  State<_JoinTeamDialog> createState() => _JoinTeamDialogState();
}

class _JoinTeamDialogState extends State<_JoinTeamDialog> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Entrar com código'),
      content: TextField(
        controller: _code,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(
          labelText: 'Código do time',
          border: OutlineInputBorder(),
        ),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _save, child: const Text('Solicitar acesso')),
      ],
    );
  }

  void _save() {
    final code = _code.text.trim();
    if (code.isEmpty) return;
    Navigator.pop(context, code);
  }
}
