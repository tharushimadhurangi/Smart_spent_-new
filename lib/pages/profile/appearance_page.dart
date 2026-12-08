
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppearancePage extends StatefulWidget {
  const AppearancePage({super.key});

  @override
  State<AppearancePage> createState() => _AppearancePageState();
}

class _AppearancePageState extends State<AppearancePage> {
  static const Color green = Color(0xFF087A3D);
  static const Color darkGreen = Color(0xFF065F46);
  static const Color lightGreen = Color(0xFFE5F5EC);

  bool darkMode = false;
  String selectedColor = 'Green';

  final List<Map<String, dynamic>> colors = [
    {'name': 'Green', 'color': Color(0xFF087A3D)},
    {'name': 'Blue', 'color': Color(0xFF246BCE)},
    {'name': 'Purple', 'color': Color(0xFF7B42C1)},
    {'name': 'Orange', 'color': Color(0xFFEF8527)},
  ];

  @override
  Widget build(BuildContext context) {
    final background = darkMode
        ? const Color(0xFF121B17)
        : const Color(0xFFF3FAF6);

    final cardColor = darkMode
        ? const Color(0xFF202B25)
        : Colors.white;

    final textColor = darkMode
        ? Colors.white
        : const Color(0xFF17231D);

    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,

        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: darkMode ? Colors.white : darkGreen,
          ),
          onPressed: () => Navigator.pop(context),
        ),

        title: const AppearanceSmartSpentLogo(),

        centerTitle: true,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              const SizedBox(height: 10),

              Text(
                'Appearance',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Customize your SmartSpent experience',
                style: TextStyle(
                  fontSize: 14,
                  color: darkMode ? Colors.white70 : Colors.black54,
                ),
              ),

              const SizedBox(height: 28),

              // THEME SECTION
              Text(
                'Theme',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),

              const SizedBox(height: 15),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(22),
                ),

                child: Column(
                  children: [

                    // LIGHT MODE
                    themeOption(
                      icon: Icons.light_mode_outlined,
                      title: 'Light Mode',
                      subtitle: 'Clean and bright appearance',
                      selected: !darkMode,
                      onTap: () {
                        setState(() {
                          darkMode = false;
                        });
                      },
                      cardColor: cardColor,
                      textColor: textColor,
                    ),

                    const Divider(height: 25),

                    // DARK MODE
                    themeOption(
                      icon: Icons.dark_mode_outlined,
                      title: 'Dark Mode',
                      subtitle: 'Comfortable dark appearance',
                      selected: darkMode,
                      onTap: () {
                        setState(() {
                          darkMode = true;
                        });
                      },
                      cardColor: cardColor,
                      textColor: textColor,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ACCENT COLOR SECTION
              Text(
                'Accent Color',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Choose your favorite app color',
                style: TextStyle(
                  fontSize: 14,
                  color: darkMode ? Colors.white70 : Colors.black54,
                ),
              ),

              const SizedBox(height: 15),

              Container(
                padding: const EdgeInsets.all(20),

                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(22),
                ),

                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,

                  children: colors.map((item) {
                    final color = item['color'] as Color;
                    final name = item['name'] as String;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedColor = name;
                        });
                      },

                      child: Column(
                        children: [
                          Container(
                            width: 48,
                            height: 48,

                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,

                              border: Border.all(
                                color: selectedColor == name
                                    ? textColor
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),

                            child: selectedColor == name
                                ? const Icon(
                                    Icons.check,
                                    color: Colors.white,
                                  )
                                : null,
                          ),

                          const SizedBox(height: 8),

                          Text(
                            name,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 28),

              // PREVIEW SECTION
              Text(
                'Preview',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),

              const SizedBox(height: 15),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),

                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(22),
                ),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,

                          decoration: BoxDecoration(
                            color: lightGreen,
                            borderRadius: BorderRadius.circular(15),
                          ),

                          child: Icon(
                            Icons.account_balance_wallet,
                            color: colors.firstWhere(
                              (item) => item['name'] == selectedColor,
                            )['color'],
                          ),
                        ),

                        const SizedBox(width: 15),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Balance',
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 14,
                                ),
                              ),

                              const SizedBox(height: 5),

                              Text(
                                'Rs. 125,000.00',
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    Container(
                      width: double.infinity,
                      height: 48,

                      decoration: BoxDecoration(
                        color: colors.firstWhere(
                          (item) => item['name'] == selectedColor,
                        )['color'],
                        borderRadius: BorderRadius.circular(15),
                      ),

                      child: const Center(
                        child: Text(
                          'Preview Button',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // SAVE BUTTON
              SizedBox(
                width: double.infinity,
                height: 58,

                child: ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Appearance preferences selected',
                        ),
                        backgroundColor: green,
                      ),
                    );
                  },

                  icon: const Icon(Icons.check_circle_outline),

                  label: const Text(
                    'Save Preferences',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.firstWhere(
                      (item) => item['name'] == selectedColor,
                    )['color'],

                    foregroundColor: Colors.white,

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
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

  Widget themeOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
    required Color cardColor,
    required Color textColor,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),

      child: Row(
        children: [

          Container(
            width: 50,
            height: 50,

            decoration: BoxDecoration(
              color: lightGreen,
              borderRadius: BorderRadius.circular(15),
            ),

            child: Icon(
              icon,
              color: green,
              size: 27,
            ),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: darkMode ? Colors.white70 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),

          Icon(
            selected
                ? Icons.radio_button_checked
                : Icons.radio_button_off,

            color: selected ? green : Colors.grey,
          ),
        ],
      ),
    );
  }
}

// LOGO
class AppearanceSmartSpentLogo extends StatelessWidget {
  const AppearanceSmartSpentLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,

      children: [
        Text(
          'S',
          style: GoogleFonts.lilitaOne(
            fontSize: 48,
            height: 0.9,
            color: const Color(0xFF087A3D),
          ),
        ),

        const SizedBox(width: 2),

        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'mart',
              style: GoogleFonts.lilitaOne(
                fontSize: 17,
                height: 0.95,
                color: const Color(0xFF087A3D),
              ),
            ),

            Text(
              'pend',
              style: GoogleFonts.lilitaOne(
                fontSize: 17,
                height: 0.95,
                color: const Color(0xFF087A3D),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
