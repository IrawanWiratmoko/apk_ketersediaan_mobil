import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:developer' as developer;
import 'dart:async'; // Import for TimeoutException
import 'package:flutter/services.dart'; // Import untuk InputFormatter

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _mobileController = TextEditingController();
  final _nikController = TextEditingController();
  String? _selectedDivision;
  bool _isLoading = false;
  bool _obscurePassword = true;

  // Animation controllers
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
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _mobileController.dispose();
    _nikController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _log(String message, {String? name}) {
    developer.log(message, name: name ?? 'SignUpPage');
  }

  Future<void> _register() async {
    // Debug: Log all input information
    _log('=== DEBUG REGISTRATION ===');
    _log('Form valid: ${_formKey.currentState?.validate()}');
    _log('Username: ${_usernameController.text.trim()}');
    _log('Email: ${_emailController.text.trim()}');
    _log('Password length: ${_passwordController.text.length}');
    _log('Mobile: ${_mobileController.text.trim()}');
    _log('NIK: ${_nikController.text.trim()}');
    _log('Division: $_selectedDivision');

    if (!_formKey.currentState!.validate()) {
      _log('Form validation failed');
      return;
    }

    if (_selectedDivision == null) {
      _log('Division not selected');
      _showSnackBar('Harap pilih divisi', Colors.red);
      return;
    }

    // === START: Validasi Sinkronisasi NIK dan Divisi ===
    final nik = _nikController.text.trim().toUpperCase();
    final division = _selectedDivision!;

    bool isNikAndDivisionValid = false;
    String errorMessage =
        'NIK dan Divisi tidak sesuai. Periksa kembali data Anda.';

    // Logika untuk mencocokkan awalan NIK dengan Divisi
    if (nik.startsWith('BESD') && division == 'Driver') {
      isNikAndDivisionValid = true;
    } else if (nik.startsWith('BESP') && division == 'Operator') {
      isNikAndDivisionValid = true;
    } else if (nik.startsWith('BESK') && division == 'Koordinator') {
      isNikAndDivisionValid = true;
    } else {
      // Memberikan pesan error yang lebih spesifik jika tidak cocok
      if (nik.startsWith('BESD')) {
        errorMessage = 'NIK dengan awalan BESD hanya untuk divisi Driver.';
      } else if (nik.startsWith('BESP')) {
        errorMessage = 'NIK dengan awalan BESP hanya untuk divisi Operator.';
      } else if (nik.startsWith('BESK')) {
        errorMessage = 'NIK dengan awalan BESK hanya untuk divisi Koordinator.';
      }
    }

    if (!isNikAndDivisionValid) {
      _log('NIK and Division mismatch. NIK: $nik, Division: $division');
      _showSnackBar(errorMessage, Colors.red);
      return; // Menghentikan proses registrasi
    }
    // === END: Validasi Sinkronisasi NIK dan Divisi ===

    setState(() => _isLoading = true);

    User? createdUser;
    String?
        masterDocIdToUpdate; // Variabel untuk menyimpan ID dokumen master yang akan diperbarui
    bool shouldBeApproved = false; // Inisialisasi status persetujuan default

    try {
      _log('Starting registration process...');

      // === START PERUBAHAN LOGIKA VALIDASI MASTER DATA KOORDINATOR (CASE-INSENSITIVE) ===
      if (_selectedDivision == 'Koordinator') {
        _log(
            'Validating Koordinator against master data (case-insensitive for username/email)...');
        final enteredNik = _nikController.text.trim().toUpperCase();
        final enteredUsername = _usernameController.text.trim();
        final enteredEmail = _emailController.text.trim();

        try {
          // Step 1: Cari dokumen di Firestore yang cocok dengan NIK dan divisi
          // NIK diasumsikan konsisten (misal: selalu uppercase) di master data.
          final querySnapshot = await FirebaseFirestore.instance
              .collection('users')
              .where('division', isEqualTo: 'Koordinator')
              .where('nik', isEqualTo: enteredNik)
              .get()
              .timeout(const Duration(seconds: 15));

          if (querySnapshot.docs.isNotEmpty) {
            DocumentSnapshot? matchedMasterDoc;

            // Step 2: Iterasi hasil untuk mencari kecocokan username dan email secara case-insensitive
            for (var doc in querySnapshot.docs) {
              final masterUsername =
                  // ignore: unnecessary_type_check
                  doc.data() is Map ? (doc.data() as Map)['username'] : null;
              final masterEmail =
                  // ignore: unnecessary_type_check
                  doc.data() is Map ? (doc.data() as Map)['email'] : null;

              // Lakukan perbandingan case-insensitive di sisi klien (Dart)
              if (masterUsername != null &&
                  masterEmail != null &&
                  (masterUsername as String).toLowerCase() ==
                      enteredUsername.toLowerCase() &&
                  (masterEmail as String).toLowerCase() ==
                      enteredEmail.toLowerCase()) {
                // Pastikan dokumen master belum terhubung dengan akun Firebase Auth
                if (doc.data().containsKey('firebaseAuthUid') &&
                    doc.data()['firebaseAuthUid'] != null) {
                  _log(
                      'Master data for this Koordinator is already linked to an existing Firebase Auth account.');
                  _showSnackBar(
                      'Data Koordinator ini sudah terdaftar. Silakan login atau hubungi administrator.',
                      Colors.red);
                  setState(() => _isLoading = false);
                  return; // Hentikan registrasi
                }

                matchedMasterDoc = doc;
                break; // Ditemukan kecocokan, keluar dari loop
              }
            }

            if (matchedMasterDoc != null) {
              _log(
                  'Koordinator data matched with master data. Preparing to update existing document.');
              masterDocIdToUpdate =
                  matchedMasterDoc.id; // Simpan ID dokumen master
              shouldBeApproved = true; // Langsung disetujui jika cocok
            } else {
              _log(
                  'Koordinator data (username/email) NOT matched with master data after NIK match.');
              _showSnackBar(
                  'Data Koordinator tidak cocok dengan master data. Harap periksa Nama Lengkap dan Email Anda.',
                  Colors.red);
              setState(() => _isLoading = false);
              return; // Hentikan registrasi
            }
          } else {
            _log('Koordinator NIK NOT found in master data.');
            _showSnackBar(
                'NIK Koordinator tidak ditemukan di master data. Harap periksa NIK Anda.',
                Colors.red);
            setState(() => _isLoading = false);
            return; // Hentikan registrasi
          }
        } on TimeoutException {
          _log(
              'Timeout checking master data for Koordinator. This might indicate a missing index or permission issue.',
              name: 'Firestore');
          throw Exception(
              'Gagal memeriksa master data Koordinator: Timeout. Periksa koneksi internet atau indeks database Anda.');
        } on FirebaseException catch (e) {
          _log(
              'Firebase error checking master data for Koordinator: ${e.code} - ${e.message}',
              name: 'Firestore');
          throw Exception(
              'Gagal memeriksa master data Koordinator: ${e.message}.');
        } catch (e) {
          _log('Unexpected error checking master data for Koordinator: $e',
              name: 'Firestore');
          rethrow;
        }
      } else {
        // Untuk divisi Operator dan Driver, mereka selalu membutuhkan persetujuan awal
        _log('User is not Koordinator. Requires approval.');
        shouldBeApproved = false;
      }
      // === AKHIR PERUBAHAN LOGIKA VALIDASI MASTER DATA KOORDINATOR (CASE-INSENSITIVE) ===

      // Buat pengguna Firebase Auth
      _log('Creating Firebase Auth user...');
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          )
          .timeout(const Duration(seconds: 15)); // Timeout for Auth creation

      createdUser = credential.user;
      _log('User created with UID: ${createdUser?.uid}');

      if (createdUser == null) {
        throw Exception('Gagal membuat akun. User null.');
      }

      // Siapkan data pengguna untuk disimpan/diperbarui di Firestore
      final userDataToStore = {
        'username': _usernameController.text.trim(),
        'email': _emailController.text.trim(),
        'mobile': _mobileController.text.trim(),
        'division': _selectedDivision!,
        'nik': _nikController.text
            .trim()
            .toUpperCase(), // Simpan NIK dalam format uppercase
        'approved':
            shouldBeApproved, // Menggunakan logika persetujuan yang baru
        'createdAt': FieldValue.serverTimestamp(),
        'firebaseAuthUid': createdUser.uid, // Simpan UID dari Firebase Auth
      };

      _log('Saving/Updating user data to Firestore...');
      _log('User data: $userDataToStore');

      // === START PERUBAHAN LOGIKA PENYIMPANAN KE FIRESTORE ===
      try {
        if (masterDocIdToUpdate != null) {
          // Jika ini Koordinator dan master data ditemukan, perbarui dokumen master yang sudah ada
          await FirebaseFirestore.instance
              .collection('users')
              .doc(masterDocIdToUpdate)
              .update(
                  userDataToStore) // Gunakan update untuk menambahkan/mengubah field
              .timeout(const Duration(seconds: 15));
          _log('Master Koordinator data updated successfully');
        } else {
          // Untuk Driver/Operator, atau Koordinator jika tidak ada master data (meskipun seharusnya sudah di-handle di atas)
          // Buat dokumen baru dengan UID dari Firebase Auth sebagai ID dokumen
          await FirebaseFirestore.instance
              .collection('users')
              .doc(createdUser.uid)
              .set(userDataToStore)
              .timeout(const Duration(seconds: 15));
          _log('New user data saved successfully');
        }
      } on TimeoutException {
        _log(
            'Failed to save/update user data: TimeoutException after 0:00:15.000000: Future not completed',
            name: 'Firestore');
        throw Exception(
            'Gagal menyimpan data ke database: Timeout. Periksa koneksi internet atau aturan keamanan database Anda.');
      } catch (e) {
        _log('Failed to save/update user data: $e');
        throw Exception('Gagal menyimpan data ke database: ${e.toString()}');
      }
      // === AKHIR PERUBAHAN LOGIKA PENYIMPANAN KE FIRESTORE ===

      // Perbarui nama tampilan pengguna di Firebase Auth (opsional)
      try {
        await createdUser.updateDisplayName(_usernameController.text.trim());
        _log('Display name updated successfully');
      } catch (e) {
        _log('Failed to update display name: $e');
        // Ini tidak kritis, jadi lanjutkan saja
      }

      if (!mounted) return;

      _log('Registration completed successfully');
      String snackBarMessage;
      if (shouldBeApproved) {
        snackBarMessage = 'Akun berhasil dibuat! Anda dapat langsung login.';
      } else {
        snackBarMessage =
            'Akun berhasil dibuat! Silakan tunggu persetujuan dari Koordinator.';
      }
      _showSnackBar(snackBarMessage, Colors.green);

      // Tunggu sebentar sebelum mengarahkan ke halaman login
      await Future.delayed(const Duration(seconds: 2));

      if (mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
    } catch (e) {
      _log('Registration error: $e');

      // Jika terjadi kesalahan setelah pengguna dibuat di Auth, hapus pengguna dari Auth
      // Kecuali jika ini adalah Koordinator yang berhasil mencocokkan master data
      // Dalam kasus ini, kita tidak ingin menghapus master data, hanya akun Auth yang baru dibuat
      if (createdUser != null) {
        try {
          _log('Deleting created user due to error...');
          await createdUser.delete();
          _log('User deleted from Auth');
        } catch (deleteError) {
          _log('Failed to delete user from Auth: $deleteError');
        }
      }

      if (!mounted) return;

      String message;
      if (e is FirebaseAuthException) {
        switch (e.code) {
          case 'email-already-in-use':
            message = 'Email sudah digunakan oleh akun lain';
            break;
          case 'invalid-email':
            message = 'Format email tidak valid';
            break;
          case 'weak-password':
            message = 'Password terlalu lemah. Gunakan minimal 8 karakter';
            break;
          case 'network-request-failed':
            message = 'Tidak ada koneksi internet. Periksa koneksi Anda';
            break;
          case 'too-many-requests':
            message = 'Terlalu banyak percobaan. Silakan coba lagi nanti';
            break;
          default:
            message = 'Kesalahan autentikasi: ${e.message}';
        }
      } else if (e is FirebaseException) {
        switch (e.code) {
          case 'permission-denied':
            message =
                'Tidak memiliki izin untuk menyimpan data. Hubungi administrator';
            break;
          case 'unavailable':
            message = 'Layanan tidak tersedia. Silakan coba lagi';
            break;
          default:
            message = 'Kesalahan database: ${e.message}';
        }
      } else if (e is TimeoutException) {
        // Specific catch for TimeoutException
        message =
            'Operasi memakan waktu terlalu lama. Periksa koneksi internet atau konfigurasi Firebase Anda.';
      } else {
        message = e.toString().replaceAll('Exception: ', '');
      }

      _showSnackBar(message, Colors.red);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSnackBar(String message, Color backgroundColor) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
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

          // Main content
          LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: SafeArea(
                    child: Column(
                      children: [
                        // Top section with icon
                        FadeTransition(
                          opacity: _fadeAnimation,
                          child: Container(
                            height: size.height * 0.22,
                            width: double.infinity,
                            padding: const EdgeInsets.only(top: 20),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Hero(
                                  tag: 'app_logo',
                                  child: Container(
                                    padding: const EdgeInsets.all(15),
                                    decoration: BoxDecoration(
                                      // ignore: deprecated_member_use
                                      color: Colors.white.withOpacity(0.9),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          // ignore: deprecated_member_use
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 20,
                                          spreadRadius: 5,
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.person_add_alt_1_rounded,
                                      size: 50,
                                      color: Color(0xFF1565C0),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 15),
                                Text(
                                  'DAFTAR AKUN',
                                  style: GoogleFonts.poppins(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Sign up form card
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
                                // ignore: deprecated_member_use
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 10,
                                spreadRadius: 2,
                                offset: const Offset(0, -5),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.fromLTRB(25, 30, 25, 20),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Buat Akun Baru',
                                  style: GoogleFonts.poppins(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF1565C0),
                                  ),
                                ),
                                Text(
                                  'Isi data diri Anda dengan lengkap',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 25),

                                // Form fields with animated container
                                _buildInputField(
                                  label: 'NIK',
                                  controller: _nikController,
                                  icon: Icons.badge_outlined,
                                  type: TextInputType
                                      .text, // Ubah ke text untuk menerima huruf
                                  hint: 'Masukkan nik ',
                                ),

                                _buildInputField(
                                  label: 'Nama Lengkap',
                                  controller: _usernameController,
                                  icon: Icons.person_outline,
                                  hint: 'Masukkan nama lengkap',
                                ),

                                _buildInputField(
                                  label: 'Email',
                                  controller: _emailController,
                                  icon: Icons.email_outlined,
                                  type: TextInputType.emailAddress,
                                  hint: 'Masukkan alamat email',
                                ),

                                _buildPasswordField(),

                                _buildInputField(
                                  label: 'Nomor HP',
                                  controller: _mobileController,
                                  icon: Icons.phone_android_outlined,
                                  type: TextInputType.phone,
                                  hint: 'Masukkan nomor handphone',
                                ),

                                _buildDivisionDropdown(),

                                const SizedBox(height: 30),

                                // Sign up button
                                SizedBox(
                                  width: double.infinity,
                                  height: 50,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF1565C0),
                                      foregroundColor: Colors.white,
                                      elevation: 5,
                                      shadowColor: const Color(0xFF1565C0)
                                          // ignore: deprecated_member_use
                                          .withOpacity(0.5),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                    ),
                                    onPressed: _isLoading ? null : _register,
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
                                            'DAFTAR SEKARANG',
                                            style: GoogleFonts.poppins(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 1.2,
                                            ),
                                          ),
                                  ),
                                ),

                                const SizedBox(height: 20),

                                // Login option
                                Center(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Sudah punya akun?',
                                        style: GoogleFonts.poppins(
                                            color: Colors.grey[700]),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pushReplacementNamed(
                                                context, '/login'),
                                        child: Text(
                                          'MASUK',
                                          style: GoogleFonts.poppins(
                                            color: const Color(0xFF1565C0),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Extra space for keyboard
                                SizedBox(
                                    height: MediaQuery.of(context)
                                                .viewInsets
                                                .bottom >
                                            0
                                        ? 200
                                        : 0),
                              ],
                            ),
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

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType type = TextInputType.text,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF424242),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                // ignore: deprecated_member_use
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            keyboardType: type,
            // === PERUBAHAN: Tambahkan input formatter untuk Nomor HP ===
            inputFormatters: label == 'Nomor HP'
                ? [FilteringTextInputFormatter.digitsOnly]
                : [],
            // Membuat NIK menjadi uppercase secara otomatis
            textCapitalization: label == 'NIK'
                ? TextCapitalization.characters
                : TextCapitalization.none,
            style: GoogleFonts.poppins(),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.poppins(color: Colors.grey),
              prefixIcon: Icon(icon, color: const Color(0xFF1565C0)),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 15),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Harap isi $label';
              }
              // === START: Validator NIK ===
              if (label == 'NIK') {
                final nik = value.trim().toUpperCase();
                if (nik.length != 8) {
                  return 'NIK harus 8 digit';
                }
                if (!nik.startsWith('BESD') &&
                    !nik.startsWith('BESP') &&
                    !nik.startsWith('BESK')) {
                  return 'Format NIK tidak valid (awalan BESD/BESP/BESK)';
                }
              }
              // === END: Validator NIK ===
              if (label == 'Email' &&
                  !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                      .hasMatch(value.trim())) {
                return 'Format email tidak valid';
              }
              // === PERUBAHAN: Tambahkan validasi untuk Nomor HP ===
              if (label == 'Nomor HP') {
                if (!RegExp(r'^[0-9]+$').hasMatch(value.trim())) {
                  return 'Nomor HP hanya boleh berisi angka';
                }
                if (value.trim().length < 12) {
                  return 'Nomor HP minimal 12 digit';
                }
              }
              return null;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                // ignore: deprecated_member_use
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
          ),
          child: TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            style: GoogleFonts.poppins(),
            decoration: InputDecoration(
              hintText: 'Masukkan password min. 8 karakter',
              hintStyle: GoogleFonts.poppins(color: Colors.grey),
              prefixIcon:
                  const Icon(Icons.lock_outline, color: Color(0xFF1565C0)),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  color: Colors.grey,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 15),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) return 'Harap isi password';
              if (value.length < 8) {
                return 'Password minimal 8 karakter';
              }
              return null;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDivisionDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Divisi',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF424242),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                // ignore: deprecated_member_use
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
          ),
          child: DropdownButtonFormField<String>(
            initialValue: _selectedDivision,
            items: [
              DropdownMenuItem(
                  value: 'Driver',
                  child: Text('Driver', style: GoogleFonts.poppins())),
              DropdownMenuItem(
                  value: 'Operator',
                  child: Text('Operator', style: GoogleFonts.poppins())),
              DropdownMenuItem(
                  value: 'Koordinator',
                  child: Text('Koordinator', style: GoogleFonts.poppins())),
            ],
            onChanged: (value) => setState(() => _selectedDivision = value),
            validator: (value) => value == null ? 'Harap pilih divisi' : null,
            decoration: InputDecoration(
              hintText: 'Pilih Divisi',
              hintStyle: GoogleFonts.poppins(color: Colors.grey),
              prefixIcon:
                  const Icon(Icons.work_outline, color: Color(0xFF1565C0)),
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 5, horizontal: 15),
            ),
            icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF1565C0)),
            isExpanded: true,
          ),
        ),
      ],
    );
  }
}

// Wave painter for background wave effect
class WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    var paint = Paint()
      // ignore: deprecated_member_use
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

    // ignore: deprecated_member_use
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
