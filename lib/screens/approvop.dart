// File: lib/screens/approval_screen.dart

// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:lottie/lottie.dart'; // Pastikan Anda sudah menambahkan package lottie
import 'package:google_fonts/google_fonts.dart';

class ApprovalScreen extends StatefulWidget {
  const ApprovalScreen({super.key});

  @override
  State<ApprovalScreen> createState() => _ApprovalScreenState();
}

class _ApprovalScreenState extends State<ApprovalScreen>
    with TickerProviderStateMixin {
  String _userRole = 'operator';
  late AnimationController _animationController;
  late AnimationController _fabController;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _getUserRole();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fabController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _animationController
              .forward(); // Mulai animasi setelah loading selesai
          _fabController.forward(); // Mulai animasi setelah loading selesai
        });
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _fabController.dispose();
    super.dispose();
  }

  // Method untuk menampilkan dialog konfirmasi (diambil dari approvalkoor_screen.dart)
  Future<bool?> _showConfirmationDialog({
    required String title,
    required String content,
    required String confirmText,
    required Color confirmButtonColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.orange[600],
            ),
            const SizedBox(width: 10),
            Text(title),
          ],
        ),
        content: Text(
          content,
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: confirmButtonColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              confirmText,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // Method untuk menampilkan dialog hasil (diambil dari approvalkoor_screen.dart)
  void _showResultDialog({
    required String title,
    required String content,
    required IconData icon,
    required Color iconColor,
  }) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Icon(icon, color: iconColor),
              const SizedBox(width: 10),
              Text(title),
            ],
          ),
          content: Text(content),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text("OK"),
            ),
          ],
        );
      },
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

  Future<void> _getUserRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (mounted) {
        setState(() {
          _userRole = doc['role'] ?? 'operator';
        });
      }
    }
  }

  // Menangani logika persetujuan setelah dikonfirmasi
  Future<void> _handleApproval(
    String requestId,
    String status,
    String note,
    String platNomor,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final requestRef =
        FirebaseFirestore.instance.collection('request_mobil').doc(requestId);

    await requestRef.update({'status': status});

    await requestRef.collection('approvals').add({
      'role': _userRole,
      'userId': user.uid,
      'email': FirebaseAuth.instance.currentUser?.email ?? '-',
      'status': status,
      'note': note,
      'timestamp': FieldValue.serverTimestamp(),
    });

    // Perbarui kondisi mobil hanya jika request disetujui atau ditolak
    if (status == 'approved' || status == 'rejected') {
      final mobilQuery = await FirebaseFirestore.instance
          .collection('data_mobil')
          .where('platNomor', isEqualTo: platNomor)
          .limit(1)
          .get();

      if (mobilQuery.docs.isNotEmpty) {
        final mobilRef = mobilQuery.docs.first.reference;
        final kondisiBaru = status == 'approved' ? 'terpakai' : 'tersedia';
        await mobilRef.update({'kondisi': kondisiBaru});
      }
    }
  }

  void _showDetailDialog(
      BuildContext context, String requestId, Map<String, dynamic> data) {
    DateTime? tanggal;
    final rawTanggal = data['tanggal'];
    if (rawTanggal is Timestamp) {
      tanggal = rawTanggal.toDate();
    } else if (rawTanggal is String) {
      try {
        tanggal = DateTime.parse(rawTanggal);
      } catch (_) {
        tanggal = null;
      }
    }

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 10,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.blue[50]!,
                  Colors.white,
                  Colors.purple[50]!,
                ],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                    gradient: LinearGradient(
                      colors: [
                        Colors.blue[600]!,
                        const Color.fromARGB(255, 18, 6, 121)
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.info_outline,
                            color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Detail Request',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _buildDetailItem(
                            Icons.person, 'Nama', data['username'] ?? '-'),
                        _buildDetailItem(Icons.directions_car, 'Tipe Mobil',
                            data['typeMobil'] ?? '-'),
                        _buildDetailItem(Icons.branding_watermark, 'Merk',
                            data['merkMobil'] ?? '-'),
                        _buildDetailItem(Icons.confirmation_number,
                            'Plat Nomor', data['platNomor'] ?? '-'),
                        if (tanggal != null)
                          _buildDetailItem(Icons.calendar_today, 'Tanggal',
                              DateFormat('dd-MM-yyyy').format(tanggal)),
                        _buildDetailItem(Icons.description, 'Keperluan',
                            data['keperluan'] ?? '-'),
                        _buildDetailItem(Icons.location_on, 'Hub Asal',
                            data['hubAsal'] ?? '-'),
                        _buildDetailItem(
                            Icons.place, 'Tujuan', data['tujuan'] ?? '-'),
                        _buildDetailItem(
                            Icons.note, 'Catatan', data['catatan'] ?? '-'),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.only(bottom: 20, left: 20, right: 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[600],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Tutup',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailItem(IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.blue[600], size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  ImageProvider _getImageProvider(String photoUrl) {
    try {
      if (photoUrl.startsWith('data:image')) {
        final base64String = photoUrl.split(',')[1];
        return MemoryImage(base64Decode(base64String));
      } else if (photoUrl.startsWith('http')) {
        return NetworkImage(photoUrl);
      } else {
        return MemoryImage(base64Decode(photoUrl));
      }
    } catch (e) {
      debugPrint('Error decoding image: $e');
      return const AssetImage('assets/images/placeholder.png');
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.network(
            'https://lottie.host/7c493a1e-65de-4f2b-aa7d-6bca0d39187f/aRp2DzfaP1.json',
            width: 200,
            height: 200,
          ),
          const SizedBox(height: 16),
          Text(
            'Tidak ada request yang perlu disetujui',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildRequestCard(DocumentSnapshot doc, int index) {
    final data = doc.data() as Map<String, dynamic>;
    DateTime? tanggal;
    final rawTanggal = data['tanggal'];
    if (rawTanggal is Timestamp) {
      tanggal = rawTanggal.toDate();
    } else if (rawTanggal is String) {
      try {
        tanggal = DateTime.parse(rawTanggal);
      } catch (_) {
        tanggal = null;
      }
    }

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        final delay = (index * 100).clamp(0, 500);
        final cardAnimationController = AnimationController(
          duration: Duration(milliseconds: 600 + delay),
          vsync: this,
        );
        final cardFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(
              parent: cardAnimationController, curve: Curves.easeInOut),
        );
        final cardOffsetAnimation =
            Tween<Offset>(begin: const Offset(0, 50), end: Offset.zero).animate(
          CurvedAnimation(
              parent: cardAnimationController, curve: Curves.easeOutCubic),
        );

        if (_animationController.status == AnimationStatus.forward ||
            _animationController.value == 1.0) {
          cardAnimationController.forward();
        }

        return AnimatedBuilder(
            animation: cardAnimationController,
            builder: (context, child) {
              return Transform.translate(
                offset: cardOffsetAnimation.value,
                child: Opacity(
                  opacity: cardFadeAnimation.value,
                  child: Container(
                    margin: EdgeInsets.fromLTRB(16, index == 0 ? 20 : 8, 16, 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white,
                          Colors.blue[50]!.withOpacity(0.3),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          spreadRadius: 0,
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _showDetailDialog(context, doc.id, data),
                          borderRadius: BorderRadius.circular(20),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Hero(
                                      tag: 'avatar-${doc.id}',
                                      child: FutureBuilder<DocumentSnapshot>(
                                        future: FirebaseFirestore.instance
                                            .collection('users')
                                            .doc(data['userId'])
                                            .get(),
                                        builder: (context, userSnapshot) {
                                          String? photoUrl;
                                          if (userSnapshot.hasData &&
                                              userSnapshot.data!.exists) {
                                            final userData =
                                                userSnapshot.data!.data()
                                                    as Map<String, dynamic>?;
                                            photoUrl = userData?['photoBase64'];
                                          }

                                          return Container(
                                            width: 50,
                                            height: 50,
                                            decoration: BoxDecoration(
                                              gradient: photoUrl == null ||
                                                      photoUrl.isEmpty
                                                  ? LinearGradient(
                                                      colors: [
                                                        Colors.blue[400]!,
                                                        Colors.purple[400]!
                                                      ],
                                                    )
                                                  : null,
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                              image: photoUrl != null &&
                                                      photoUrl.isNotEmpty
                                                  ? DecorationImage(
                                                      image: _getImageProvider(
                                                          photoUrl),
                                                      fit: BoxFit.cover,
                                                      onError: (exception,
                                                          stackTrace) {
                                                        debugPrint(
                                                            'Error loading image: $exception');
                                                      },
                                                    )
                                                  : null,
                                            ),
                                            child: photoUrl == null ||
                                                    photoUrl.isEmpty
                                                ? const Icon(
                                                    Icons.person,
                                                    color: Colors.white,
                                                    size: 24,
                                                  )
                                                : null,
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            data['username'] ?? 'Unknown User',
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.black87,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: Colors.orange[100],
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              'PENDING',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.orange[800],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border:
                                        Border.all(color: Colors.grey[200]!),
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.directions_car,
                                              color: Colors.blue[600],
                                              size: 20),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              '${data['typeMobil'] ?? 'N/A'} ${data['merkMobil'] ?? ''}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Icon(Icons.confirmation_number,
                                              color: Colors.green[600],
                                              size: 20),
                                          const SizedBox(width: 8),
                                          Text(
                                            data['platNomor'] ?? '-',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                              color: Colors.green[700],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Icon(Icons.place,
                                              color: Colors.red[600], size: 20),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              data['tujuan'] ?? '-',
                                              style:
                                                  const TextStyle(fontSize: 14),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (tanggal != null) ...[
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Icon(Icons.calendar_today,
                                                color: Colors.purple[600],
                                                size: 20),
                                            const SizedBox(width: 8),
                                            Text(
                                              DateFormat('dd-MM-yyyy')
                                                  .format(tanggal),
                                              style:
                                                  const TextStyle(fontSize: 14),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () async {
                                          final confirm =
                                              await _showConfirmationDialog(
                                                  title: 'Konfirmasi Penolakan',
                                                  content:
                                                      'Anda yakin ingin menolak request ini?',
                                                  confirmText: 'Tolak',
                                                  confirmButtonColor:
                                                      Colors.red);

                                          if (confirm == true) {
                                            try {
                                              await _handleApproval(
                                                  doc.id,
                                                  'rejected',
                                                  '', // Catatan kosong
                                                  data['platNomor'] ?? '');
                                              if (mounted) {
                                                _showResultDialog(
                                                    title: 'Berhasil',
                                                    content:
                                                        'Request mobil berhasil ditolak.',
                                                    icon: Icons.check_circle,
                                                    iconColor: Colors.green);
                                              }
                                            } catch (e) {
                                              if (mounted) {
                                                _showResultDialog(
                                                    title: 'Gagal',
                                                    content:
                                                        'Gagal menolak request: $e',
                                                    icon: Icons.error,
                                                    iconColor: Colors.red);
                                              }
                                            }
                                          }
                                        },
                                        icon: const Icon(Icons.close, size: 18),
                                        label: const Text('Tolak'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red[500],
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 12),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () async {
                                          final confirm =
                                              await _showConfirmationDialog(
                                                  title:
                                                      'Konfirmasi Persetujuan',
                                                  content:
                                                      'Anda yakin ingin menyetujui request ini?',
                                                  confirmText: 'Setujui',
                                                  confirmButtonColor:
                                                      Colors.green);
                                          if (confirm == true) {
                                            try {
                                              await _handleApproval(
                                                  doc.id,
                                                  'approved',
                                                  '', // Catatan kosong
                                                  data['platNomor'] ?? '');
                                              if (mounted) {
                                                _showResultDialog(
                                                    title: 'Berhasil',
                                                    content:
                                                        'Request mobil berhasil disetujui.',
                                                    icon: Icons.check_circle,
                                                    iconColor: Colors.green);
                                              }
                                            } catch (e) {
                                              if (mounted) {
                                                _showResultDialog(
                                                    title: 'Gagal',
                                                    content:
                                                        'Gagal menyetujui request: $e',
                                                    icon: Icons.error,
                                                    iconColor: Colors.red);
                                              }
                                            }
                                          }
                                        },
                                        icon: const Icon(Icons.check, size: 18),
                                        label: const Text('Setujui'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.green[600],
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 12),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? _buildLoadingScreen()
          : Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF3AB2FF),
                    Colors.blue[400]!,
                  ],
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    // App Bar
                    Container(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          // Button Back
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.arrow_back,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Center(
                              child: Text(
                                'Approval',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          // Button Refresh
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                // Trigger rebuild untuk refresh data
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.refresh,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Content
                    Expanded(
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(30),
                            topRight: Radius.circular(30),
                          ),
                        ),
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('request_mobil')
                              .where('status', isEqualTo: 'pending')
                              .orderBy('timestamp', descending: true)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            if (snapshot.hasError) {
                              return Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.error_outline,
                                      size: 64,
                                      color: Colors.red[300],
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Terjadi kesalahan',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            final docs = snapshot.data?.docs ?? [];

                            if (docs.isEmpty) {
                              return _buildEmptyState();
                            }

                            return ListView.builder(
                              padding: const EdgeInsets.only(bottom: 20),
                              itemCount: docs.length,
                              itemBuilder: (context, index) {
                                return _buildRequestCard(docs[index], index);
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
