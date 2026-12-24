import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/services/auth_service.dart';
import 'core/services/navigation_service.dart';
import 'core/services/profile_service.dart';
import 'core/services/role_service.dart';
import 'core/supabase_config.dart';
import 'features/auth/pages/login_page.dart';
import 'features/auth/pages/reset_password_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.supabaseUrl,
    publishableKey: SupabaseConfig.supabasePublishableKey,
  );

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.authStateStream,
    this.home,
  });

  /// Flux d'authentification injectable pour les tests automatisés.
  final Stream<AuthState>? authStateStream;

  /// Page d'accueil injectable pour les tests automatisés.
  final Widget? home;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  final _RouteTracker _routeTracker = _RouteTracker();

  StreamSubscription<AuthState>? _authSubscription;
  bool _navigationEnCours = false;
  bool _navigationDeconnexionEnCours = false;

  @override
  void initState() {
    super.initState();
    _ecouterAuthentification();
  }

  void _ecouterAuthentification() {
    final stream =
        widget.authStateStream ?? Supabase.instance.client.auth.onAuthStateChange;

    _authSubscription = stream.listen(
      (AuthState data) {
        if (data.event == AuthChangeEvent.passwordRecovery &&
            data.session != null) {
          _ouvrirResetPassword();
        } else if (data.event == AuthChangeEvent.signedOut) {
          if (AuthService.ignorerProchainSignedOut) {
            AuthService.ignorerProchainSignedOut = false;
            return;
          }
          _ouvrirLoginApresDeconnexion();
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        _afficherErreurLien(error);
      },
    );
  }

  void _ouvrirResetPassword() {
    if (_navigationEnCours) return;
    _navigationEnCours = true;

    void naviguer() {
      final navigator = _navigatorKey.currentState;
      if (navigator == null) {
        _navigationEnCours = false;
        return;
      }
      navigator
          .push(
            MaterialPageRoute<void>(
              builder: (_) => const ResetPasswordPage(isRecoveryFlow: true),
            ),
          )
          .whenComplete(() {
            _navigationEnCours = false;
          });
    }

    if (_navigatorKey.currentState != null) {
      naviguer();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => naviguer());
    }
  }

  void _ouvrirLoginApresDeconnexion() {
    if (_navigationDeconnexionEnCours ||
        _routeTracker.currentRouteName == '/login') {
      return;
    }
    _navigationDeconnexionEnCours = true;

    void naviguer() {
      final navigator = _navigatorKey.currentState;
      if (navigator == null || _routeTracker.currentRouteName == '/login') {
        _navigationDeconnexionEnCours = false;
        return;
      }
      navigator
          .pushAndRemoveUntil(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: '/login'),
              builder: (_) => const LoginPage(),
            ),
            (route) => false,
          )
          .whenComplete(() {
            _navigationDeconnexionEnCours = false;
          });
    }

    if (_navigatorKey.currentState != null) {
      naviguer();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => naviguer());
    }
  }

  void _afficherErreurLien(Object error) {
    String message =
        'Le lien de réinitialisation est invalide ou a expiré. '
        'Veuillez en demander un nouveau.';

    if (error is AuthException) {
      final lower = error.message.toLowerCase();
      if (!lower.contains('expired') && !lower.contains('invalid')) {
        message = error.message;
      }
    }

    void afficher() {
      _scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    }

    if (_scaffoldMessengerKey.currentState != null) {
      afficher();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => afficher());
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      navigatorObservers: [_routeTracker],
      debugShowCheckedModeBanner: false,
      title: 'Gestion des ventes',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF287C83),
        ),
      ),
      home: widget.home ?? const _AuthStartupGate(),
    );
  }
}

class _AuthStartupGate extends StatefulWidget {
  const _AuthStartupGate();

  @override
  State<_AuthStartupGate> createState() => _AuthStartupGateState();
}

class _AuthStartupGateState extends State<_AuthStartupGate> {
  late final Future<Widget> _destinationFuture;

  @override
  void initState() {
    super.initState();
    _destinationFuture = _determinerPageInitiale();
  }

  Future<Widget> _determinerPageInitiale() async {
    final authService = AuthService();
    if (authService.sessionActuelle == null) {
      return const LoginPage();
    }

    try {
      final profil = await ProfileService().recupererProfil();
      final role = profil?['role'] as String?;

      if (profil == null ||
          profil['actif'] != true ||
          role == null ||
          !RoleService.estRoleValide(role)) {
        await authService.seDeconnecter();
        return const LoginPage();
      }

      return NavigationService.pageSelonRole(role);
    } catch (_) {
      return const LoginPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _destinationFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: Color(0xFFF5F8F8),
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF287C83),
              ),
            ),
          );
        }
        return snapshot.data ?? const LoginPage();
      },
    );
  }
}

class _RouteTracker extends NavigatorObserver {
  String? currentRouteName;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    currentRouteName = route.settings.name;
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    currentRouteName = newRoute?.settings.name;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    currentRouteName = previousRoute?.settings.name;
  }
}
