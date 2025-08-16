// ignore_for_file: deprecated_member_use

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';

class KoordinatorDashboard extends StatefulWidget {
  const KoordinatorDashboard({super.key});

  @override
  State<KoordinatorDashboard> createState() => _KoordinatorDashboardState();
}

class _KoordinatorDashboardState extends State<KoordinatorDashboard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isLoading = true;
  String _greeting = '';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();

    _setGreeting();

    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _setGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      _greeting = 'Good Morning';
    } else if (hour < 17) {
      _greeting = 'Good Afternoon';
    } else {
      _greeting = 'Good Evening';
    }
  }

  void _logout(BuildContext context) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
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
      drawer: _buildDrawer(),
      body: _isLoading ? _buildLoadingScreen() : _buildDashboard(),
    );
  }

  Widget _buildLoadingScreen() {
    return Container(
      color: const Color(0xFF3AB2FF),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.network(
              'https://lottie.host/aafc5722-0e09-4f0b-bcb0-1c8704c02c8b/ZiExaWL9zB.json',
              width: 220,
              height: 200,
            ),
            const SizedBox(height: 20),
            Text(
              'Loading Dashboard...',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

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
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(FirebaseAuth.instance.currentUser?.uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  String photoBase64 = '';
                  if (snapshot.hasData && snapshot.data != null) {
                    final data = snapshot.data!.data();
                    photoBase64 = data?['photoBase64'] ?? '';
                  }

                  return Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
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
                  );
                },
              ),
              const SizedBox(height: 20),
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(FirebaseAuth.instance.currentUser?.uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  String username = 'Koordinator';
                  String nik = '';

                  if (snapshot.hasData && snapshot.data != null) {
                    final data = snapshot.data!.data();
                    username = data?['username'] ?? 'Koordinator';
                    nik = data?['nik'] != null ? ' ${data!['nik']}' : '';
                  }

                  return Column(
                    children: [
                      Text(
                        username,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        nik,
                        style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  );
                },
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
                      _drawerTile(Icons.person, 'Profile', () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/halprofilekoor');
                      }),
                      _drawerTile(Icons.approval, 'Aproval Karyawan', () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/approvalkoor');
                      }),
                      _drawerTile(Icons.group, 'Kelola Akun', () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/kelolakaryawan');
                      }),
                      _drawerTile(Icons.directions_car, 'Cek Mobil', () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/halcekmobil');
                      }),
                      _drawerTile(Icons.map, 'Activity', () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/activity_koor');
                      }),
                      _drawerTile(Icons.history, 'History', () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/history_koor');
                      }),
                      _drawerTile(Icons.info_outline, 'Tentang Aplikasi', () {
                        Navigator.pop(context);
                        // Show about dialog
                        showAboutDialog(
                          context: context,
                          applicationName: 'Koordinator Dashboard',
                          applicationVersion: 'v1.2.0',
                          applicationIcon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3AB2FF).withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.dashboard,
                              color: Color(0xFF3AB2FF),
                              size: 24,
                            ),
                          ),
                          children: [
                            const SizedBox(height: 10),
                            Text(
                              'Aplikasi manajemen Koordinator untuk mengelola karyawan, mengecek mobil dan approval akun.',
                              style: GoogleFonts.poppins(fontSize: 14),
                            ),
                          ],
                        );
                      }),
                      const Divider(height: 40),
                      _drawerTile(Icons.logout, 'Keluar', () {
                        Navigator.pop(context);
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

  Widget _drawerTile(IconData icon, String title, VoidCallback onTap,
      {bool isLogout = false}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isLogout
              ? Colors.red.withOpacity(0.1)
              : const Color(0xFF3AB2FF).withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: isLogout ? Colors.red : const Color(0xFF3AB2FF),
        ),
      ),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w500,
          color: isLogout ? Colors.red : Colors.black87,
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      onTap: onTap,
    ).animate().fadeIn(delay: (150 * 1).ms, duration: 300.ms);
  }

  Widget _buildDashboard() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data!.data();
        final username = data?['username'] ?? '';
        final photoBase64 = data?['photoBase64'] ?? '';

        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF3AB2FF), Color(0xFF0090E9)],
              stops: [0.0, 0.8],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _buildAppBar(photoBase64, username),
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.only(top: 24),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF8F9FA),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(32),
                        topRight: Radius.circular(32),
                      ),
                    ),
                    child: Column(
                      children: [
                        _buildStatsCards(),
                        _buildMenuGrid(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAppBar(String photoBase64, String username) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.menu, color: Colors.white, size: 28),
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              ).animate().fadeIn(duration: 300.ms),
              Text(
                'Koordinator',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ).animate().fadeIn(delay: 200.ms, duration: 300.ms),
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/halprofilekoor'),
                child: Hero(
                  tag: 'profileImage',
                  child: Container(
                    height: 48,
                    width: 48,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 2),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      backgroundColor: Colors.white,
                      backgroundImage: photoBase64.isNotEmpty
                          ? MemoryImage(base64Decode(photoBase64.trim()))
                          : null,
                      child: photoBase64.isEmpty
                          ? const Icon(Icons.person, color: Color(0xFF3AB2FF))
                          : null,
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: 600.ms, duration: 300.ms),
            ],
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting,
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 16,
                  ),
                ).animate().fadeIn(delay: 400.ms, duration: 300.ms),
                Text(
                  username,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ).animate().fadeIn(delay: 500.ms, duration: 300.ms),
                const SizedBox(height: 8),
                Text(
                  DateFormat('EEEE, dd MMMM yyyy').format(DateTime.now()),
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                  ),
                ).animate().fadeIn(delay: 600.ms, duration: 300.ms),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCards() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 24, bottom: 16, left: 8),
            child: Text(
              'Statistik Anda',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
          SizedBox(
            height: 140,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                // Karyawan Aktif
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .where('approved', isEqualTo: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    int count = 0;
                    if (snapshot.hasData) {
                      count = snapshot.data!.docs.length;
                    }
                    return _statsCard(
                      'Akun Aktif',
                      count.toString(),
                      Icons.group,
                      const Color(0xFF4CAF50),
                      animate: true,
                    );
                  },
                ),
                // Persetujuan
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .where('approved', isEqualTo: false)
                      .snapshots(),
                  builder: (context, snapshot) {
                    int count = 0;
                    if (snapshot.hasData) {
                      count = snapshot.data!.docs.length;
                    }
                    return _statsCard(
                      'Persetujuan',
                      count.toString(),
                      Icons.approval,
                      const Color(0xFFFF9800),
                    );
                  },
                ),
                // Mobil Tersedia
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('data_mobil')
                      .where('kondisi', isEqualTo: 'tersedia')
                      .snapshots(),
                  builder: (context, snapshot) {
                    int count = 0;
                    if (snapshot.hasData) {
                      count = snapshot.data!.docs.length;
                    }
                    return _statsCard(
                      'Mobil Tersedia',
                      count.toString(),
                      Icons.directions_car,
                      const Color(0xFF2196F3),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statsCard(String title, String value, IconData icon, Color color,
      {bool animate = false}) {
    Widget card = Container(
      margin: const EdgeInsets.only(right: 16, bottom: 8, top: 8),
      width: 160,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );

    if (animate) {
      return card
          .animate()
          .fadeIn(delay: 800.ms, duration: 400.ms)
          .then()
          .shimmer(delay: 1200.ms, duration: 1800.ms);
    } else {
      return card.animate().fadeIn(delay: 800.ms, duration: 400.ms);
    }
  }

  Widget _buildMenuGrid() {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 16),
              child: Text(
                'Menu',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                childAspectRatio: 1.1,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                children: [
                  _menuTile(
                    context,
                    'Profile',
                    'Edit your profile, documents & preferences',
                    Icons.person,
                    const LinearGradient(
                      colors: [Color(0xFF4A6FFF), Color(0xFF0037DA)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    '/halprofilekoor',
                    delay: 900,
                  ),
                  // Approval Karyawan dengan badge dinamis
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .where('approved', isEqualTo: false)
                        .snapshots(),
                    builder: (context, snapshot) {
                      int pendingCount = 0;
                      if (snapshot.hasData) {
                        pendingCount = snapshot.data!.docs.length;
                      }
                      return _menuTile(
                        context,
                        'Approval Akun',
                        'Lihat dan setujui akun baru',
                        Icons.approval,
                        const LinearGradient(
                          colors: [
                            Color(0xFF19B99A),
                            Color.fromARGB(255, 31, 110, 87)
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        '/approvalkoor',
                        delay: 1000,
                        showBadge: true,
                        badgeCount: pendingCount, // Menggunakan jumlah dinamis
                      );
                    },
                  ),
                  _menuTile(
                    context,
                    'Kelola Akun',
                    'Lihat dan kelola akun',
                    Icons.group,
                    const LinearGradient(
                      colors: [
                        Color.fromARGB(255, 25, 94, 185),
                        Color.fromARGB(255, 109, 30, 236)
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    '/kelolakaryawan',
                    delay: 1100,
                  ),
                  _menuTile(
                    context,
                    'Cek Mobil',
                    'Lihat dan kelola mobil',
                    Icons.directions_car,
                    const LinearGradient(
                      colors: [
                        Color.fromARGB(255, 143, 134, 54),
                        Color.fromARGB(255, 243, 240, 33)
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    '/halcekmobil',
                    delay: 1200,
                  ),
                  _menuTile(
                    context,
                    'Activity',
                    'Lacak aktivitas berlangsung',
                    Icons.map,
                    const LinearGradient(
                      colors: [
                        Color(0xFFFF6B6B),
                        Color.fromARGB(255, 134, 13, 13)
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    '/activity_koor',
                    delay: 1300,
                  ),
                  _menuTile(
                    context,
                    'History',
                    'Tinjau perjalanan dan pendapatan',
                    Icons.history,
                    const LinearGradient(
                      colors: [Color(0xFFFFA06A), Color(0xFFFF6B6B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    '/history_koor',
                    delay: 1400,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuTile(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    Gradient gradient,
    String route, {
    int delay = 0,
    bool showBadge = false,
    int badgeCount = 0,
  }) {
    Widget tile = GestureDetector(
      onTap: () => Navigator.pushNamed(context, route),
      child: Container(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradient.colors.first.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -15,
              bottom: -15,
              child: Icon(
                icon,
                size: 100,
                color: Colors.white.withOpacity(0.2),
              ),
            ),
            if (showBadge && badgeCount > 0)
              Positioned(
                right: 16,
                top: 16,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badgeCount.toString(),
                    style: GoogleFonts.poppins(
                      color: gradient.colors.first,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: Colors.white, size: 32),
                  const Spacer(),
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 10,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return tile
        .animate()
        .fadeIn(delay: delay.ms, duration: 400.ms)
        .slideY(begin: 0.2, end: 0, delay: delay.ms, duration: 400.ms);
  }
}
