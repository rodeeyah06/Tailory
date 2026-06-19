import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../main.dart';
import '../../../shared/services/supabase_service.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _fadeAnimation =
        Tween<double>(begin: 0.4, end: 1.0).animate(
          CurvedAnimation(
              parent: _controller,
              curve: Curves.easeInOut),
        );

    _listenToAuth();
  }

  void _listenToAuth() {
    _authSubscription = Supabase.instance.client.auth
        .onAuthStateChange
        .listen((data) async {
      if (!mounted) return;

      final event = data.event;
      final session = data.session;
      final user = session?.user;

      print('DEBUG AuthGate: event=$event');
      print('DEBUG AuthGate: user=${user?.id}');
      print(
          'DEBUG AuthGate: business=${user?.userMetadata?['business_name']}');

      if (event == AuthChangeEvent.signedOut ||
          user == null ||
          session == null) {
        if (mounted) context.go('/welcome');
        return;
      }

      if (event == AuthChangeEvent.signedIn ||
          event == AuthChangeEvent.tokenRefreshed ||
          event == AuthChangeEvent.initialSession) {

        if (user != null) {
          SupabaseService.instance.setUid(user.id);
        }

        // Load measurement config
        try {
          final config = await SupabaseService.instance
              .getMeasurementConfig();
          print('DEBUG AuthGate: config=$config');
          if (config != null) {
            appConfiguredGenders = List<String>.from(
                config['genders'] ?? []);
            appConfiguredFields['female'] =
            List<String>.from(
                config['female_fields'] ?? []);
            appConfiguredFields['male'] =
            List<String>.from(
                config['male_fields'] ?? []);
            appConfiguredFields['children'] =
            List<String>.from(
                config['children_fields'] ?? []);
            appHasConfig = true;
            print(
                'DEBUG AuthGate: genders=$appConfiguredGenders');
          }
        } catch (e) {
          print('DEBUG AuthGate: config error=$e');
        }

        if (mounted) context.go('/home');
      }
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1015),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FadeTransition(
              opacity: _fadeAnimation,
              child: const Text(
                'tailory',
                style: TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 42,
                  fontWeight: FontWeight.w700,
                  fontStyle: FontStyle.italic,
                  color: Color(0xFFD4537E),
                  letterSpacing: 2,
                ),
              ),
            ),
            const SizedBox(height: 48),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                color: Color(0xFFD4537E),
                strokeWidth: 2.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}