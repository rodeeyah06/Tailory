import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/services/supabase_service.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() =>
      _VerifyEmailScreenState();
}

class _VerifyEmailScreenState
    extends State<VerifyEmailScreen> {
  Timer? _timer;

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkBlush = Color(0xFFFBEAF0);
  static const _pinkSoft = Color(0xFFF4C0D1);

  @override
  void initState() {
    super.initState();
    _startCheck();
  }

  void _startCheck() {
    _timer =
        Timer.periodic(const Duration(seconds: 3), (_) async {
          await Supabase.instance.client.auth.refreshSession();
          final user =
              Supabase.instance.client.auth.currentUser;
          if (user != null &&
              user.emailConfirmedAt != null &&
              mounted) {
            _timer?.cancel();
            context.go('/onboarding');
          }
        });
  }

  Future<void> _resend() async {
    final user =
        Supabase.instance.client.auth.currentUser;
    if (user?.email != null) {
      await Supabase.instance.client.auth.resend(
        type: OtpType.signup,
        email: user!.email!,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Verification email sent'),
            backgroundColor: Color(0xFFD4537E),
          ),
        );
      }
    }
  }

  Future<void> _signOut() async {
    await SupabaseService.instance.signOut();
    if (mounted) context.go('/welcome');
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user =
        Supabase.instance.client.auth.currentUser;
    final email = user?.email ?? '';

    return Scaffold(
      backgroundColor: _black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding:
              const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: _signOut,
                  child: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E1F28),
                      borderRadius:
                      BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Color(0xFFFDF8F2),
                      size: 16,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: _cream,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                      28, 40, 28, 28),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 80, height: 80,
                        decoration: BoxDecoration(
                          color: _pinkBlush,
                          borderRadius:
                          BorderRadius.circular(24),
                        ),
                        child: const Icon(
                          Icons
                              .mark_email_unread_outlined,
                          color: _pink,
                          size: 36,
                        ),
                      ),

                      const SizedBox(height: 28),

                      RichText(
                        textAlign: TextAlign.center,
                        text: const TextSpan(
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1015),
                            height: 1.2,
                          ),
                          children: [
                            TextSpan(
                                text: 'Check your\n'),
                            TextSpan(
                              text: 'inbox',
                              style: TextStyle(
                                fontStyle: FontStyle.italic,
                                color: _pink,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      const Text(
                        'We sent a verification link to',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 14,
                          color: Color(0xFF9A7F8A),
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        email,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1015),
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Click the link to verify your account. This page updates automatically.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 13,
                          color: Color(0xFF9A7F8A),
                          height: 1.6,
                        ),
                      ),

                      const SizedBox(height: 32),

                      Row(
                        mainAxisAlignment:
                        MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 14, height: 14,
                            child:
                            CircularProgressIndicator(
                              color: _pink,
                              strokeWidth: 2,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Waiting for verification...',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 12,
                              color: Color(0xFF9A7F8A),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),

                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton(
                          onPressed: _resend,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _pink,
                            side: const BorderSide(
                                color: _pink, width: 1.5),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(
                                  100),
                            ),
                          ),
                          child: const Text(
                            'Resend verification email',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Dev skip
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () =>
                              context.go('/onboarding'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _pinkBlush,
                            foregroundColor:
                            const Color(0xFF9A7F8A),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(
                                  100),
                              side: BorderSide(
                                  color: _pinkSoft),
                            ),
                          ),
                          child: const Text(
                            'Skip for now (dev only)',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      GestureDetector(
                        onTap: _signOut,
                        child: const Text(
                          'Wrong email? Go back',
                          style: TextStyle(
                            fontFamily: 'DMSans',
                            color: Color(0xFF9A7F8A),
                            fontSize: 13,
                            decoration:
                            TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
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