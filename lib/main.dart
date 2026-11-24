import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/account.dart';
import 'data/app_store.dart';
import 'data/firestore_backend.dart';
import 'data/workspaces.dart';
import 'firebase_options.dart';
import 'l10n/strings.dart';
import 'models/enums.dart';
import 'ui/screens/dashboard_screen.dart';
import 'ui/screens/match_history_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/sign_in_screen.dart';
import 'ui/screens/team_screen.dart';
import 'ui/screens/teams_screen.dart';
import 'ui/splash.dart';
import 'ui/store_scope.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _applyOrientationPolicy();
  await precacheSplash();
  runApp(const BootApp());
}

bool? _portraitOnly;

/// Phones are portrait-only; tablets (shortest side 600 dp or more) rotate freely.
/// Re-checked when the window changes, e.g. when a foldable opens.
void _applyOrientationPolicy() {
  final view = WidgetsBinding.instance.platformDispatcher.implicitView;
  if (view == null || view.physicalSize.isEmpty) return;
  final portraitOnly =
      view.physicalSize.shortestSide / view.devicePixelRatio < 600;
  if (portraitOnly == _portraitOnly) return;
  _portraitOnly = portraitOnly;
  SystemChrome.setPreferredOrientations(
    portraitOnly ? const [DeviceOrientation.portraitUp] : const [],
  );
}

/// Shows the animated splash (for at least [_minSplash]) until the user's data
/// has loaded, or the sign-in screen when nobody is signed in.
class BootApp extends StatefulWidget {
  const BootApp({super.key});

  @override
  State<BootApp> createState() => _BootAppState();
}

class _BootAppState extends State<BootApp> with WidgetsBindingObserver {
  static const _minSplash = Duration(milliseconds: 1800);

  AppStore? _store;
  bool _splashDone = false;
  bool _signedOut = false;
  String? _error;

  /// A fresh sign-in screen each time someone signs out.
  Key _signInKey = UniqueKey();

  StreamSubscription<User?>? _authChanges;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    S.lang = deviceLanguage();
    Future<void>.delayed(_minSplash).then((_) {
      if (mounted) setState(() => _splashDone = true);
    });
    _start();
  }

  @override
  void didChangeMetrics() => _applyOrientationPolicy();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authChanges?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    if (!Account.supported) {
      final store = await AppStore.load();
      if (mounted) setState(() => _store = store);
      return;
    }
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await Account.init();
      _authChanges = FirebaseAuth.instance.authStateChanges().listen(_onUser);
    } catch (e, stackTrace) {
      debugPrint('Could not initialize Firebase: $e\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _signedOut = true;
        _error =
            'Could not initialize Firebase. Check the Firebase configuration '
            'and rebuild with --dart-define-from-file=.env.json.\n$e';
      });
    }
  }

  Future<void> _switchWorkspace(
    String? workspaceId, {
    bool movePersonalData = false,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in before switching workspaces.');
    final current = _store;
    if (!await FirestoreBackend.flush()) {
      throw StateError(
        'Wait for your changes to sync before switching workspaces.',
      );
    }
    final next = await AppStore.openCloud(
      user.uid,
      email: user.email,
      workspaceId: workspaceId,
      onWorkspaceAccessRevoked: () => unawaited(_switchWorkspace(null)),
    );
    try {
      if (movePersonalData) {
        if (current == null ||
            current.workspaceId != null ||
            workspaceId == null) {
          throw StateError('Personal data can only be moved into a club.');
        }
        await current.movePersonalDataTo(next);
      }
      await Workspaces(user.uid).setActiveWorkspace(workspaceId);
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) {
        next.close();
        return;
      }
      current?.close();
      setState(() {
        _store = next;
        _signedOut = false;
        _error = null;
      });
    } catch (_) {
      next.close();
      rethrow;
    }
  }

  Future<void> _onUser(User? user) async {
    if (user == null) {
      _store?.close();
      if (mounted) {
        setState(() {
          _store = null;
          _signedOut = true;
          _signInKey = UniqueKey();
        });
      }
      return;
    }
    try {
      unawaited(Account.refreshUser());
      final workspaceId = await Workspaces(user.uid).activeWorkspaceId();
      final store = await AppStore.openCloud(
        user.uid,
        email: user.email,
        workspaceId: workspaceId,
        onWorkspaceAccessRevoked: () => unawaited(_switchWorkspace(null)),
      );
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) {
        store.close();
        return;
      }
      _store?.close();
      setState(() {
        _store = store;
        _signedOut = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('Could not load the account\'s data: $e');
      _error = '${S.loadFailed}\n$e';
      await Account.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        child: !_splashDone || (store == null && !_signedOut)
            ? const SplashView(key: ValueKey('splash'))
            : store != null
            ? VolleyStatsApp(
                key: ObjectKey(store),
                store: store,
                onWorkspaceChanged: _switchWorkspace,
              )
            : _app(
                key: _signInKey,
                home: SignInScreen(error: _error),
              ),
      ),
    );
  }
}

Widget _app({
  Key? key,
  AppThemeKind theme = AppThemeKind.classic,
  required Widget home,
}) => MaterialApp(
  key: key,
  title: S.appTitle,
  theme: buildTheme(theme),
  locale: Locale(S.lang.name),
  supportedLocales: [for (final l in AppLanguage.values) Locale(l.name)],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: home,
);

class VolleyStatsApp extends StatelessWidget {
  const VolleyStatsApp({
    super.key,
    required this.store,
    this.onWorkspaceChanged,
  });

  final AppStore store;
  final WorkspaceChangeHandler? onWorkspaceChanged;

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      store: store,
      onWorkspaceChanged: onWorkspaceChanged,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) =>
            _app(theme: store.theme, home: const RootShell()),
      ),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  static const _pages = [
    DashboardScreen(),
    MatchHistoryScreen(),
    PlayersScreen(),
    TeamsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    // Rebuild the labels when the language changes.
    StoreScope.of(context);
    return Scaffold(
      body: _pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: S.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.history),
            label: S.navMatches,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: S.navPlayers,
          ),
          NavigationDestination(
            icon: const Icon(Icons.groups_outlined),
            selectedIcon: const Icon(Icons.groups),
            label: S.navTeams,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: S.navSettings,
          ),
        ],
      ),
    );
  }
}
