// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Import Firebase Auth
import 'dart:io';
import 'dart:convert';
import 'package:excel/excel.dart' as excel;
import 'package:lottie/lottie.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:open_file/open_file.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

// CustomExportButton should be a top-level class, defined outside _KelolaKaryawanPageState
class CustomExportButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String text;
  final IconData icon;
  final Color backgroundColor;
  final Color textColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double elevation;

  const CustomExportButton({
    super.key,
    required this.onPressed,
    this.text = 'Export Data',
    this.icon = Icons.file_download,
    this.backgroundColor = const Color(0xFFFFB800), // Orange/Yellow color
    this.textColor = Colors.white,
    this.borderRadius = 20.0, // Adjusted borderRadius
    this.padding = const EdgeInsets.symmetric(
        horizontal: 16, vertical: 10), // Adjusted padding
    this.elevation = 2.0, // Adjusted elevation
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            // ignore: duplicate_ignore
            // ignore: deprecated_member_use
            color: backgroundColor.withOpacity(0.25), // Adjusted opacity
            blurRadius: 6, // Adjusted blurRadius
            offset: const Offset(0, 3), // Adjusted offset
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(
          icon,
          color: textColor,
          size: 18, // Adjusted icon size
        ),
        label: Text(
          text,
          style: TextStyle(
            color: textColor,
            fontSize: 13, // Adjusted font size
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: textColor,
          elevation: elevation,
          padding: padding,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          minimumSize: const Size(100, 40), // Adjusted minimumSize
        ),
      ),
    );
  }
}

class KelolaKaryawanPage extends StatefulWidget {
  const KelolaKaryawanPage({super.key});

  @override
  State<KelolaKaryawanPage> createState() => _KelolaKaryawanPageState();
}

