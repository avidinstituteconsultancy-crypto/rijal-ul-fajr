
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'screens/auth_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase on iPhone.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.ios,
    );
  }

  runApp(const RijalAlFajrApp());
}

// Application colors
const Color deepForest = Color(0xFF123C32);
const Color emerald = Color(0xFF16845B);
const Color warmGold = Color(0xFFD9AD59);
const Color softCream = Color(0xFFFFF8E9);


// MAIN APPLICATION
class RijalAlFajrApp extends StatelessWidget {
  const RijalAlFajrApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rijal Al-Fajr',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'PlusJakartaSans',
        colorScheme: ColorScheme.fromSeed(
          seedColor: emerald,
          brightness: Brightness.light,
        ),
      ),

      home: const WelcomeScreen(),
    );
  }
}


// WELCOME SCREEN
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  // Open authentication screen
  void startJourney(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AuthScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: deepForest,

      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              deepForest,
              emerald,
              deepForest,
            ],
          ),
        ),

        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),

              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 22,
                ),

                child: Column(
                  children: [
                    const SizedBox(height: 12),

                    ClipOval(
                      child: Image.asset(
                        'assets/images/img_launcher_art.jpg',
                        height: 88,
                        width: 88,
                        fit: BoxFit.cover,
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'رجال الفجر',
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'NotoNaskhArabic',
                        fontSize: 43,
                        fontWeight: FontWeight.bold,
                        color: warmGold,
                      ),
                    ),

                    const SizedBox(height: 5),

                    const Text(
                      'Your Daily Salah Companion',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 5),

                    const Text(
                      'Powered by AVID Institute and Consultancy',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: warmGold,
                        letterSpacing: 0.5,
                      ),
                    ),

                    const SizedBox(height: 28),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: AspectRatio(
                        aspectRatio: 1.35,
                        child: Image.asset(
                          'assets/images/img_welcome_fajr.jpg',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),

                    const SizedBox(height: 25),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(23),

                      decoration: BoxDecoration(
                        color: softCream,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: warmGold,
                          width: 1.2,
                        ),
                      ),

                      child: Column(
                        children: [
                          const Text(
                            'Build loving consistency in your five daily prayers together as a family.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: deepForest,
                              fontSize: 15,
                              height: 1.6,
                              fontWeight: FontWeight.w500,
                            ),
                          ),

                          const SizedBox(height: 22),

                          SizedBox(
                            width: double.infinity,
                            height: 55,

                            child: ElevatedButton(
                              onPressed: () => startJourney(context),

                              style: ElevatedButton.styleFrom(
                                backgroundColor: emerald,
                                foregroundColor: Colors.white,
                                elevation: 0,

                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),

                              child: const Text(
                                'Get Started',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
