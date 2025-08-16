// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // Import for debugPrint and kDebugMode
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async'; // Import for TimeoutException

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  final _emailOrNikController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _emailOrNikController.dispose();
    _passwordController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!mounted) return; // Tambahkan check mounted sebelum setState
    setState(() => _isLoading = true);
    try {
      String input = _emailOrNikController.text.trim();
      String password = _passwordController.text.trim();

      // Validasi input kosong
      if (input.isEmpty || password.isEmpty) {
        throw FirebaseAuthException(
          code: 'empty-fields',
          message: 'Email/NIK dan password tidak boleh kosong',
        );
      }

      String email;
      // Jika input tidak mengandung '@', maka dianggap NIK.
      // NIK akan diubah menjadi uppercase untuk dicocokkan dengan data di Firestore.
      if (input.contains('@')) {
        email = input;
      } else {
        // Cari user berdasarkan NIK (pastikan NIK diubah ke uppercase)
        try {
          if (kDebugMode) {
            debugPrint('Mencari NIK di Firestore: ${input.toUpperCase()}');
          }
          final querySnapshot = await FirebaseFirestore.instance
              .collection('users')
              .where('nik',
                  isEqualTo: input.toUpperCase()) // NIK diubah ke uppercase
              .limit(1)
              .get()
              .timeout(const Duration(
                  seconds: 15)); // Timeout untuk operasi Firestore read

          if (querySnapshot.docs.isEmpty) {
            if (kDebugMode) debugPrint('NIK tidak ditemukan di Firestore.');
            throw FirebaseAuthException(
              code: 'user-not-found',
              message: 'NIK tidak ditemukan',
            );
          }

          final userData = querySnapshot.docs.first.data();
          email = userData['email'] ?? '';
          if (kDebugMode) debugPrint('Email ditemukan untuk NIK: $email');

          if (email.isEmpty) {
            if (kDebugMode) debugPrint('Data email kosong untuk NIK.');
            throw FirebaseAuthException(
              code: 'invalid-user-data',
              message: 'Data pengguna tidak valid (email kosong)',
            );
          }
        } on TimeoutException {
          if (kDebugMode) debugPrint('Timeout saat mencari NIK di Firestore.');
          throw FirebaseAuthException(
            code: 'firestore-timeout',
            message:
                'Pencarian NIK timeout. Periksa koneksi internet atau indeks database Anda.',
          );
        } on FirebaseException catch (e) {
          if (kDebugMode) {
            debugPrint(
                'Kesalahan Firestore saat mencari NIK: ${e.code} - ${e.message}');
          }
          if (e.code == 'permission-denied') {
            throw FirebaseAuthException(
              code: 'permission-denied',
              message:
                  'Tidak memiliki izin untuk mencari NIK. Periksa aturan keamanan database Anda.',
            );
          }
          rethrow; // Melemparkan ulang error Firebase lainnya
        } catch (e) {
          if (kDebugMode) debugPrint('Kesalahan umum saat mencari NIK: $e');
          rethrow; // Melemparkan ulang error umum
        }
      }

      // Login dengan email dan password
      if (kDebugMode) debugPrint('Mencoba login dengan email: $email');
      final userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password)
          .timeout(const Duration(seconds: 15)); // Timeout untuk operasi Auth

      final user = userCredential.user;
      if (user == null) {
        if (kDebugMode) debugPrint('User null setelah login.');
        throw FirebaseAuthException(
          code: 'login-failed',
          message: 'Login gagal, silakan coba lagi',
        );
      }
      if (kDebugMode) debugPrint('Login berhasil untuk UID: ${user.uid}');

      // Ambil data user dari Firestore
      DocumentSnapshot doc;
      try {
        if (kDebugMode) {
          debugPrint(
              'Mengambil data pengguna dari Firestore untuk UID: ${user.uid}');
        }
        doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get()
            .timeout(const Duration(
                seconds: 15)); // Timeout untuk operasi Firestore read
      } on TimeoutException {
        if (kDebugMode) {
          debugPrint('Timeout saat mengambil data pengguna dari Firestore.');
        }
        throw FirebaseAuthException(
          code: 'firestore-timeout',
          message:
              'Pengambilan data pengguna timeout. Periksa koneksi internet atau indeks database Anda.',
        );
      } on FirebaseException catch (e) {
        if (kDebugMode) {
          debugPrint(
              'Kesalahan Firestore saat mengambil data pengguna: ${e.code} - ${e.message}');
        }
        if (e.code == 'permission-denied') {
          await FirebaseAuth.instance.signOut();
          throw FirebaseAuthException(
            code: 'permission-denied',
            message:
                'Tidak memiliki izin untuk mengakses profil. Silakan hubungi administrator atau periksa aturan keamanan database Anda.',
          );
        }
        rethrow;
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Kesalahan umum saat mengambil data pengguna: $e');
        }
        rethrow;
      }

      if (!doc.exists) {
        if (kDebugMode) {
          debugPrint('Dokumen pengguna tidak ditemukan di Firestore.');
        }
        await FirebaseAuth.instance.signOut();
        throw FirebaseAuthException(
          code: 'user-data-not-found',
          message: 'Data pengguna tidak ditemukan',
        );
      }

      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) {
        if (kDebugMode) debugPrint('Data pengguna null atau tidak valid.');
        await FirebaseAuth.instance.signOut();
        throw FirebaseAuthException(
          code: 'invalid-user-data',
          message: 'Data pengguna tidak valid',
        );
      }

      final role = data['division'] ?? '';
      final approved = data['approved'] == true;
      if (kDebugMode) {
        debugPrint('Divisi pengguna: $role, Disetujui: $approved');
      }

      // === START PERUBAHAN LOGIKA APPROVAL ===
      // Cek apakah akun disetujui
      if (!approved) {
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Akun anda belum disetujui oleh Koordinator'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
        return;
      }
      // === AKHIR PERUBAHAN LOGIKA APPROVAL ===

      // Navigasi berdasarkan role
      if (!mounted) return;

      if (role == 'Koordinator') {
        Navigator.pushReplacementNamed(context, '/koordinator');
      } else if (role == 'Operator') {
        Navigator.pushReplacementNamed(context, '/operator');
      } else if (role == 'Driver') {
        Navigator.pushReplacementNamed(context, '/driver');
      } else {
        if (kDebugMode) debugPrint('Divisi tidak dikenali: $role');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Divisi tidak dikenali')),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String errorMessage;

      switch (e.code) {
        case 'user-not-found':
          errorMessage =
              'Akun belum terdaftar. Silakan buat akun terlebih dahulu.';
          break;
        case 'wrong-password':
          errorMessage = 'Password salah. Silakan coba lagi.';
          break;
        case 'invalid-email':
          errorMessage = 'Format email tidak valid.';
          break;
        case 'empty-fields':
        case 'permission-denied':
        case 'user-data-not-found':
        case 'invalid-user-data':
        case 'login-failed':
        case 'firestore-timeout': // Handle custom timeout code
          errorMessage = e.message ?? 'Terjadi kesalahan saat login';
          break;
        case 'too-many-requests':
          errorMessage =
              'Terlalu banyak percobaan login. Silakan coba lagi nanti.';
          break;
        case 'network-request-failed':
          errorMessage = 'Koneksi internet bermasalah. Silakan coba lagi.';
          break;
        default:
          errorMessage = e.message ?? 'Terjadi kesalahan saat login';
      }

      // Log error untuk debugging
      if (kDebugMode) {
        debugPrint('Login error: ${e.code} - $errorMessage');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      // Log error untuk debugging
      if (kDebugMode) {
        debugPrint('Login unexpected error: $e');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan: ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      // Tambahkan resizeToAvoidBottomInset untuk mengatasi masalah overflow
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF1565C0),
                  Color(0xFF1976D2),
                ],
              ),
            ),
          ),

          // Wave pattern
          Positioned(
            top: 0,
            child: SizedBox(
              width: size.width,
              height: size.height * 0.4,
              child: CustomPaint(
                painter: WavePainter(),
              ),
            ),
          ),

          // Ganti SingleChildScrollView dengan LayoutBuilder untuk lebih baik menangani overflow
          LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: SafeArea(
                    child: Column(
                      children: [
                        // Top section with logo and title - kurangi sedikit tinggi
                        FadeTransition(
                          opacity: _fadeAnimation,
                          child: Container(
                            height: size.height * 0.25, // Kurangi dari 0.3
                            width: double.infinity,
                            padding: const EdgeInsets.only(
                                top: 20), // Kurangi padding
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(
                                      12), // Kurangi padding
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.9),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.1),
                                        blurRadius: 20,
                                        spreadRadius: 5,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.directions_car_rounded,
                                    size: 50, // Kurangi dari 60
                                    color: Color(0xFF1565C0),
                                  ),
                                ),
                                const SizedBox(height: 15), // Kurangi space
                                Text(
                                  'SIPEKAN MOBIL',
                                  style: GoogleFonts.poppins(
                                    fontSize: 20, // Kurangi dari 24
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                Text(
                                  'Sistem Pengecekan Ketersediaan Mobil',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13, // Kurangi dari 14
                                    color: Colors.white.withOpacity(0.9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Login card - gunakan IntrinsicHeight untuk menyesuaikan tinggi sesuai konten
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(30),
                              topRight: Radius.circular(30),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 10,
                                spreadRadius: 5,
                                offset: const Offset(0, -5),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.fromLTRB(
                              30, 35, 30, 45), // Atur padding bawah
                          child: Column(
                            mainAxisSize:
                                MainAxisSize.min, // Gunakan MainAxisSize.min
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Selamat Datang',
                                style: GoogleFonts.poppins(
                                  fontSize: 26, // Kurangi dari 28
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF1565C0),
                                ),
                              ),
                              Text(
                                'Masuk untuk melanjutkan',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 25), // Kurangi dari 30

                              // Email or NIK field
                              Text(
                                'Email atau NIK',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF424242),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      // Perbaikan: Mengganti BoxBoxShadow menjadi BoxShadow
                                      color: Colors.grey.withOpacity(0.1),
                                      blurRadius: 10,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: TextField(
                                  controller: _emailOrNikController,
                                  textCapitalization: TextCapitalization
                                      .characters, // Tetap uppercase
                                  style: GoogleFonts.poppins(),
                                  decoration: InputDecoration(
                                    hintText: 'Masukkan email atau NIK',
                                    hintStyle:
                                        GoogleFonts.poppins(color: Colors.grey),
                                    prefixIcon: const Icon(Icons.person_outline,
                                        color: Color(0xFF1565C0)),
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                        vertical: 15),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Password field
                              Text(
                                'Password',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF424242),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.grey.withOpacity(0.1),
                                      blurRadius: 10,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: TextField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  style: GoogleFonts.poppins(),
                                  decoration: InputDecoration(
                                    hintText: 'Masukkan password',
                                    hintStyle:
                                        GoogleFonts.poppins(color: Colors.grey),
                                    prefixIcon: const Icon(Icons.lock_outline,
                                        color: Color(0xFF1565C0)),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_off
                                            : Icons.visibility,
                                        color: Colors.grey,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        });
                                      },
                                    ),
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                        vertical: 15),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 25),

                              // Login button
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF1565C0),
                                    foregroundColor: Colors.white,
                                    elevation: 5,
                                    shadowColor: const Color(0xFF1565C0)
                                        .withOpacity(0.5),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                  ),
                                  onPressed: _isLoading ? null : _login,
                                  child: _isLoading
                                      ? const SizedBox(
                                          height: 25,
                                          width: 25,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 3,
                                          ),
                                        )
                                      : Text(
                                          'MASUK',
                                          style: GoogleFonts.poppins(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                                ),
                              ),

                              // Sign up section
                              const SizedBox(height: 20),
                              Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'BELUM PUNYA AKUN?',
                                      style: GoogleFonts.poppins(
                                        color: Colors.grey[700],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        if (mounted) {
                                          Navigator.pushNamed(
                                              context, '/signup');
                                        }
                                      },
                                      child: Text(
                                        'DAFTAR SEKARANG',
                                        style: GoogleFonts.poppins(
                                          color: const Color(0xFF1565C0),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Tambahkan padding ekstra untuk keyboard
                              SizedBox(
                                  height:
                                      MediaQuery.of(context).viewInsets.bottom >
                                              0
                                          ? 200
                                          : 0),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// Wave painter untuk background efek gelombang
class WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    var paint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.fill;

    var path = Path()
      ..moveTo(0, size.height * 0.7)
      ..quadraticBezierTo(size.width * 0.25, size.height * 0.5,
          size.width * 0.5, size.height * 0.6)
      ..quadraticBezierTo(
          size.width * 0.75, size.height * 0.7, size.width, size.height * 0.5)
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();

    canvas.drawPath(path, paint);

    paint.color = Colors.white.withOpacity(0.05);
    path = Path()
      ..moveTo(0, size.height * 0.8)
      ..quadraticBezierTo(size.width * 0.25, size.height * 0.6,
          size.width * 0.5, size.height * 0.8)
      ..quadraticBezierTo(
          size.width * 0.75, size.height, size.width, size.height * 0.6)
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
