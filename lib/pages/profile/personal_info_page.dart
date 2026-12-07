
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class PersonalInfoPage extends StatefulWidget {
  const PersonalInfoPage({super.key});

  @override
  State<PersonalInfoPage> createState() => _PersonalInfoPageState();
}

class _PersonalInfoPageState extends State<PersonalInfoPage> {
  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseStorage storage = FirebaseStorage.instance;

  late TextEditingController nameController;
  late TextEditingController emailController;

  Uint8List? selectedImage;

  bool isEditing = false;
  bool isLoading = false;
  bool isUploading = false;

  static const Color green = Color(0xFF08794F);
  static const Color darkGreen = Color(0xFF064E3B);
  static const Color lightGreen = Color(0xFFE3F6ED);
  static const Color background = Color(0xFFF5FAF7);

  @override
  void initState() {
    super.initState();

    final user = auth.currentUser;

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

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Pick image from Gallery
  Future<void> pickImage() async {
    try {
      final XFile? image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        selectedImage = bytes;
        isUploading = true;
      });

      await uploadImage(bytes);
    } catch (e) {
      if (!mounted) return;
      showMessage('Unable to select image.');
    }
  }

  // Upload image to Firebase Storage
  Future<void> uploadImage(Uint8List bytes) async {
    final user = auth.currentUser;

    if (user == null) {
      setState(() => isUploading = false);
      showMessage('Please login first.');
      return;
    }

    try {
      final ref = storage
          .ref()
          .child('profile_images')
          .child('${user.uid}.jpg');

      await ref.putData(
        bytes,
        SettableMetadata(contentType: 'image/jpeg'),
      );

      final imageUrl = await ref.getDownloadURL();

      await user.updatePhotoURL(imageUrl);

      await user.reload();

      if (!mounted) return;

      setState(() {
        isUploading = false;
      });

      showMessage('Profile picture updated successfully!');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isUploading = false;
      });

      showMessage('Image upload failed. Check Firebase Storage.');
    }
  }

  // Update display name
  Future<void> saveName() async {
    final user = auth.currentUser;
    final name = nameController.text.trim();

    if (user == null) {
      showMessage('User not logged in.');
      return;
    }

    if (name.isEmpty) {
      showMessage('Please enter your name.');
      return;
    }

    setState(() => isLoading = true);

    try {
      await user.updateDisplayName(name);
      await user.reload();

      if (!mounted) return;

      setState(() {
        isEditing = false;
        isLoading = false;
      });

      showMessage('Name updated successfully!');
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      showMessage('Unable to update name.');
    }
  }

  // Profile Avatar
  Widget buildAvatar(User? user) {
    ImageProvider? image;

    if (selectedImage != null) {
      image = MemoryImage(selectedImage!);
    } else if (user?.photoURL != null) {
      image = NetworkImage(user!.photoURL!);
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF9DE5C4),
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: green.withOpacity(0.12),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: CircleAvatar(
            radius: 65,
            backgroundColor: lightGreen,
            backgroundImage: image,
            child: image == null
                ? const Icon(
                    Icons.person,
                    size: 65,
                    color: green,
                  )
                : null,
          ),
        ),

        Positioned(
          bottom: 3,
          right: 0,
          child: GestureDetector(
            onTap: isUploading ? null : pickImage,
            child: Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [green, darkGreen],
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: green.withOpacity(0.2),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: isUploading
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.edit,
                      color: Colors.white,
                      size: 19,
                    ),
            ),
          ),
        ),
      ],
    );
  }

  // Detail row
  Widget detailRow({
    required IconData icon,
    required String title,
    required String value,
    Widget? trailing,
    bool editable = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 17,
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: lightGreen,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                icon,
                color: green,
                size: 27,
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
                      color: Color(0xFF64716B),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: const TextStyle(
                      color: Color(0xFF17231D),
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),

            trailing ??
                Icon(
                  editable ? Icons.edit_outlined : Icons.lock_outline,
                  color: editable ? green : Colors.grey,
                  size: 22,
                ),
          ],
        ),
      ),
    );
  }

  Widget statusRow({
    required IconData icon,
    required String title,
    required String value,
    required Widget trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 17,
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: lightGreen,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              icon,
              color: green,
              size: 27,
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
                    color: Color(0xFF64716B),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(
                    color: Color(0xFF17231D),
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),

          trailing,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser;

    final provider = user?.providerData.isNotEmpty == true
        ? user!.providerData.first.providerId
        : 'unknown';

    final providerName = provider == 'google.com'
        ? 'Google'
        : provider == 'password'
            ? 'Email & Password'
            : provider;

    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        elevation: 0,
        backgroundColor: green,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Personal Information',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 25, 20, 35),
          child: Column(
            children: [
              // Profile header
              buildAvatar(user),

              const SizedBox(height: 22),

              Text(
                user?.displayName ?? 'SmartSpent User',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF17231D),
                ),
              ),

              const SizedBox(height: 8),

              Text(
                user?.email ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF64716B),
                ),
              ),

              const SizedBox(height: 35),

              // Account Details Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: green.withOpacity(0.07),
                      blurRadius: 25,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(
                          Icons.person_outline,
                          color: green,
                          size: 30,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Account Details',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: darkGreen,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // Name
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FAF5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: TextField(
                        controller: nameController,
                        readOnly: !isEditing,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.all(18),
                          prefixIcon: const Icon(
                            Icons.person_outline,
                            color: green,
                          ),
                          labelText: 'Full Name',
                          suffixIcon: isEditing
                              ? const Icon(
                                  Icons.edit,
                                  color: green,
                                )
                              : null,
                        ),
                      ),
                    ),

                    const SizedBox(height: 15),

                    // Email
                    detailRow(
                      icon: Icons.email_outlined,
                      title: 'Email Address',
                      value: user?.email ?? '',
                      editable: false,
                    ),

                    const Divider(color: Color(0xFFE7F0EA)),

                    // Account status
                    statusRow(
                      icon: Icons.verified_user_outlined,
                      title: 'Account Status',
                      value: user?.emailVerified == true
                          ? 'Verified'
                          : 'Active',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD5F5E4),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: green,
                              size: 18,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Active',
                              style: TextStyle(
                                color: darkGreen,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const Divider(color: Color(0xFFE7F0EA)),

                    // Login provider
                    statusRow(
                      icon: Icons.login_outlined,
                      title: 'Login Provider',
                      value: providerName,
                      trailing: provider == 'google.com'
                          ? const Icon(
                              Icons.g_mobiledata,
                              color: Colors.blue,
                              size: 38,
                            )
                          : const Icon(
                              Icons.email,
                              color: green,
                              size: 28,
                            ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Edit / Save button
              SizedBox(
                width: double.infinity,
                height: 62,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF39B980),
                        Color(0xFF08794F),
                        Color(0xFF065F46),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(35),
                    boxShadow: [
                      BoxShadow(
                        color: green.withOpacity(0.2),
                        blurRadius: 15,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: isLoading
                        ? null
                        : () {
                            if (isEditing) {
                              saveName();
                            } else {
                              setState(() {
                                isEditing = true;
                              });
                            }
                          },
                    icon: isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Icon(
                            isEditing
                                ? Icons.check
                                : Icons.edit_outlined,
                            color: Colors.white,
                          ),
                    label: Text(
                      isLoading
                          ? 'Saving...'
                          : isEditing
                              ? 'Save Changes'
                              : 'Edit Personal Details',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(35),
                      ),
                    ),
                  ),
                ),
              ),

              if (isEditing) ...[
                const SizedBox(height: 14),

                TextButton(
                  onPressed: () {
                    setState(() {
                      nameController.text =
                          auth.currentUser?.displayName ?? '';
                      isEditing = false;
                    });
                  },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 25),

              const Text(
                'SmartSpent • Manage your account securely',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF94A39A),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
