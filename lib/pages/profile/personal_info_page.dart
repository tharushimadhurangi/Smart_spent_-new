
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

class PersonalInfoPage extends StatefulWidget {
  const PersonalInfoPage({super.key});

  @override
  State<PersonalInfoPage> createState() =>
      _PersonalInfoPageState();
}

class _PersonalInfoPageState extends State<PersonalInfoPage> {
  static const Color green = Color(0xFF087A3D);
  static const Color darkGreen = Color(0xFF065F46);
  static const Color lightGreen = Color(0xFFE5F5EC);
  static const Color background = Color(0xFFF3FAF6);

  final user = FirebaseAuth.instance.currentUser;

  late TextEditingController nameController;
  late TextEditingController emailController;

  DateTime? selectedDate;
  String gender = 'Female';
  bool saving = false;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: user?.displayName ?? '',
    );

    emailController = TextEditingController(
      text: user?.email ?? '',
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    super.dispose();
  }

  Future<void> selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime(2005, 1, 1),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: green,
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null) {
      setState(() {
        selectedDate = date;
      });
    }
  }

  Future<void> saveChanges() async {
    if (nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your full name'),
        ),
      );
      return;
    }

    setState(() {
      saving = true;
    });

    try {
      await user?.updateDisplayName(
        nameController.text.trim(),
      );

      await user?.reload();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating profile: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  InputDecoration fieldDecoration({
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: green),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.all(17),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: Color(0xFFDDE7E0),
        ),
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: Color(0xFFDDE7E0),
        ),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: green,
          width: 1.5,
        ),
      ),
    );
  }

  Widget label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: Color(0xFF26352C),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,

        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: darkGreen,
          ),
          onPressed: () => Navigator.pop(context),
        ),

        title: const SmartSpentPersonalLogo(),
        centerTitle: true,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            children: [
              const Text(
                'Personal Information',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: darkGreen,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'View and update your account details',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.black54,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 28),

              // PROFILE PHOTO
              Stack(
                children: [
                  CircleAvatar(
                    radius: 65,
                    backgroundColor: Colors.white,
                    backgroundImage: user?.photoURL != null
                        ? NetworkImage(user!.photoURL!)
                        : null,
                    child: user?.photoURL == null
                        ? const Icon(
                            Icons.person,
                            size: 75,
                            color: green,
                          )
                        : null,
                  ),

                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(11),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        color: green,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // INFORMATION FORM
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),

                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    label('Full Name'),

                    TextField(
                      controller: nameController,
                      decoration: fieldDecoration(
                        icon: Icons.person_outline,
                      ),
                    ),

                    const SizedBox(height: 22),

                    label('Email'),

                    TextField(
                      controller: emailController,
                      readOnly: true,
                      decoration: fieldDecoration(
                        icon: Icons.email_outlined,
                      ),
                    ),

                    const SizedBox(height: 22),

                    label('Date of Birth'),

                    InkWell(
                      onTap: selectDate,
                      child: InputDecorator(
                        decoration: fieldDecoration(
                          icon: Icons.calendar_month,
                          suffix: const Icon(
                            Icons.calendar_month,
                            color: green,
                          ),
                        ),

                        child: Text(
                          selectedDate == null
                              ? 'Select date of birth'
                              : '${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}',
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    label('Gender'),

                    Wrap(
                      spacing: 10,
                      children: [
                        genderOption('Female'),
                        genderOption('Male'),
                        genderOption('Other'),
                      ],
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
                  onPressed: saving ? null : saveChanges,

                  icon: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(
                          Icons.check_circle_outline,
                        ),

                  label: Text(
                    saving ? 'Saving...' : 'Save Changes',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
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

  Widget genderOption(String value) {
    final isSelected = gender == value;

    return ChoiceChip(
      label: Text(value),
      selected: isSelected,
      selectedColor: green,

      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
      ),

      onSelected: (_) {
        setState(() {
          gender = value;
        });
      },
    );
  }
}

// SPLASH SCREEN LOGO STYLE
class SmartSpentPersonalLogo extends StatelessWidget {
  const SmartSpentPersonalLogo({super.key});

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
