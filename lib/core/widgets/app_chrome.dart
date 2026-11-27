import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/local/app_store.dart';
import '../theme/app_theme.dart';

class AppChrome extends StatefulWidget {
  const AppChrome({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
    this.leading,
    this.titleWidget,
    this.maxWidth = 1100,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final Widget? leading;
  final Widget? titleWidget;
  final double? maxWidth;

  @override
  State<AppChrome> createState() => _AppChromeState();
}

class _AppChromeState extends State<AppChrome> {
  bool _collapsed = false;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final store = AppStoreScope.of(context);
    final user = store.currentUser;
    final path = GoRouterState.of(context).uri.path;
    final onTeams = path == '/teams' || path.startsWith('/teams/');
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 900;

    final nav = _SideNav(
      collapsed: compact ? false : _collapsed,
      compactDrawer: compact,
      userName: user?.name ?? '',
      userEmail: user?.email ?? '',
      username: user?.username ?? '',
      teamsSelected: onTeams,
      onTeams: () {
        if (compact) Navigator.of(context).maybePop();
        context.go('/teams');
      },
      onLogout: () async {
        if (compact) Navigator.of(context).maybePop();
        await store.logout();
      },
      onToggle: compact
          ? () => _scaffoldKey.currentState?.closeDrawer()
          : () => setState(() => _collapsed = !_collapsed),
    );

    final page = Column(
      children: [
        _PageHeader(
          title: widget.title,
          titleWidget: widget.titleWidget,
          leading: compact
              ? IconButton(
                  tooltip: 'Menu',
                  icon: const Icon(Icons.menu),
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                )
              : null,
          trailingLeading: widget.leading,
          actions: widget.actions,
          compact: compact,
          crumb: _crumbFor(path),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: widget.maxWidth ?? 4000),
              child: widget.child,
            ),
          ),
        ),
      ],
    );

    if (compact) {
      return Scaffold(
        key: _scaffoldKey,
        backgroundColor: TaticsColors.night,
        drawer: Drawer(
          backgroundColor: TaticsColors.night,
          child: SafeArea(child: nav),
        ),
        body: SafeArea(child: page),
      );
    }

    return Scaffold(
      backgroundColor: TaticsColors.night,
      body: SafeArea(
        child: Row(
          children: [
            nav,
            Expanded(child: page),
          ],
        ),
      ),
    );
  }

  String _crumbFor(String path) {
    if (path.contains('/games/')) {
      return 'home › times › campeonatos › jogo ao vivo';
    }
    if (path.contains('/championships/')) {
      return 'home › times › campeonatos';
    }
    if (path.startsWith('/playbooks/')) return 'home › playbooks › jogadas';
    if (path.startsWith('/teams/')) return 'home › times › playbooks';
    if (path == '/teams') return 'home › times';
    return 'home';
  }
}

class _SideNav extends StatelessWidget {
  const _SideNav({
    required this.collapsed,
    required this.compactDrawer,
    required this.userName,
    required this.userEmail,
    required this.username,
    required this.teamsSelected,
    required this.onTeams,
    required this.onLogout,
    required this.onToggle,
  });

  final bool collapsed;
  final bool compactDrawer;
  final String userName;
  final String userEmail;
  final String username;
  final bool teamsSelected;
  final VoidCallback onTeams;
  final Future<void> Function() onLogout;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final showLabels = compactDrawer || !collapsed;
    final width = compactDrawer ? null : (collapsed ? 88.0 : 236.0);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      width: width,
      color: TaticsColors.night,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BrandChip(collapsed: !showLabels, onTap: onToggle),
            const Spacer(),
            DecoratedBox(
              decoration: BoxDecoration(
                color: TaticsColors.panel,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: TaticsColors.line),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                child: Column(
                  children: [
                    _NavButton(
                      icon: Icons.home_outlined,
                      label: 'Times',
                      selected: teamsSelected,
                      collapsed: !showLabels,
                      onTap: onTeams,
                    ),
                    _NavButton(
                      icon: Icons.logout,
                      label: 'Sair',
                      selected: false,
                      collapsed: !showLabels,
                      onTap: onLogout,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            DecoratedBox(
              decoration: BoxDecoration(
                color: TaticsColors.panel,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: TaticsColors.line),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  showLabels ? 12 : 8,
                  12,
                  showLabels ? 12 : 8,
                  12,
                ),
                child: showLabels
                    ? Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: TaticsColors.gold,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              userName.isEmpty
                                  ? '?'
                                  : userName.trim()[0].toUpperCase(),
                              style: const TextStyle(
                                color: Color(0xFF09090B),
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  userName.isEmpty ? 'Conta' : userName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  username.isNotEmpty
                                      ? '@$username'
                                      : userEmail,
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
                        ],
                      )
                    : Center(
                        child: Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: TaticsColors.gold,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            userName.isEmpty
                                ? '?'
                                : userName.trim()[0].toUpperCase(),
                            style: const TextStyle(
                              color: Color(0xFF09090B),
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandChip extends StatelessWidget {
  const _BrandChip({required this.collapsed, required this.onTap});

  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TaticsColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TaticsColors.line),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(collapsed ? 8 : 10, 8, 4, 8),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/logo.png',
                width: 28,
                height: 28,
                fit: BoxFit.cover,
              ),
            ),
            if (!collapsed) ...[
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Primeira Descida',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
            ] else
              const Spacer(),
            IconButton(
              tooltip: collapsed ? 'Expandir menu' : 'Recolher menu',
              onPressed: onTap,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              icon: Icon(
                collapsed ? Icons.chevron_right : Icons.chevron_left,
                size: 20,
                color: TaticsColors.mist,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? TaticsColors.cream : TaticsColors.mist;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Material(
        color: selected ? TaticsColors.panelLift : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Tooltip(
            message: collapsed ? label : '',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                mainAxisAlignment: collapsed
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  Icon(icon, color: color, size: 20),
                  if (!collapsed) ...[
                    const SizedBox(width: 10),
                    Text(
                      label,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.title,
    required this.actions,
    required this.compact,
    required this.crumb,
    this.leading,
    this.trailingLeading,
    this.titleWidget,
  });

  final String title;
  final List<Widget> actions;
  final bool compact;
  final String crumb;
  final Widget? leading;
  final Widget? trailingLeading;
  final Widget? titleWidget;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 520;
    return Container(
      constraints: BoxConstraints(minHeight: compact ? 52 : 72),
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 20, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!compact)
            Padding(
              padding: const EdgeInsets.only(bottom: 6, left: 4),
              child: Text(
                crumb,
                style: const TextStyle(
                  color: TaticsColors.mist,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          Row(
            children: [
              ?leading,
              ?trailingLeading,
              Expanded(
                child:
                    titleWidget ??
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: narrow ? 18 : (compact ? 22 : 28),
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
              ),
              if (actions.isNotEmpty)
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: actions,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
