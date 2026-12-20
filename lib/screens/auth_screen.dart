
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';
import 'family_profiles_screen.dart';
import 'quran_reader_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _loading = false;

  static const Color forest = Color(0xFF123C32);
  static const Color emerald = Color(0xFF16845B);
  static const Color gold = Color(0xFFD9AD59);
  static const Color cream = Color(0xFFFFF8E9);

  // GOOGLE SIGN-IN FUNCTION
  Future<void> _signIn() async {
    if (_loading) return;

    // Google authentication is currently configured for iOS.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      _showMessage(
        'Google authentication is available in the configured '
        'iPhone build. Chrome is currently for interface testing.',
      );
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      // Authenticate using Google and Firebase.
      final result =
          await AuthService.instance.signInWithGoogle();

      if (!mounted) return;

      if (result.user == null) {
        throw StateError('Firebase user could not be created.');
      }

      // Open family profiles after successful authentication.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const FamilyProfilesScreen(),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        'Sign-in failed. Please try again.\n$error',
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  // OPEN QURAN READER
  void _openQuran() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const QuranReaderScreen(),
      ),
    );
  }

  // DISPLAY MESSAGES
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,

      // APP BAR WITH QURAN ACTION
      appBar: AppBar(
        backgroundColor: cream,
        foregroundColor: forest,
        elevation: 0,
        title: const Text(
          'Rijal al-Fajr',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Open Holy Quran',
            onPressed: _openQuran,
            icon: const Icon(
              Icons.menu_book_rounded,
              color: emerald,
              size: 26,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),

            child: SingleChildScrollView(
              padding: const EdgeInsets.all(25),

              child: Column(
                children: [
                  const SizedBox(height: 15),

                  // APPLICATION LOGO
                  ClipOval(
                    child: Image.asset(
                      'assets/images/img_launcher_art.jpg',
                      width: 95,
                      height: 95,
                      fit: BoxFit.cover,
                    ),
                  ),

                  const SizedBox(height: 18),

                  // ARABIC BRANDING
                  const Text(
                    'رجال الفجر',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'NotoNaskhArabic',
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: forest,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Your Journey Starts Here',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: forest,
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Sign in to protect your Salah progress, '
                    'family profiles and personal records.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: Colors.black54,
                    ),
                  ),

                  const SizedBox(height: 30),

                  // GOOGLE LOGIN CARD
                  Container(
                    padding: const EdgeInsets.all(24),

                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: gold.withValues(alpha: 0.6),
                      ),
                    ),

                    child: Column(
                      children: [
                        const Icon(
                          Icons.cloud_done_outlined,
                          color: emerald,
                          size: 50,
                        ),

                        const SizedBox(height: 18),

                        const Text(
                          'Your progress, protected.',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: forest,
                          ),
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          'Use your Google account to access '
                          'your existing records across devices.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.black54,
                            height: 1.5,
                          ),
                        ),

                        const SizedBox(height: 28),

                        // GOOGLE SIGN-IN BUTTON
                        SizedBox(
                          width: double.infinity,
                          height: 55,

                          child: ElevatedButton.icon(
                            onPressed: _loading ? null : _signIn,

                            icon: _loading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.login,
                                    color: Colors.white,
                                  ),

                            label: Text(
                              _loading
                                  ? 'Connecting...'
                                  : 'Continue with Google',

                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),

                            style: ElevatedButton.styleFrom(
                              backgroundColor: emerald,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: emerald,

                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Your account and family data remain '
                    'protected by Firebase authentication.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.black45,
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
