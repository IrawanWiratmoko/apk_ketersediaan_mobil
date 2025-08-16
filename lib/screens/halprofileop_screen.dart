// File: lib/screens/halprofile_screen.dart

import 'dart:io';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lottie/lottie.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';

class ProfilOperatorScreen extends StatefulWidget {
  const ProfilOperatorScreen({super.key});

  @override
  State<ProfilOperatorScreen> createState() => _ProfilOperatorScreenState();
}

class _ProfilOperatorScreenState extends State<ProfilOperatorScreen>
    with SingleTickerProviderStateMixin {
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  String nik = '',
      username = '',
      email = '',
      mobile = '',
      division = '',
      photoBase64 = '';
  bool isLoading = true, isEditingPassword = false, passwordChanged = false;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Lista de background gradients
  final List<List<Color>> _gradientSets = [
    [const Color.fromARGB(255, 0, 22, 83), const Color(0xFF2575FC)],
    [
      const Color.fromARGB(255, 26, 127, 241),
      const Color.fromARGB(255, 60, 57, 241)
    ],
    [const Color(0xFF0061FF), const Color.fromARGB(255, 26, 75, 207)],
  ];
  late List<Color> _currentGradient;

  @override
  void initState() {
    super.initState();
    _currentGradient = _gradientSets[0]; // Default gradient
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _loadProfil();
    _animationController.forward();
  }

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadProfil() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (doc.exists) {
      final data = doc.data()!;
      setState(() {
        nik = data['nik'] ?? '';
        username = data['username'] ?? '';
        email = data['email'] ?? '';
        mobile = data['mobile'] ?? '';
        division = data['division'] ?? '';
        photoBase64 = data['photoBase64'] ?? '';
        isLoading = false;

        // Randomly select a gradient for this session
        _currentGradient =
            _gradientSets[DateTime.now().millisecond % _gradientSets.length];
      });
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (picked == null) return;

    final file = File(picked.path);
    final bytes = await file.readAsBytes();
    final base64String = base64Encode(bytes);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .update({'photoBase64': base64String});

    setState(() => photoBase64 = base64String);
  }

  void _showSuccessAnimation(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.0),
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            height: 300,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Lottie.network(
                  'https://assets1.lottiefiles.com/packages/lf20_jbrw3hcz.json',
                  height: 150,
                  repeat: false,
                ),
                const SizedBox(height: 20),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (context.mounted) Navigator.of(context).pop();
    });
  }

  void _logout(BuildContext context) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.pop(context); // Close dialog
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildDrawer(), // Menggunakan _buildDrawer baru
      backgroundColor: Colors.white,
      body: isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Lottie.network(
                    'https://assets6.lottiefiles.com/packages/lf20_usmfx6bp.json',
                    width: 150,
                    height: 150,
                  ),
                  const SizedBox(height: 20),
                  AnimatedTextKit(
                    animatedTexts: [
                      WavyAnimatedText(
                        'Loading Profile...',
                        textStyle: const TextStyle(
                          fontSize: 18.0,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueAccent,
                        ),
                      ),
                    ],
                    isRepeatingAnimation: true,
                  ),
                ],
              ),
            )
          : Stack(
              children: [
                // Background with gradiente
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _currentGradient,
                    ),
                  ),
                ),

                // Main content
                SafeArea(
                  child: AnimatedBuilder(
                    animation: _fadeAnimation,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _fadeAnimation.value,
                        child: child,
                      );
                    },
                    child: Column(
                      children: [
                        _buildAppBar(),
                        _buildProfileHeader(),
                        _buildProfileBody(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  // Widget Drawer baru dari operator_dashboard.dart (sudah disesuaikan)
  Widget _buildDrawer() {
    return Drawer(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3AB2FF), Color(0xFF2980b9)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 30),
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      // ignore: deprecated_member_use
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      spreadRadius: 2,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.white,
                  backgroundImage: photoBase64.isNotEmpty
                      ? MemoryImage(base64Decode(photoBase64.trim()))
                      : null,
                  child: photoBase64.isEmpty
                      ? const Icon(Icons.person,
                          size: 50, color: Color(0xFF3AB2FF))
                      : null,
                ),
              ),
              const SizedBox(height: 20),
              Column(
                children: [
                  Text(
                    username, // Menggunakan variabel state username
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    nik, // Menggunakan variabel state email sebagai ganti NIK
                    style: GoogleFonts.poppins(
                      // ignore: deprecated_member_use
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                  ),
                  child: ListView(
                    padding: const EdgeInsets.only(top: 30),
                    children: [
                      _drawerTile(Icons.dashboard, 'Dashboard', () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/operator');
                      }),
                      _drawerTile(Icons.approval, 'Approval', () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/approvop');
                      }),
                      _drawerTile(Icons.directions_car, 'Kelola Mobil', () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/kelolamobilop');
                      }),
                      _drawerTile(Icons.history, 'History', () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/history_operator');
                      }),
                      _drawerTile(Icons.info_outline, 'Tentang Aplikasi', () {
                        Navigator.pop(context);
                        showAboutDialog(
                          context: context,
                          applicationName:
                              'Operator Dashboard', // Nama aplikasi bisa disesuaikan
                          applicationVersion:
                              'v1.2.0', // Versi aplikasi bisa disesuaikan
                          applicationIcon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              // ignore: deprecated_member_use
                              color: const Color(0xFF3AB2FF).withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons
                                  .person_search_rounded, // Ikon bisa disesuaikan
                              color: _currentGradient[
                                  0], // Menggunakan warna dari gradient profil
                              size: 24,
                            ),
                          ),
                          children: [
                            const SizedBox(height: 10),
                            Text(
                              'Aplikasi manajemen Operator untuk mengelola mobil dan approval peminjaman mobil.',
                              style: GoogleFonts.poppins(fontSize: 14),
                            ),
                          ],
                        );
                      }),
                      const Divider(height: 40),
                      _drawerTile(Icons.logout, 'Keluar', () async {
                        Navigator.pop(context); // Tutup drawer
                        _logout(context);
                      }, isLogout: true),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper widget _drawerTile dari operator_dashboard.dart
  Widget _drawerTile(IconData icon, String title, VoidCallback onTap,
      {bool isLogout = false}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isLogout
              // ignore: deprecated_member_use
              ? Colors.red.withOpacity(0.1)
              // ignore: deprecated_member_use
              : const Color(0xFF3AB2FF).withOpacity(
                  0.1), // Bisa juga menggunakan _currentGradient[0].withOpacity(0.1)
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: isLogout
              ? Colors.red
              : const Color(
                  0xFF3AB2FF), // Bisa juga menggunakan _currentGradient[0]
        ),
      ),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w500,
          color: isLogout ? Colors.red : Colors.black87,
        ),
      ),
      trailing:
          const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      onTap: onTap,
    ).animate().fadeIn(
        delay: (150 * 1).ms, duration: 300.ms); // Contoh animasi sederhana
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.menu, color: Colors.white, size: 28),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          AnimatedTextKit(
            animatedTexts: [
              TypewriterAnimatedText(
                'Profile',
                textStyle: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                speed: const Duration(milliseconds: 200),
              ),
            ],
            totalRepeatCount: 1,
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications,
                    color: Colors.white, size: 28),
                onPressed: () {
                  // Notification action
                },
              ),
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: const Text(
                    '3', // Contoh notifikasi
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Hero(
                tag:
                    'profile-photo', // Pastikan tag Hero unik jika digunakan di halaman lain
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    height: 120,
                    width: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          // ignore: deprecated_member_use
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                      image: photoBase64.isNotEmpty
                          ? DecorationImage(
                              image: MemoryImage(base64Decode(photoBase64)),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: photoBase64.isEmpty
                        ? Icon(Icons.person,
                            size: 60, color: _currentGradient[0])
                        : null,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _currentGradient[0],
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.camera_alt,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            username,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            division, // Menampilkan divisi
            style: TextStyle(
              fontSize: 16,
              // ignore: deprecated_member_use
              color: Colors.white.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 15),
        ],
      ),
    );
  }

  Widget _buildProfileBody() {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(top: 20),
        padding: const EdgeInsets.only(top: 30),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(30),
            topRight: Radius.circular(30),
          ),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Personal Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 20),
              _buildInfoCard(Icons.badge_outlined, 'Nik', nik),
              _buildInfoCard(Icons.person_outline, 'Username',
                  username), //Ikon disesuaikan
              _buildInfoCard(
                  Icons.email_outlined, 'Email', email), //Ikon disesuaikan
              _buildPasswordCard(),
              _buildInfoCard(Icons.phone_outlined, 'Mobile Number',
                  mobile), //Ikon disesuaikan
              _buildInfoCard(Icons.group_work_outlined, 'Division',
                  division), //Ikon disesuaikan
              const SizedBox(height: 30),
              Center(
                child: _buildActionButtons(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            // ignore: deprecated_member_use
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              // ignore: deprecated_member_use
              color: _currentGradient[0].withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _currentGradient[0]),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isNotEmpty ? value : '-', // Tampilkan strip jika kosong
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            // ignore: deprecated_member_use
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  // ignore: deprecated_member_use
                  color: _currentGradient[0].withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.lock_outline,
                    color: _currentGradient[0]), //Ikon disesuaikan
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Text(
                  'Password',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              IconButton(
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder:
                      (Widget child, Animation<double> animation) {
                    return RotationTransition(
                      turns: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    );
                  },
                  child: Icon(
                    isEditingPassword
                        ? Icons.close
                        : Icons.edit_outlined, //Ikon disesuaikan
                    key: ValueKey<bool>(isEditingPassword),
                    color: _currentGradient[0],
                  ),
                ),
                onPressed: () => setState(() {
                  isEditingPassword = !isEditingPassword;
                  if (!isEditingPassword) {
                    _oldPasswordController.clear();
                    _newPasswordController.clear();
                    passwordChanged = false;
                  }
                }),
              ),
            ],
          ),
          if (isEditingPassword) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _oldPasswordController,
              obscureText: true,
              decoration: InputDecoration(
                hintText: 'Current Password',
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: const Icon(Icons.vpn_key_outlined,
                    size: 20), //Ikon disesuaikan
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _newPasswordController,
              obscureText: true,
              onChanged: (v) =>
                  setState(() => passwordChanged = v.trim().isNotEmpty),
              decoration: InputDecoration(
                hintText: 'New Password (min. 8 characters)',
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: const Icon(Icons.lock_reset_outlined,
                    size: 20), //Ikon disesuaikan
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.only(
                  left: 56.0 +
                      16.0 -
                      16.0), // Penyesuaian padding agar align dengan teks label jika ikon memiliki padding
              child: Text(
                '••••••••••••',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        if (passwordChanged)
          ElevatedButton(
            onPressed: _changePassword,
            style: ElevatedButton.styleFrom(
              backgroundColor: _currentGradient[0],
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              elevation: 5,
              // ignore: deprecated_member_use
              shadowColor: _currentGradient[0].withOpacity(0.5),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.save_outlined), //Ikon disesuaikan
                SizedBox(width: 8),
                Text(
                  'Save Password',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: _deleteAccount,
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.red,
            side: const BorderSide(color: Colors.red),
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.delete_forever_outlined), //Ikon disesuaikan
              SizedBox(width: 8),
              Text(
                'Delete Account',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _changePassword() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // Validasi input
      if (_oldPasswordController.text.isEmpty ||
          _newPasswordController.text.isEmpty) {
        throw Exception('Please fill both password fields');
      }

      if (_newPasswordController.text.length < 8) {
        throw Exception('New password must be at least 8 characters');
      }

      // Re-autentikasi dengan password lama
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: _oldPasswordController.text.trim(),
      );
      await user.reauthenticateWithCredential(credential);

      // Update password baru
      await user.updatePassword(_newPasswordController.text.trim());

      // Reset state
      setState(() {
        isEditingPassword = false;
        passwordChanged = false;
        _oldPasswordController.clear();
        _newPasswordController.clear();
      });

      // Show success animation
      _showSuccessAnimation('Password successfully updated!');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(child: Text('Error: ${e.toString()}')),
            ],
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          margin: const EdgeInsets.all(12),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _deleteAccount() async {
    showDialog(
      context: context,
      builder: (ctx) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded,
                  color: Colors.red), //Ikon disesuaikan
              SizedBox(width: 10),
              Text('Delete Account?'),
            ],
          ),
          content: const Text(
            'Are you sure you want to delete your account? This action cannot be undone and all your data will be permanently lost.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              onPressed: () async {
                Navigator.pop(ctx);

                // Show loading
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => const Center(
                    child: CircularProgressIndicator(),
                  ),
                );

                final user = FirebaseAuth.instance.currentUser;
                if (user == null) return;

                try {
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(user.uid)
                      .delete();
                  await user.delete();

                  if (mounted) {
                    // mounted check sudah ada di kode asli bagian delete
                    Navigator.of(context).pop(); // Close loading dialog
                    Navigator.pushReplacementNamed(context, '/login');
                  }
                } catch (e) {
                  if (mounted) {
                    // mounted check sudah ada di kode asli bagian delete
                    Navigator.of(context).pop(); // Close loading dialog
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: ${e.toString()}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              child: const Text('Delete Permanently'),
            ),
          ],
        ),
      ),
    );
  }
}
