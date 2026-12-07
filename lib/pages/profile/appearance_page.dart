
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppearancePage extends StatefulWidget {
  const AppearancePage({super.key});

  @override
  State<AppearancePage> createState() => _AppearancePageState();
}

class _AppearancePageState extends State<AppearancePage> {
  static const Color green = Color(0xFF08794F);
  static const Color darkGreen = Color(0xFF065F46);
  static const Color lightGreen = Color(0xFFE5F5EC);

  String selectedTheme = 'Light';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadTheme();
  }

  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      selectedTheme = prefs.getString('appearance_theme') ?? 'Light';
      isLoading = false;
    });
  }

  Future<void> selectTheme(String theme) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('appearance_theme', theme);

    setState(() {
      selectedTheme = theme;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$theme theme selected'),
        backgroundColor: green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget buildThemeOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required String theme,
    required Color previewColor,
    required Color previewBackground,
  }) {
    final isSelected = selectedTheme == theme;

    return GestureDetector(
      onTap: () => selectTheme(theme),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected ? green : const Color(0xFFE3EBE5),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: green.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 65,
              height: 65,
              decoration: BoxDecoration(
                color: previewBackground,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                icon,
                color: previewColor,
                size: 32,
              ),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF17231D),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF77857D),
                    ),
                  ),
                ],
              ),
            ),

            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 25,
              height: 25,
              decoration: BoxDecoration(
                color: isSelected ? green : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? green
                      : const Color(0xFFCBD5CE),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildPreview() {
    final isDark = selectedTheme == 'Dark';

    final cardColor = isDark
        ? const Color(0xFF26352E)
        : Colors.white;

    final textColor = isDark
        ? Colors.white
        : const Color(0xFF17231D);

    final backgroundColor = isDark
        ? const Color(0xFF142019)
        : const Color(0xFFF0FAF5);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Live Preview',
            style: TextStyle(
              fontSize: 14,
              color: textColor.withOpacity(0.7),
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 15),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: lightGreen,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: green,
                    size: 25,
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SmartSpent',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Manage your expenses',
                        style: TextStyle(
                          fontSize: 12,
                          color: textColor.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),

                const Icon(
                  Icons.check_circle,
                  color: green,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5FAF7),

      appBar: AppBar(
        backgroundColor: green,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Appearance',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: green,
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [green, darkGreen],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: green.withOpacity(0.18),
                          blurRadius: 18,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.palette_outlined,
                          color: Colors.white,
                          size: 38,
                        ),
                        SizedBox(height: 18),
                        Text(
                          'Personalize Your App',
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Choose the look and feel that suits you.',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  const Text(
                    'Theme Mode',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: darkGreen,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Select your preferred app appearance.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF78857D),
                    ),
                  ),

                  const SizedBox(height: 20),

                  buildThemeOption(
                    title: 'Light Mode',
                    subtitle: 'Clean and bright appearance',
                    icon: Icons.light_mode_outlined,
                    theme: 'Light',
                    previewColor: green,
                    previewBackground: lightGreen,
                  ),

                  const SizedBox(height: 15),

                  buildThemeOption(
                    title: 'Dark Mode',
                    subtitle: 'Comfortable in low light',
                    icon: Icons.dark_mode_outlined,
                    theme: 'Dark',
                    previewColor: Colors.white,
                    previewBackground: const Color(0xFF26352E),
                  ),

                  const SizedBox(height: 15),

                  buildThemeOption(
                    title: 'System Default',
                    subtitle: 'Follow your device settings',
                    icon: Icons.settings_suggest_outlined,
                    theme: 'System',
                    previewColor: green,
                    previewBackground: const Color(0xFFE5F5EC),
                  ),

                  const SizedBox(height: 30),

                  const Text(
                    'Preview',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: darkGreen,
                    ),
                  ),

                  const SizedBox(height: 15),

                  buildPreview(),

                  const SizedBox(height: 25),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: lightGreen,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: green,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Your appearance preference is saved on this device.',
                            style: TextStyle(
                              fontSize: 13,
                              color: darkGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
    );
  }
}