class _KelolaKaryawanPageState extends State<KelolaKaryawanPage>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _isLoading = true;
  String _searchQuery = '';

  // Controllers for edit form
  final _editFormKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _nikController = TextEditingController();
  String _selectedDivision = 'Koordinator'; // Default division

  // Stream subscription untuk mendengarkan perubahan autentikasi
  late Stream<User?> _authStateChangesSubscription;

  final List<String> _divisions = ['Koordinator', 'Operator', 'Driver'];

  final List<Map<String, dynamic>> _tabs = [
    {'name': 'All', 'icon': Icons.groups},
    {'name': 'Koordinator', 'icon': Icons.supervisor_account},
    {'name': 'Operator', 'icon': Icons.engineering},
    {'name': 'Driver', 'icon': Icons.local_shipping},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _animationController.forward();

    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });

    // ================== PERUBAHAN BARU DI SINI ==================
    // Inisialisasi listener perubahan status autentikasi
    _authStateChangesSubscription = FirebaseAuth.instance.authStateChanges();
    _authStateChangesSubscription.listen((User? user) {
      if (user == null) {
        // Pengguna sudah keluar atau akunnya dihapus
        if (mounted) {
          Navigator.of(context)
              .pushNamedAndRemoveUntil('/login', (route) => false);
        }
      }
    });
    // ===========================================================
  }

  @override
  void dispose() {
    _tabController.dispose();
    _animationController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _nikController.dispose();
    super.dispose();
  }

  void _updateSearchQuery(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
    });
  }

  void _showLoadingDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  valueColor:
                      AlwaysStoppedAnimation<Color>(Colors.blue.shade600),
                ),
                const SizedBox(width: 20),
                Text(
                  "Memproses...",
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Fungsi untuk menampilkan SnackBar
  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              color == Colors.green
                  ? Icons.check_circle
                  : color == Colors.orange
                      ? Icons.warning
                      : Icons.error,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              // Pastikan Expanded membungkus Text untuk menangani overflow
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow
                    .ellipsis, // Tambahkan ini untuk penanganan teks panjang
                maxLines: 2, // Batasi jumlah baris jika perlu
              ),
            ),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  // === CHANGE PASSWORD FUNCTIONS ===
  void _showChangePasswordDialog(DocumentSnapshot userDoc) {
    final data = userDoc.data() as Map<String, dynamic>;
    final userName = data['username'] ?? 'Karyawan';
    final userEmail = data['email'] ?? '';

    // No need to clear password controllers as they are no longer used for direct input

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  Icon(Icons.lock_reset, color: Colors.orange.shade600),
                  const SizedBox(width: 10),
                  const Flexible(
                    // Gunakan Flexible untuk judul agar tidak overflow
                    child: Text(
                      'Kirim Reset Password', // Changed title
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline,
                              color: Colors.blue.shade600, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            // Pastikan Expanded membungkus Text
                            child: Text(
                              'Mengirim email reset password ke: $userName ($userEmail)', // Updated message
                              style: TextStyle(
                                color: Colors.blue.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis, // Tambahkan ini
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.warning_amber,
                              color: Colors.orange.shade600, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            // Pastikan Expanded membungkus Text
                            child: Text(
                              'Email berisi tautan untuk mengatur ulang password akan dikirim ke email karyawan. Karyawan perlu memeriksa kotak masuk mereka.', // Updated message
                              style: TextStyle(
                                color: Colors.orange.shade700,
                                fontSize: 12,
                              ),
                              overflow: TextOverflow.ellipsis, // Tambahkan ini
                              maxLines: 4, // Batasi jumlah baris jika perlu
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () => _sendPasswordResetEmail(
                      userEmail, userName), // Call new function
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange.shade600,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Kirim Email Reset'), // Changed button text
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _sendPasswordResetEmail(String email, String userName) async {
    if (email.isEmpty) {
      if (mounted) Navigator.pop(context); // Close loading dialog
      _showSnackBar(
          'Email user tidak ditemukan. Tidak dapat mengirim email reset password.',
          Colors.red);
      return;
    }

    _showLoadingDialog();

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      // Update Firestore with password reset timestamp (optional, for logging/tracking)
      // You might want to store something like 'lastPasswordResetSentAt'
      // This is NOT storing the password itself, just a record of the action.
      // You'll need the user's document ID to update this.
      // For simplicity, we'll just show success message.
      // If you want to update Firestore, you'll need to pass userDoc.id to this function.

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        Navigator.pop(context); // Close password dialog
      }

      _showSnackBar(
          'Email reset password berhasil dikirim ke $userName ($email)!',
          Colors.green);

      // No need for a separate info dialog about re-login, the email explains it.
    } on FirebaseAuthException catch (e) {
      if (mounted) Navigator.pop(context); // Close loading dialog
      String errorMessage;
      if (e.code == 'user-not-found') {
        errorMessage = 'Tidak ada pengguna dengan email ini.';
      } else {
        errorMessage = 'Error mengirim email reset password: ${e.message}';
      }
      _showSnackBar(errorMessage, Colors.red);
    } catch (e) {
      if (mounted) Navigator.pop(context); // Close loading dialog
      _showSnackBar(
          'Error mengirim email reset password: ${e.toString()}', Colors.red);
    }
  }

  // Removed _showPasswordChangedInfo as it's no longer relevant for this flow.

  // === EDIT USER FUNCTIONS ===
  void _showEditUserDialog(DocumentSnapshot userDoc) {
    final data = userDoc.data() as Map<String, dynamic>;

    _usernameController.text = data['username'] ?? '';
    _emailController.text = data['email'] ?? '';
    _mobileController.text = data['mobile'] ?? '';
    _nikController.text = data['nik'] ?? '';
    _selectedDivision = _divisions.contains(data['division'])
        ? data['division']
        : _divisions.first;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
            builder: (BuildContext context, StateSetter setStateDialog) {
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Icon(Icons.edit, color: Colors.blue.shade600),
                const SizedBox(width: 10),
                const Flexible(
                  // Gunakan Flexible untuk judul
                  child: Text(
                    'Edit Karyawan',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            content: Form(
              key: _editFormKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: _usernameController,
                      decoration: InputDecoration(
                        labelText: 'Nama Lengkap',
                        prefixIcon: const Icon(Icons.person),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama lengkap tidak boleh kosong';
                        }
                        if (value.trim().length < 2) {
                          return 'Nama lengkap minimal 2 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        labelText: 'Email',
                        prefixIcon: const Icon(Icons.email),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Email tidak boleh kosong';
                        }
                        if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                            .hasMatch(value.trim())) {
                          return 'Format email tidak valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _mobileController,
                      decoration: InputDecoration(
                        labelText: 'Nomor HP',
                        prefixIcon: const Icon(Icons.phone),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nomor HP tidak boleh kosong';
                        }
                        if (value.trim().length < 10) {
                          return 'Nomor HP minimal 10 digit';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nikController,
                      decoration: InputDecoration(
                        labelText: 'NIK',
                        prefixIcon: const Icon(Icons.badge),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'NIK tidak boleh kosong';
                        }
                        if (value.trim().length != 8) {
                          return 'NIK harus 8 digit';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedDivision,
                      decoration: InputDecoration(
                        labelText: 'Divisi',
                        prefixIcon: const Icon(Icons.work),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: _divisions.map((division) {
                        return DropdownMenuItem(
                          value: division,
                          child: Text(division),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setStateDialog(() {
                            _selectedDivision = value;
                          });
                        }
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Pilih divisi';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () => _updateUser(userDoc.id),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Simpan'),
              ),
            ],
          );
        });
      },
    );
  }

  Future<void> _updateUser(String userId) async {
    if (!_editFormKey.currentState!.validate()) return;

    _showLoadingDialog();

    try {
      final emailQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: _emailController.text.trim())
          .get();

      for (var doc in emailQuery.docs) {
        if (doc.id != userId) {
          if (mounted) Navigator.pop(context); // Close loading dialog
          _showSnackBar(
              'Email sudah digunakan oleh pengguna lain.', Colors.red);
          return;
        }
      }

      final nikQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('nik', isEqualTo: _nikController.text.trim())
          .get();

      for (var doc in nikQuery.docs) {
        if (doc.id != userId) {
          if (mounted) Navigator.pop(context); // Close loading dialog
          _showSnackBar('NIK sudah digunakan oleh pengguna lain.', Colors.red);
          return;
        }
      }

      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'username': _usernameController.text.trim(),
        'email': _emailController.text.trim(),
        'mobile': _mobileController.text.trim(),
        'nik': _nikController.text.trim(),
        'division': _selectedDivision,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        Navigator.pop(context); // Close edit dialog
      }
      _showSnackBar('Data karyawan berhasil diperbarui!', Colors.green);
    } catch (e) {
      if (mounted) Navigator.pop(context); // Close loading dialog
      _showSnackBar('Error memperbarui data: ${e.toString()}', Colors.red);
    }
  }

  void _showDeleteConfirmationDialog(DocumentSnapshot userDoc) {
    final data = userDoc.data() as Map<String, dynamic>;
    final userName = data['username'] ?? 'Karyawan ini';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red.shade600),
            const SizedBox(width: 10),
            const Flexible(
              // Gunakan Flexible untuk judul
              child: Text(
                'Hapus Karyawan',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                style:
                    DefaultTextStyle.of(context).style.copyWith(fontSize: 16),
                children: <TextSpan>[
                  const TextSpan(
                      text: 'Apakah Anda yakin ingin menghapus karyawan '),
                  TextSpan(
                      text: userName,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const TextSpan(text: '?'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nama: ${data['username'] ?? '-'}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text('Email: ${data['email'] ?? '-'}'),
                  Text('Divisi: ${data['division'] ?? '-'}'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '⚠️ Tindakan ini tidak dapat dibatalkan!',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Close confirmation dialog
              _deleteUser(userDoc.id, userName);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteUser(String userId, String userName) async {
    _showLoadingDialog();

    try {
      // Dapatkan data user yang akan dihapus untuk memeriksa apakah itu user yang sedang login
      final currentUser = FirebaseAuth.instance.currentUser;
      final bool isCurrentUser = currentUser?.uid == userId;

      await FirebaseFirestore.instance.collection('users').doc(userId).delete();

      if (mounted) Navigator.pop(context); // Tutup dialog loading

      _showSnackBar('Karyawan "$userName" berhasil dihapus.', Colors.green);

      // Jika user yang dihapus adalah user yang sedang login, arahkan ke halaman login
      if (isCurrentUser) {
        // Sign out user secara paksa setelah akunnya dihapus dari Firestore
        // Ini akan memicu listener authStateChanges untuk mengarahkan ke halaman login
        await FirebaseAuth.instance.signOut();
      }
    } catch (e) {
      if (mounted) Navigator.pop(context); // Tutup dialog loading
      _showSnackBar('Error menghapus karyawan: ${e.toString()}', Colors.red);
    }
  }

  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      try {
        var androidInfo = await DeviceInfoPlugin().androidInfo;
        var sdkInt = androidInfo.version.sdkInt;
        debugPrint('Android SDK: $sdkInt');

        PermissionStatus status;
        if (sdkInt >= 30) {
          // Android 11 (API 30) dan lebih tinggi
          status = await Permission.manageExternalStorage.request();
          // Jika manageExternalStorage tidak diberikan, coba minta storage biasa
          // Ini mungkin tidak cukup untuk semua kasus di API 30+, tapi lebih baik daripada tidak sama sekali
          if (!status.isGranted) {
            status = await Permission.storage.request();
          }
        } else {
          // Android 10 (API 29) dan lebih rendah
          status = await Permission.storage.request();
        }

        debugPrint('Storage Permission Status: $status');

        if (status.isGranted) {
          return true;
        } else if (status.isPermanentlyDenied) {
          _showPermissionDialog(); // Dialog untuk membuka pengaturan aplikasi
          return false;
        } else if (status.isDenied) {
          // Pengguna menolak izin, tunjukkan dialog rasional
          _showPermissionRationaleDialog();
          return false;
        }
      } catch (e) {
        debugPrint('Error requesting storage permission: $e');
        _showSnackBar('Gagal meminta izin penyimpanan: $e', Colors.red);
        return false;
      }
    }
    return true; // Untuk platform non-Android, asumsikan izin diberikan
  }

  // Dialog jika izin ditolak secara permanen
  void _showPermissionDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red.shade600),
            const SizedBox(width: 10),
            const Flexible(
              // Gunakan Flexible untuk judul
              child: Text(
                'Izin Ditolak Permanen',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: const Text(
          'Aplikasi memerlukan izin penyimpanan untuk menyimpan file Excel. Karena izin telah ditolak secara permanen, harap aktifkan secara manual dari pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings(); // Membuka pengaturan aplikasi
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade600,
              foregroundColor: Colors.white,
            ),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
  }

  void _showPermissionRationaleDialog() {
    // Ditampilkan ketika izin ditolak tetapi tidak secara permanen
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Row(
          children: [
            Icon(Icons.storage, color: Colors.orange.shade600),
            const SizedBox(width: 10),
            const Flexible(
              // Gunakan Flexible untuk judul
              child: Text(
                'Izin Penyimpanan Diperlukan',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: const Text(
          'Aplikasi memerlukan izin penyimpanan untuk menyimpan file Excel. Harap berikan izin untuk melanjutkan ekspor data.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _requestStoragePermission(); // Coba minta izin lagi
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade600,
              foregroundColor: Colors.white,
            ),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportToExcel() async {
    try {
      _showLoadingDialog();

      // Request storage permission
      bool hasPermission = await _requestStoragePermission();
      if (!hasPermission) {
        if (mounted) Navigator.pop(context); // Close loading dialog
        // Pesan error sudah ditampilkan oleh _requestStoragePermission atau dialog terkait
        return;
      }

      // Fetch all users data
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('approved',
              isEqualTo: true) // HANYA AMBIL YANG SUDAH DISETUJUI
          .orderBy('createdAt',
              descending: false) // Urutkan berdasarkan tanggal dibuat
          .get();

      if (querySnapshot.docs.isEmpty) {
        if (mounted) Navigator.pop(context); // Close loading dialog
        _showSnackBar('Tidak ada data karyawan untuk diekspor.', Colors.orange);
        return;
      }

      // Create Excel workbook
      var excelFile = excel.Excel.createExcel();
      excel.Sheet sheetObject = excelFile['Sheet1'];

      // Add headers
      List<String> headers = [
        'No',
        'Nama Lengkap',
        'Email',
        'Nomor HP',
        'NIK',
        'Divisi',
        'Tanggal Dibuat'
      ];

      for (int i = 0; i < headers.length; i++) {
        var cell = sheetObject.cell(
            excel.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
        // Bungkus header String dengan TextCellValue
        cell.value = excel.TextCellValue(headers[i]);
        // (Bagian cellStyle tetap seperti sebelumnya jika ada)
      }
      // Add data rows
      for (int i = 0; i < querySnapshot.docs.length; i++) {
        var doc = querySnapshot.docs[i];
        var data = doc.data() as Map<String, dynamic>;

        var createdAt = data['createdAt'] as Timestamp?;
        String createdAtString = createdAt != null
            ? '${createdAt.toDate().day.toString().padLeft(2, '0')}/${createdAt.toDate().month.toString().padLeft(2, '0')}/${createdAt.toDate().year}'
            : '-';

        // Daftar nilai asli
        List<dynamic> originalRowValues = [
          i + 1,
          data['username'] ?? '-',
          data['email'] ?? '-',
          data['mobile'] ?? '-',
          data['nik'] ?? '-',
          data['division'] ?? '-',
          createdAtString,
        ];

        // Iterasi melalui nilai dan tetapkan CellValue yang sesuai
        for (int j = 0; j < originalRowValues.length; j++) {
          var cell = sheetObject.cell(excel.CellIndex.indexByColumnRow(
              columnIndex: j, rowIndex: i + 1));
          dynamic value = originalRowValues[j];
          if (value is int) {
            cell.value = excel.IntCellValue(value);
          } else if (value is String) {
            cell.value = excel.TextCellValue(value);
          } else if (value is double) {
            cell.value = excel.DoubleCellValue(value);
          } else if (value is bool) {
            cell.value = excel.BoolCellValue(value);
          } else {
            // Fallback jika ada tipe data lain yang tidak terduga
            cell.value = excel.TextCellValue(value.toString());
          }
        }
      }

      // Auto-fit columns (approximate, beberapa package excel mungkin punya cara lebih baik)
      for (int i = 0; i < headers.length; i++) {
        sheetObject.setColumnWidth(i, 20); // Atur lebar kolom default
      }

      // Save file
      var fileBytes = excelFile.save();
      if (fileBytes == null) {
        if (mounted) Navigator.pop(context); // Close loading dialog
        _showSnackBar('Gagal membuat file Excel.', Colors.red);
        return;
      }

      // Get directory path
      Directory? directory;
      String fileName =
          'Data_Karyawan_${DateTime.now().millisecondsSinceEpoch}.xlsx';

      if (Platform.isAndroid) {
        // Coba simpan di direktori Downloads jika memungkinkan, atau direktori eksternal utama
        // getExternalStoragePublicDirectory(StorageDirectory.downloads) memerlukan penanganan izin yang lebih spesifik
        // Untuk kesederhanaan, gunakan getExternalStorageDirectory() yang biasanya lebih mudah diakses
        directory = await getExternalStorageDirectory();
        directory ??= await getApplicationDocumentsDirectory();
      } else {
        // Untuk iOS dan platform lain
        directory = await getApplicationDocumentsDirectory();
      }

      String filePath = '${directory.path}/$fileName';

      // Write file
      File file = File(filePath);
      await file.writeAsBytes(fileBytes);

      if (mounted) Navigator.pop(context); // Close loading dialog

      // Show success dialog with options
      _showExportSuccessDialog(filePath, fileName);
    } catch (e) {
      if (mounted) Navigator.pop(context); // Close loading dialog
      debugPrint('Export error: $e');
      _showSnackBar('Gagal mengekspor data: ${e.toString()}', Colors.red);
    }
  }

  void _showExportSuccessDialog(String filePath, String fileName) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green.shade600),
            const SizedBox(width: 10),
            const Flexible(
              // Gunakan Flexible untuk judul
              child: Text(
                'Ekspor Berhasil',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('File Excel berhasil dibuat!'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Nama File:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(fileName, style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 8),
                  const Text('Lokasi:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(filePath, style: const TextStyle(fontSize: 10)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context); // Tutup dialog sukses dulu
              try {
                final result = await OpenFile.open(filePath);
                if (result.type != ResultType.done) {
                  _showSnackBar(
                      'Gagal membuka file: ${result.message}', Colors.orange);
                }
              } catch (e) {
                _showSnackBar(
                    'Gagal membuka file: ${e.toString()}', Colors.red);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade600,
              foregroundColor: Colors.white,
            ),
            child: const Text('Buka File'),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Container(
      color: const Color(0xFF3AB2FF),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 150,
              width: 150,
              child: Lottie.network(
                'https://lottie.host/aafc5722-0e09-4f0b-bcb0-1c8704c02c8b/ZiExaWL9zB.json',
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Loading...',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: const Color.fromARGB(255, 249, 249, 250),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          Text(
            'Kelola Akun',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          GestureDetector(
            onTap: () {
              // Refresh data
              setState(() {
                _isLoading = true;
              });
              Future.delayed(const Duration(milliseconds: 1000), () {
                if (mounted) {
                  setState(() {
                    _isLoading = false;
                  });
                }
              });
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.refresh, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardSummary() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SizedBox(
        height: 100,
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .where('approved', isEqualTo: true)
              .snapshots(),
          builder: (context, snapshot) {
            int total = 0;
            int koordinator = 0;
            int operator = 0;
            int driver = 0;

            if (snapshot.hasData) {
              final docs = snapshot.data!.docs;
              total = docs.length;

              for (var doc in docs) {
                final division =
                    (doc['division'] ?? '').toString().toLowerCase();
                if (division == 'koordinator') {
                  koordinator++;
                } else if (division == 'operator') {
                  operator++;
                } else if (division == 'driver') {
                  driver++;
                }
              }
            }

            return Row(
              children: [
                _buildSummaryCard(
                  title: 'Total',
                  value: total.toString(),
                  icon: Icons.groups,
                  color: Colors.blue,
                ),
                const SizedBox(width: 10),
                _buildSummaryCard(
                  title: 'Koordinator',
                  value: koordinator.toString(),
                  icon: Icons.supervisor_account,
                  color: Colors.purple,
                ),
                const SizedBox(width: 10),
                _buildSummaryCard(
                  title: 'Operator',
                  value: operator.toString(),
                  icon: Icons.engineering,
                  color: Colors.green,
                ),
                const SizedBox(width: 10),
                _buildSummaryCard(
                  title: 'Driver',
                  value: driver.toString(),
                  icon: Icons.local_shipping,
                  color: Colors.orange,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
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
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: TextField(
        onChanged: _updateSearchQuery,
        decoration: InputDecoration(
          hintText: 'Cari berdasarkan nama, email, atau NIK',
          hintStyle: GoogleFonts.poppins(
            color: Colors.grey,
            fontSize: 14,
          ),
          prefixIcon: const Icon(Icons.search, color: Color(0xFF3AB2FF)),
          suffixIcon: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF3AB2FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.tune, color: Colors.white, size: 20),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          border: InputBorder.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        body: _isLoading
            ? _buildLoadingScreen()
            : Stack(
                children: [
                  // Background with gradient
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF3AB2FF), Color(0xFF2C8ED6)],
                      ),
                    ),
                  ),

                  // Main content
                  SafeArea(
                    child: Column(
                      children: [
                        _buildHeader(),
                        // Tabs
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Container(
                            height: 50,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: TabBar(
                              controller: _tabController,
                              indicator: BoxDecoration(
                                borderRadius: BorderRadius.circular(25),
                                color: Colors.white,
                              ),
                              labelColor: const Color(0xFF3AB2FF),
                              unselectedLabelColor: Colors.white,
                              tabs: _tabs.map((tab) {
                                return Tab(text: tab['name']);
                              }).toList(),
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Dashboard summary
                        FadeTransition(
                          opacity: _fadeAnimation,
                          child: _buildDashboardSummary(),
                        ),

                        // Search bar and content
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.only(top: 10),
                            decoration: const BoxDecoration(
                              color: Color(0xFFF8F8F8),
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(30),
                                topRight: Radius.circular(30),
                              ),
                            ),
                            child: Column(
                              children: [
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 20, 20, 10),
                                  child: _buildSearchBar(),
                                ),
                                Expanded(
                                  child: TabBarView(
                                    controller: _tabController,
                                    children: _tabs.map((tab) {
                                      return _buildUserList(tab['name']);
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
        floatingActionButton: _isLoading
            ? null
            : AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _animationController.value,
                    child: FloatingActionButton.extended(
                      heroTag: 'download',
                      backgroundColor: Colors.amber[600],
                      onPressed: _exportToExcel,
                      icon: const Icon(Icons.download),
                      label: const Text('Export Data'),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Stream<QuerySnapshot> _getUserStream(String filter) {
    // ================== PERUBAHAN DI SINI ==================
    // Query dasar sekarang selalu memfilter pengguna yang sudah disetujui.
    Query query = FirebaseFirestore.instance
        .collection('users')
        .where('approved', isEqualTo: true);
    // `orderBy` dihapus dari sini untuk menghindari error index
    // =======================================================

    if (filter != 'All') {
      query = query.where('division', isEqualTo: filter);
    }

    return query.snapshots();
  }

  Widget _buildUserList(String filter) {
    return StreamBuilder<QuerySnapshot>(
      stream: _getUserStream(filter),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.red.shade400),
                const SizedBox(height: 16),
                Text(
                  'Error: ${snapshot.error}',
                  style: TextStyle(color: Colors.red.shade600),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  valueColor:
                      AlwaysStoppedAnimation<Color>(Colors.blue.shade600),
                ),
                const SizedBox(height: 16),
                Text(
                  'Memuat data...',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }

        var docs = snapshot.data!.docs;

        // Apply search filter
        if (_searchQuery.isNotEmpty) {
          docs = docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final name = (data['username'] ?? '').toString().toLowerCase();
            final email = (data['email'] ?? '').toString().toLowerCase();
            final nik = (data['nik'] ?? '').toString().toLowerCase();
            return name.contains(_searchQuery) ||
                email.contains(_searchQuery) ||
                nik.contains(_searchQuery);
          }).toList();
        }

        // ================== PERUBAHAN BARU DI SINI ==================
        // Melakukan sorting di sisi client karena orderBy di Firestore memerlukan index.
        // Ini memastikan data terbaru selalu di atas.
        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final Timestamp? aTimestamp = aData['createdAt'];
          final Timestamp? bTimestamp = bData['createdAt'];

          if (bTimestamp == null) return -1;
          if (aTimestamp == null) return 1;

          return bTimestamp.compareTo(aTimestamp); // Descending order
        });
        // ===========================================================

        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Lottie.network(
                  'https://lottie.host/aafc5722-0e09-4f0b-bcb0-1c8704c02c8b/ZiExaWL9zB.json',
                  width: 200,
                  height: 200,
                ),
                const SizedBox(height: 16),
                Text(
                  filter == 'All' ? 'Belum ada karyawan' : 'Belum ada $filter',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Data karyawan akan muncul di sini',
                  style: GoogleFonts.poppins(color: Colors.grey.shade500),
                ),
              ],
            ),
          );
        }

        return AnimationLimiter(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final userDoc = docs[index];
              return AnimationConfiguration.staggeredList(
                position: index,
                duration: const Duration(milliseconds: 500),
                child: SlideAnimation(
                  verticalOffset: 50,
                  child: FadeInAnimation(
                    child: _buildUserCard(userDoc),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildUserCard(DocumentSnapshot userDoc) {
    final data = userDoc.data() as Map<String, dynamic>;
    final createdAt = data['createdAt'] as Timestamp?;
    final photoBase64 = data['photoBase64'] as String?;
    final division = data['division'] ?? 'Unknown';
    final divisionColor = _getDivisionColor(division);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header with division badge
          Container(
            height: 40,
            decoration: BoxDecoration(
              color: divisionColor.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            alignment: Alignment.centerRight,
            child: Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: divisionColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                division,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),

          // User details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Profile image
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade300, width: 2),
                  ),
                  child: ClipOval(
                    child: photoBase64 != null && photoBase64.isNotEmpty
                        ? Image.memory(
                            base64Decode(photoBase64),
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return _buildDefaultAvatar(
                                  data['username'] ?? 'U');
                            },
                          )
                        : _buildDefaultAvatar(data['username'] ?? 'U'),
                  ),
                ),
                const SizedBox(width: 16),

                // User info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['username'] ?? 'N/A',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        data['email'] ?? '-',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // Action button
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: Colors.grey.shade600),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onSelected: (value) {
                    switch (value) {
                      case 'edit':
                        _showEditUserDialog(userDoc);
                        break;
                      case 'change_password':
                        _showChangePasswordDialog(userDoc);
                        break;
                      case 'delete':
                        _showDeleteConfirmationDialog(userDoc);
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit, color: Colors.blue, size: 18),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'change_password',
                      child: Row(
                        children: [
                          Icon(Icons.lock_reset,
                              color: Colors.orange, size: 18),
                          SizedBox(width: 8),
                          Text(
                              'Kirim Reset Password'), // Changed menu item text
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, color: Colors.red, size: 18),
                          SizedBox(width: 8),
                          Text('Hapus'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Additional details (from deepseek_dart_20250601_276953.dart)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              // Changed to Column to stack rows vertically
              children: [
                _buildDetailChip(
                  icon: Icons.phone,
                  text: data['mobile'] ?? '-',
                ),
                const SizedBox(height: 8), // Added spacing
                _buildDetailChip(
                  icon: Icons.badge,
                  text: data['nik'] ?? '-',
                ),
                if (createdAt != null) ...[
                  const SizedBox(height: 8),
                  _buildDetailChip(
                    // Changed to chip for consistency
                    icon: Icons.calendar_today,
                    text:
                        'Bergabung: ${createdAt.toDate().day.toString().padLeft(2, '0')}/${createdAt.toDate().month.toString().padLeft(2, '0')}/${createdAt.toDate().year}',
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDefaultAvatar(String name) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Colors.blue.shade400, Colors.blue.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'U',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // Merged _buildDetailRow into _buildDetailChip for consistency and better UI
  Widget _buildDetailChip({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade600),
          const SizedBox(width: 6),
          Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.grey.shade800,
            ),
          ),
        ],
      ),
    );
  }

  Color _getDivisionColor(String? division) {
    switch (division) {
      case 'Koordinator':
        return Colors.purple.shade600;
      case 'Operator':
        return Colors.green.shade600;
      case 'Driver':
        return Colors.orange.shade600;
      default:
        return Colors.grey.shade600;
    }
  }
}
