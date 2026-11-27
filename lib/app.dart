import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/theme/app_theme.dart';
import 'data/local/app_store.dart';
import 'features/auth/login_screen.dart';
import 'features/championships/championship_detail_screen.dart';
import 'features/championships/live_game_screen.dart';
import 'features/editor/play_editor_screen.dart';
import 'features/playbooks/playbook_detail_screen.dart';
import 'features/playbooks/playbooks_screen.dart';
import 'features/teams/teams_screen.dart';
import 'features/wrist/wrist_play_screen.dart';

class TaticsApp extends StatefulWidget {
  const TaticsApp({super.key, required this.store});

  final AppStore store;

  @override
  State<TaticsApp> createState() => _TaticsAppState();
}

class _TaticsAppState extends State<TaticsApp> {
  late final GoRouter _router = GoRouter(
    refreshListenable: widget.store,
    initialLocation: '/login',
    redirect: (context, state) {
      final store = widget.store;
      if (!store.ready) return null;
      final loggedIn = store.currentUser != null;
      final authRoute =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      if (!loggedIn && !authRoute) return '/login';
      if (loggedIn && authRoute) return '/teams';
      if (loggedIn && state.matchedLocation == '/playbooks') return '/teams';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(path: '/teams', builder: (context, state) => const TeamsScreen()),
      GoRoute(
        path: '/teams/:teamId',
        builder: (context, state) =>
            PlaybooksScreen(teamId: state.pathParameters['teamId']!),
      ),
      GoRoute(
        path: '/teams/:teamId/championships/:championshipId',
        builder: (context, state) => ChampionshipDetailScreen(
          teamId: state.pathParameters['teamId']!,
          championshipId: state.pathParameters['championshipId']!,
        ),
      ),
      GoRoute(
        path: '/teams/:teamId/championships/:championshipId/games/:gameId',
        builder: (context, state) => LiveGameScreen(
          teamId: state.pathParameters['teamId']!,
          championshipId: state.pathParameters['championshipId']!,
          gameId: state.pathParameters['gameId']!,
        ),
      ),
      GoRoute(
        path: '/playbooks/:playbookId',
        builder: (context, state) => PlaybookDetailScreen(
          playbookId: state.pathParameters['playbookId']!,
        ),
      ),
      GoRoute(
        path: '/playbooks/:playbookId/plays/new',
        builder: (context, state) {
          final playbookId = state.pathParameters['playbookId']!;
          if (_isWrist(playbookId)) {
            return WristPlayScreen(playbookId: playbookId);
          }
          return PlayEditorScreen(
            playbookId: playbookId,
            shotgun: state.uri.queryParameters['shotgun'] == '1',
            blank: state.uri.queryParameters['blank'] == '1',
            defensePlay: state.uri.queryParameters['side'] == 'defense',
          );
        },
      ),
      GoRoute(
        path: '/playbooks/:playbookId/plays/:playId',
        builder: (context, state) {
          final playbookId = state.pathParameters['playbookId']!;
          if (_isWrist(playbookId)) {
            return WristPlayScreen(
              playbookId: playbookId,
              playId: state.pathParameters['playId'],
            );
          }
          return PlayEditorScreen(
            playbookId: playbookId,
            playId: state.pathParameters['playId'],
          );
        },
      ),
    ],
  );

  bool _isWrist(String playbookId) {
    return widget.store.playbookById(playbookId)?.isWrist ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return AppStoreScope(
      store: widget.store,
      child: MaterialApp.router(
        title: 'Primeira Descida',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        routerConfig: _router,
      ),
    );
  }
}
