
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'onboarding_page.dart';
import '../../widget/smartspend_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  late Animation<double> _sFade;
  late Animation<double> _martFade;
  late Animation<double> _pendFade;

  late Animation<Offset> _sSlide;
  late Animation<Offset> _martSlide;
  late Animation<Offset> _pendSlide;

  static const green = Color(0xFF087A3D);

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    // S animation
    _sFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.0,
        0.35,
        curve: Curves.easeIn,
      ),
    );

    _sSlide = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.0,
          0.35,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    // mart animation
    _martFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.30,
        0.65,
        curve: Curves.easeIn,
      ),
    );

    _martSlide = Tween<Offset>(
      begin: const Offset(0.5, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.30,
          0.65,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    // pend animation
    _pendFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.60,
        0.95,
        curve: Curves.easeIn,
      ),
    );

    _pendSlide = Tween<Offset>(
      begin: const Offset(0.5, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.60,
          0.95,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    _controller.forward();

    navigateToOnboarding();
  }

  // Navigate to Onboarding
  Future<void> navigateToOnboarding() async {
    await Future.delayed(const Duration(seconds: 5));

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, secondaryAnimation) =>
            const OnboardingPage(),
        transitionsBuilder: (
          _,
          animation,
          secondaryAnimation,
          child,
        ) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 700),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFB8F0CC),
                Color(0xFFD8F7E3),
                Color(0xFFE8FAEE),
                Color(0xFFB9EFD0),
              ],
            ),
          ),
          child: Stack(
            children: [
              // Background glow
              Positioned(
                top: -100,
                left: -100,
                child: _glow(300),
              ),

              Positioned(
                bottom: -100,
                right: -100,
                child: _glow(350),
              ),

              // Animated SmartSpend Logo
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 25,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Large S animation
                        FadeTransition(
                          opacity: _sFade,
                          child: SlideTransition(
                            position: _sSlide,
                            child: Text(
                              'S',
                              style: GoogleFonts.lilitaOne(
                                fontSize: 165,
                                height: 0.9,
                                color: green,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 5),

                        // mart and pend animations
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            // mart
                            FadeTransition(
                              opacity: _martFade,
                              child: SlideTransition(
                                position: _martSlide,
                                child: Text(
                                  'mart',
                                  style: GoogleFonts.lilitaOne(
                                    fontSize: 57,
                                    height: 0.95,
                                    color: green,
                                  ),
                                ),
                              ),
                            ),

                            // pend
                            FadeTransition(
                              opacity: _pendFade,
                              child: SlideTransition(
                                position: _pendSlide,
                                child: Text(
                                  'pend',
                                  style: GoogleFonts.lilitaOne(
                                    fontSize: 57,
                                    height: 0.95,
                                    color: green,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Background glow effect
  Widget _glow(double size) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Color(0x4436B66D),
            Color(0x2236B66D),
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}
