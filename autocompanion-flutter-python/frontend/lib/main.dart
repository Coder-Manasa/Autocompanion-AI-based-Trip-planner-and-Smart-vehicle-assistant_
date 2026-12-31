import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firebase_options.dart';
import 'models.dart';
import 'screens/home_shell.dart';
import 'screens/landing_screen.dart';
import 'services/db_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const AutoCompanionApp());
}

class AutoCompanionApp extends StatelessWidget {
  const AutoCompanionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AutoCompanion — AI Trip Planner & Smart Document Manager',
      debugShowCheckedModeBanner: false,
      theme: buildCockpitTheme(),
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  final DbService _db = DbService();
  bool _signingIn = false;
  String? _authError;
  UserProfile? _profile;
  String? _loadedUid;

  Future<void> _signInWithGoogle() async {
    setState(() {
      _signingIn = true;
      _authError = null;
    });
    try {
      UserCredential cred;
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        cred = await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        final googleUser = await GoogleSignIn().signIn();
        if (googleUser == null) {
          setState(() => _signingIn = false);
          return;
        }
        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        cred = await FirebaseAuth.instance.signInWithCredential(credential);
      }
      if (cred.user != null) {
        final profile = await _db.ensureUserProfile(cred.user!);
        if (mounted) {
          setState(() {
            _profile = profile;
            _loadedUid = cred.user!.uid;
          });
        }
      }
    } catch (err) {
      final msg = err.toString();
      if (!msg.contains('popup-closed-by-user') && mounted) {
        setState(() => _authError = msg);
      }
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (!kIsWeb) {
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _profile = null;
        _loadedUid = null;
      });
    }
  }

  Future<void> _syncProfile(User user) async {
    if (_loadedUid == user.uid && _profile != null) return;
    _loadedUid = user.uid;
    try {
      final p = await _db.ensureUserProfile(user);
      if (mounted) setState(() => _profile = p);
    } catch (_) {
      if (mounted) {
        setState(() {
          _profile = UserProfile(
            uid: user.uid,
            displayName: user.displayName ?? user.email?.split('@').first ?? 'Traveler',
            email: user.email ?? '',
            photoURL: user.photoURL ?? '',
            defaultVehicle: 'EV',
            defaultCurrency: 'INR',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            decoration: const BoxDecoration(gradient: CockpitColors.pageGradient),
            child: const Scaffold(
              backgroundColor: Colors.transparent,
              body: Center(
                child: CircularProgressIndicator(color: CockpitColors.mint),
              ),
            ),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return LandingScreen(
            onSignIn: _signInWithGoogle,
            signingIn: _signingIn,
            error: _authError,
          );
        }

        if (_loadedUid != user.uid) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _syncProfile(user));
        }

        final activeProfile = _profile ??
            UserProfile(
              uid: user.uid,
              displayName: user.displayName ?? user.email?.split('@').first ?? 'Traveler',
              email: user.email ?? '',
              photoURL: user.photoURL ?? '',
              defaultVehicle: 'EV',
              defaultCurrency: 'INR',
            );

        return HomeShell(
          uid: user.uid,
          profile: activeProfile,
          db: _db,
          onSignOut: _signOut,
        );
      },
    );
  }
}
