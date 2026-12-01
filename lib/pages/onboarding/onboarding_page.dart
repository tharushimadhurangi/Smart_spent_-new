
import 'package:flutter/material.dart';
import '../auth/login_page.dart';
import 'custom_s_logo_painter.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _controller = PageController();

  int currentPage = 0;
  String? selectedGoal;
  String? selectedChallenge;

  static const green = Color(0xFF087A3D);
  static const darkGreen = Color(0xFF075D32);
  static const lightGreen = Color(0xFFE5F8ED);
  static const mint = Color(0xFFE8F8EE);
  static const background = Color(0xFFF8FCF9);
  static const textColor = Color(0xFF17251C);

  final goals = [
    {'icon': '💰', 'title': 'Save money consistently'},
    {'icon': '💳', 'title': 'Reduce debt and expenses'},
    {'icon': '📈', 'title': 'Start investing and growing wealth'},
    {'icon': '🎯', 'title': 'Improve my overall financial habits'},
  ];

  final challenges = [
    {'icon': '🤔', 'title': "I don't know where my money goes"},
    {'icon': '😟', 'title': 'I struggle with saving'},
    {'icon': '📊', 'title': 'Investing feels too complicated'},
    {'icon': '🛍️', 'title': 'I spend too much without realizing it'},
  ];

  // Move to the next onboarding page
  void nextPage() {
    if (currentPage < 2) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      goToLogin();
    }
  }

  // Move to the previous onboarding page
  void previousPage() {
    if (currentPage > 0) {
      _controller.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  // Navigate to login page
  void goToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginPage(),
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
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildProgress(),
            Expanded(
              child: PageView(
                controller: _controller,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (index) {
                  setState(() => currentPage = index);
                },
                children: [
                  _welcomeScreen(),
                  _questionScreen(
                    title: 'What’s your main financial\ngoal right now?',
                    options: goals,
                    selected: selectedGoal,
                    onSelected: (value) {
                      setState(() => selectedGoal = value);
                    },
                    illustration: _goalIllustration(),
                  ),
                  _questionScreen(
                    title: 'What’s your biggest\nchallenge with money?',
                    options: challenges,
                    selected: selectedChallenge,
                    onSelected: (value) {
                      setState(() => selectedChallenge = value);
                    },
                    illustration: _challengeIllustration(),
                  ),
                ],
              ),
            ),
            _buildBottomButton(),
          ],
        ),
      ),
    );
  }

  // Header with logo, back button and skip button
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
      child: Row(
        children: [
          if (currentPage == 0)
            _logo()
          else
            GestureDetector(
              onTap: previousPage,
              child: const Icon(
                Icons.arrow_back_rounded,
                size: 27,
                color: darkGreen,
              ),
            ),
          const Spacer(),
          TextButton(
            onPressed: goToLogin,
            child: const Text(
              'Skip',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: darkGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // SmartSpend logo: S + mart + pend
  Widget _logo() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        CustomPaint(
          size: const Size(48, 54),
          painter: CustomSLogoPainter(color: green),
        ),
        const SizedBox(width: 2),
        const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'mart',
              style: TextStyle(
                color: green,
                fontSize: 19,
                height: 0.92,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.8,
              ),
            ),
            Text(
              'pend',
              style: TextStyle(
                color: green,
                fontSize: 19,
                height: 0.92,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.8,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Progress indicators
  Widget _buildProgress() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(3, (index) {
          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 6),
            height: 10,
            width: currentPage == index ? 15 : 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: currentPage == index
                  ? green
                  : const Color(0xFFCBEBDD),
            ),
          );
        }),
      ),
    );
  }

  // Screen 01 - Welcome
  Widget _welcomeScreen() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 23),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: constraints.maxHeight * 0.34,
                  child: _welcomeIllustration(),
                ),

                const SizedBox(height: 12),

                const Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'Crush Your Finances,\n'),
                      TextSpan(text: 'One '),
                      TextSpan(
                        text: 'Smart Move',
                        style: TextStyle(color: green),
                      ),
                      TextSpan(text: ' at a Time!'),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 23,
                    height: 1.3,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF171C19),
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Plan, track, save, and grow your money\nwith SmartSpend.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.45,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF52665A),
                  ),
                ),

                const SizedBox(height: 15),
              ],
            ),
          ),
        );
      },
    );
  }

  // Welcome illustration
  Widget _welcomeIllustration() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          height: 240,
          width: 240,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFE6F8EC),
            boxShadow: [
              BoxShadow(
                color: green.withValues(alpha: 0.08),
                blurRadius: 40,
                spreadRadius: 15,
              ),
            ],
          ),
        ),

        Container(
          height: 225,
          width: 145,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: green, width: 7),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: green.withValues(alpha: 0.17),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.pie_chart_rounded,
                size: 75,
                color: Color(0xFF36B96D),
              ),
              const SizedBox(height: 15),
              _line(80),
              _line(65),
              _line(75),
            ],
          ),
        ),

        Positioned(
          right: 10,
          top: 80,
          child: Transform.rotate(
            angle: -0.5,
            child: const Icon(
              Icons.trending_up_rounded,
              size: 100,
              color: Color(0xFF28C85A),
            ),
          ),
        ),

        Positioned(
          bottom: 15,
          right: 15,
          child: _moneyCoin(),
        ),

        Positioned(
          bottom: 20,
          left: 8,
          child: _decorationIcon(
            Icons.person_rounded,
            80,
          ),
        ),
      ],
    );
  }

  // Screen 02 - Financial goals
  Widget _goalIllustration() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 180,
          height: 180,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFDDF5E5),
          ),
        ),

        Container(
          width: 125,
          height: 150,
          decoration: BoxDecoration(
            color: const Color(0xFF27A65B),
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              BoxShadow(
                color: green.withValues(alpha: 0.18),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(
            Icons.savings_rounded,
            color: Color(0xFFFFC928),
            size: 85,
          ),
        ),

        Positioned(
          top: 5,
          child: _coin(),
        ),

        Positioned(
          bottom: 15,
          left: 35,
          child: _coin(),
        ),

        Positioned(
          bottom: 15,
          right: 35,
          child: _coin(),
        ),

        const Positioned(
          bottom: 20,
          right: 20,
          child: Icon(
            Icons.bar_chart_rounded,
            color: Color(0xFFFFB52A),
            size: 85,
          ),
        ),

        const Positioned(
          top: 35,
          right: 25,
          child: Icon(
            Icons.trending_up_rounded,
            color: Color(0xFF35BD57),
            size: 55,
          ),
        ),
      ],
    );
  }

  // Screen 03 - Money challenges
  Widget _challengeIllustration() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 180,
          height: 180,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFDDF5E5),
          ),
        ),

        _coin(size: 105),

        Positioned(
          top: 35,
          child: Transform.rotate(
            angle: -0.2,
            child: Container(
              width: 135,
              height: 55,
              decoration: BoxDecoration(
                color: const Color(0xFFFFD5B8),
                borderRadius: BorderRadius.circular(40),
              ),
              child: const Icon(
                Icons.front_hand_rounded,
                color: Color(0xFFE8A77E),
                size: 45,
              ),
            ),
          ),
        ),

        Positioned(
          bottom: 35,
          child: Transform.rotate(
            angle: 0.2,
            child: Container(
              width: 135,
              height: 55,
              decoration: BoxDecoration(
                color: const Color(0xFFFFD5B8),
                borderRadius: BorderRadius.circular(40),
              ),
              child: const Icon(
                Icons.back_hand_rounded,
                color: Color(0xFFE8A77E),
                size: 45,
              ),
            ),
          ),
        ),

        const Positioned(
          left: 30,
          top: 75,
          child: Icon(
            Icons.auto_awesome,
            color: Color(0xFFFFB52A),
            size: 30,
          ),
        ),

        const Positioned(
          right: 30,
          bottom: 75,
          child: Icon(
            Icons.auto_awesome,
            color: Color(0xFFFFB52A),
            size: 30,
          ),
        ),
      ],
    );
  }

  // Question screens
  Widget _questionScreen({
    required String title,
    required List<Map<String, String>> options,
    required String? selected,
    required ValueChanged<String> onSelected,
    required Widget illustration,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
            ),
            child: Column(
              children: [
                Container(
                  height: constraints.maxHeight * 0.29,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: mint,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: illustration,
                ),

                const SizedBox(height: 15),

                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 23,
                    height: 1.3,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF171C19),
                  ),
                ),

                const SizedBox(height: 17),

                ...options.map((option) {
                  final value = option['title']!;
                  final isSelected = selected == value;

                  return GestureDetector(
                    onTap: () => onSelected(value),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 15,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFFC9F1D8)
                            : lightGreen,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? green
                              : const Color(0xFFDDF0E3),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            option['icon']!,
                            style: const TextStyle(fontSize: 22),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: Text(
                              value,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                              ),
                            ),
                          ),

                          if (isSelected)
                            const Icon(
                              Icons.check_circle,
                              color: green,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  // Money coin
  Widget _moneyCoin({double size = 85}) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFFFC928),
        border: Border.all(
          color: const Color(0xFFE9A900),
          width: 5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withValues(alpha: 0.22),
            blurRadius: 15,
          ),
        ],
      ),
      child: Icon(
        Icons.attach_money_rounded,
        size: size * 0.65,
        color: Colors.white,
      ),
    );
  }

  Widget _coin({double size = 52}) {
    return _moneyCoin(size: size);
  }

  // Decoration icon
  Widget _decorationIcon(IconData icon, double size) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: green,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: green.withValues(alpha: 0.2),
            blurRadius: 15,
          ),
        ],
      ),
      child: Icon(
        icon,
        color: Colors.white,
        size: size * 0.6,
      ),
    );
  }

  // Illustration lines
  Widget _line(double width) {
    return Container(
      height: 6,
      width: width,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFD9EFE0),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  // Bottom navigation button
  Widget _buildBottomButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          onPressed: nextPage,
          style: ElevatedButton.styleFrom(
            backgroundColor: darkGreen,
            foregroundColor: Colors.white,
            elevation: 3,
            shadowColor: green.withValues(alpha: 0.25),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                currentPage == 0
                    ? 'Get Started'
                    : currentPage == 2
                        ? 'Continue'
                        : 'Next',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 13),
              const Icon(Icons.arrow_forward_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
