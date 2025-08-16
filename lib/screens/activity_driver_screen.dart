import 'dart:io';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

class ActivityDriverScreen extends StatefulWidget {
  const ActivityDriverScreen({super.key});

  @override
  State<ActivityDriverScreen> createState() => _ActivityDriverScreenState();
}

class _ActivityDriverScreenState extends State<ActivityDriverScreen>
    with SingleTickerProviderStateMixin {
  File? _fotoKunci;
  File? _fotoMobil;
  String? _uploadError;
  bool _fotoKunciUploaded = false;
  bool _fotoMobilUploaded = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchText = '';
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) {
        setState(() {
          _searchText = _searchController.text.toLowerCase();
        });
      }
    });
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
    _animationController.forward();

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
    _searchController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isKunci, Function setStateDialog) async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setStateDialog(() {
        if (isKunci) {
          _fotoKunci = File(picked.path);
          _fotoKunciUploaded = true;
        } else {
          _fotoMobil = File(picked.path);
          _fotoMobilUploaded = true;
        }
        _uploadError = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isKunci
                ? 'Foto kunci berhasil diupload!'
                : 'Foto mobil berhasil diupload!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<String> _convertToBase64(File file) async {
    final bytes = await file.readAsBytes();
    return base64Encode(bytes);
  }

  Future<bool> _handleSelesai(
    BuildContext dialogContext,
    Map<String, dynamic> data,
    String docId,
    Function setStateDialog,
  ) async {
    if (_fotoKunci == null || _fotoMobil == null) {
      setStateDialog(
          () => _uploadError = 'Harap upload kedua foto terlebih dahulu');
      return false;
    }

    try {
      final platNomor = data['platNomor'] ?? '';
      final mobilQuery = await FirebaseFirestore.instance
          .collection('data_mobil')
          .where('platNomor', isEqualTo: platNomor)
          .limit(1)
          .get();

      if (mobilQuery.docs.isNotEmpty) {
        final mobilRef = mobilQuery.docs.first.reference;
        await mobilRef.update({'kondisi': 'tersedia'});
      }

      final kunciBase64 = await _convertToBase64(_fotoKunci!);
      final mobilBase64 = await _convertToBase64(_fotoMobil!);

      final requestRef =
          FirebaseFirestore.instance.collection('request_mobil').doc(docId);

      await requestRef.update({
        'status': 'selesai',
        'fotoKunciBase64': kunciBase64,
        'fotoMobilBase64': mobilBase64,
        'waktuSelesai': FieldValue.serverTimestamp(),
      });

      if (Navigator.of(dialogContext).canPop()) {
        Navigator.of(dialogContext).pop();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Perjalanan berhasil diselesaikan!'),
            backgroundColor: Colors.green,
          ),
        );
        setState(() {
          _fotoKunci = null;
          _fotoMobil = null;
          _fotoKunciUploaded = false;
          _fotoMobilUploaded = false;
          _uploadError = null;
        });
      }
      return true;
    } catch (e) {
      setStateDialog(() =>
          _uploadError = 'Gagal menyelesaikan perjalanan: ${e.toString()}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }

  StatusInfo _getStatusInfo(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return StatusInfo(text: 'Approved', color: Colors.green);
      case 'pending':
        return StatusInfo(text: 'Pending', color: Colors.orange);
      case 'ditolak':
        return StatusInfo(text: 'Ditolak', color: Colors.red);
      case 'selesai':
        return StatusInfo(text: 'Selesai', color: Colors.blue);
      default:
        return StatusInfo(
            text: status.isNotEmpty ? status : '', color: Colors.grey);
    }
  }

  String _getCarImageUrl(String brand) {
    if (brand.contains('grandmax')) {
      return 'https://i.pinimg.com/736x/a0/e1/99/a0e19929219e8126e5b2fc2a3f8eeef7.jpg';
    } else if (brand.contains('mitsubishi')) {
      return 'https://i.pinimg.com/1200x/f6/eb/dc/f6ebdcd6f61b2392e640c1c58b3ee900.jpg';
    } else if (brand.contains('hino')) {
      return 'https://gomotors.net/pics/Hino/hino-500-1221-02.jpg?i';
    } else {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final currentUser = FirebaseAuth.instance.currentUser;

    // MODIFIED: Removed DefaultTabController
    return Scaffold(
      body: _isLoading
          ? _buildLoadingScreen()
          : Stack(
              children: [
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF3AB2FF),
                        Color.fromARGB(255, 0, 93, 121)
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      _buildHeader(size),
                      // MODIFIED: Removed TabBar section
                      const SizedBox(height: 10), // Adjusted spacing if needed
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child:
                            _buildDashboardSummary(), // Summary will be simplified
                      ),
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
                                child: _SearchBarWidget(
                                    controller: _searchController),
                              ),
                              Expanded(
                                // MODIFIED: Removed TabBarView, directly using _buildActivityList
                                child: _buildActivityList(currentUser),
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
                color: const Color.fromARGB(255, 242, 244, 245),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Size size) {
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
                // ignore: deprecated_member_use
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          Text(
            'Activity',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              // ignore: deprecated_member_use
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: GestureDetector(
              onTap: () {
                if (mounted) setState(() {});
              },
              child: const Icon(Icons.refresh, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardSummary() {
    // MODIFIED: Query and summary simplified
    return StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('request_mobil')
            .where('userId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
            .where('status', isEqualTo: 'approved') // Only count active tasks
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(height: 100), // Placeholder for loading
            );
          }

          final activeTasks = snapshot.data!.docs.length;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              height: 100,
              child: Row(
                children: [
                  _buildSummaryCard(
                    // Only one card for active tasks
                    title: 'Aktivitas Aktif',
                    value: activeTasks.toString(),
                    icon: Icons
                        .directions_car, // Using car icon, can be check_circle
                    color: Colors.green, // Using green color
                  ),
                  // You can add other summary cards here if needed,
                  // for example, a total count of all requests ever made (including 'selesai')
                  // by making another query, but for simplicity, we show only active.
                ],
              ),
            ),
          );
        });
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
              // ignore: deprecated_member_use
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
                // ignore: deprecated_member_use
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

  // MODIFIED: Removed {String? filter} parameter
  Widget _buildActivityList(User? currentUser) {
    Query baseQuery = FirebaseFirestore.instance
        .collection('request_mobil')
        .where('userId', isEqualTo: currentUser?.uid)
        .orderBy('timestamp', descending: true);

    return StreamBuilder<QuerySnapshot>(
      stream: baseQuery.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: Lottie.network(
              'https://assets1.lottiefiles.com/packages/lf20_p8bfn5to.json',
              width: 100,
              height: 100,
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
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
                  'Tidak ada aktivitas yang ditemukan',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          );
        }

        List<DocumentSnapshot> allUserDocs = snapshot.data!.docs;
        List<DocumentSnapshot> docsToDisplay;

        // MODIFIED: Simplified filtering logic, always show 'approved'
        docsToDisplay = allUserDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final status = (data['status'] ?? '').toString().toLowerCase();
          return status == 'approved';
        }).toList();

        if (_searchText.isNotEmpty) {
          docsToDisplay = docsToDisplay.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final tujuan = (data['tujuan'] ?? '').toString().toLowerCase();
            final type = (data['typeMobil'] ?? '').toString().toLowerCase();
            final plat = (data['platNomor'] ?? '').toString().toLowerCase();
            return tujuan.contains(_searchText) ||
                type.contains(_searchText) ||
                plat.contains(_searchText);
          }).toList();
        }

        if (docsToDisplay.isEmpty) {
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
                  _searchText.isNotEmpty
                      ? 'Tidak ada aktivitas yang sesuai pencarian'
                      : 'Tidak ada aktivitas aktif saat ini',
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

        return AnimationLimiter(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: docsToDisplay.length,
            itemBuilder: (context, index) {
              final doc = docsToDisplay[index];
              final data = doc.data() as Map<String, dynamic>;

              final tanggal = (data['tanggal'] as String?) ?? '';
              final parsedDate = DateTime.tryParse(tanggal);
              final formattedDate = parsedDate != null
                  ? DateFormat('dd/MM/yyyy').format(parsedDate)
                  : '-';

              final status = (data['status'] ?? '').toString();
              final statusInfo = _getStatusInfo(status);
              final merkMobil = data['merkMobil'] ?? '';
              String carImageUrl =
                  _getCarImageUrl(merkMobil.toString().toLowerCase());

              return AnimationConfiguration.staggeredList(
                position: index,
                duration: const Duration(milliseconds: 500),
                child: SlideAnimation(
                  verticalOffset: 50,
                  child: FadeInAnimation(
                    child: GestureDetector(
                      onTap: () {
                        if (status == 'approved') {
                          _showActivityDetailDialog(context, data, doc.id);
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 16),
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
                          children: [
                            SizedBox(
                              height: 120,
                              width: double.infinity,
                              child: ClipRRect(
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                ),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.network(
                                      carImageUrl,
                                      fit: BoxFit.cover,
                                      loadingBuilder: (BuildContext context,
                                          Widget child,
                                          ImageChunkEvent? loadingProgress) {
                                        if (loadingProgress == null) {
                                          return child;
                                        }
                                        return Center(
                                          child: CircularProgressIndicator(
                                            valueColor:
                                                const AlwaysStoppedAnimation<
                                                    Color>(Colors.white70),
                                            value: loadingProgress
                                                        .expectedTotalBytes !=
                                                    null
                                                ? loadingProgress
                                                        .cumulativeBytesLoaded /
                                                    loadingProgress
                                                        .expectedTotalBytes!
                                                : null,
                                          ),
                                        );
                                      },
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                        return Container(
                                          color: Colors.grey.shade200,
                                          child: const Center(
                                            child: Icon(
                                                Icons.broken_image_outlined,
                                                color: Colors.grey,
                                                size: 40),
                                          ),
                                        );
                                      },
                                    ),
                                    Positioned(
                                      top: 10,
                                      right: 10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: statusInfo.color,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          statusInfo.text,
                                          style: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${data['typeMobil'] ?? '-'} (${data['platNomor'] ?? '-'})',
                                          style: GoogleFonts.poppins(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.grey.shade200,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  "Tujuan: ${data['tujuan'] ?? '-'}",
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              const Icon(
                                                Icons.calendar_today,
                                                size: 16,
                                                color: Colors.grey,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                formattedDate,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 14,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (status == 'approved')
                                    const SizedBox(width: 8),
                                  if (status == 'approved')
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF009688)
                                            // ignore: deprecated_member_use
                                            .withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.arrow_forward_ios,
                                        color: Color(0xFF009688),
                                        size: 18,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showActivityDetailDialog(
      BuildContext context, Map<String, dynamic> data, String docId) {
    _fotoKunci = null;
    _fotoMobil = null;
    _fotoKunciUploaded = false;
    _fotoMobilUploaded = false;
    _uploadError = null;

    final tanggal = (data['tanggal'] as String?) ?? '';
    final parsedDate = DateTime.tryParse(tanggal);
    final formattedDate =
        parsedDate != null ? DateFormat('dd/MM/yyyy').format(parsedDate) : '-';

    showDialog(
      context: context,
      builder: (dialogPageContext) {
        return StatefulBuilder(
          builder: (dialogCtx, setStateDialog) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: LayoutBuilder(builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.minHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Detail Aktivitas',
                                  style: GoogleFonts.poppins(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => Navigator.pop(dialogCtx),
                                  icon: const Icon(Icons.close),
                                  color: Colors.grey,
                                ),
                              ],
                            ),
                            const Divider(height: 30),
                            _buildInfoField('Tanggal', formattedDate),
                            const SizedBox(height: 15),
                            _buildInfoField(
                                'Nama Driver', data['username'] ?? '-'),
                            _buildInfoField(
                                'Plat Nomor', data['platNomor'] ?? '-'),
                            _buildInfoField(
                                'Tipe Mobil', data['typeMobil'] ?? '-'),
                            _buildInfoField(
                                'Merk Mobil', data['merkMobil'] ?? '-'),
                            _buildInfoField(
                                'Keperluan', data['keperluan'] ?? '-'),
                            _buildInfoField('Hub Asal', data['hubAsal'] ?? '-'),
                            _buildInfoField('Tujuan', data['tujuan'] ?? '-'),
                            const SizedBox(height: 20),
                            Text(
                              'Upload Dokumentasi',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 15),
                            _buildUploadSection(
                              label: 'Foto Serah Terima Kunci',
                              image: _fotoKunci,
                              onPressed: () async {
                                await _pickImage(true, setStateDialog);
                              },
                              uploaded: _fotoKunciUploaded,
                            ),
                            const SizedBox(height: 20),
                            _buildUploadSection(
                              label: 'Foto Kondisi Akhir Mobil',
                              image: _fotoMobil,
                              onPressed: () async {
                                await _pickImage(false, setStateDialog);
                              },
                              uploaded: _fotoMobilUploaded,
                            ),
                            const SizedBox(height: 30),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF3AB2FF),
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 15),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () async {
                                  // No tab controller navigation needed anymore
                                  await _handleSelesai(
                                      dialogCtx, data, docId, setStateDialog);
                                },
                                child: Text(
                                  'Selesaikan Perjalanan',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                            if (_uploadError != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 15.0),
                                child: Text(
                                  _uploadError!,
                                  style: GoogleFonts.poppins(
                                    color: Colors.red,
                                    fontSize: 14,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInfoField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildUploadSection({
    required String label,
    File? image,
    required VoidCallback onPressed,
    required bool uploaded,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: onPressed,
          child: Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: uploaded ? Colors.green : Colors.grey.shade400,
                width: uploaded ? 2 : 1,
              ),
            ),
            child: image != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Image.file(image, fit: BoxFit.cover),
                  )
                : Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          uploaded
                              ? Icons.check_circle
                              : Icons.cloud_upload_outlined,
                          color: uploaded ? Colors.green : Colors.grey.shade600,
                          size: 40,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          uploaded ? 'Foto Terupload' : 'Ketuk untuk Upload',
                          style: GoogleFonts.poppins(
                            color:
                                uploaded ? Colors.green : Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class StatusInfo {
  final String text;
  final Color color;
  StatusInfo({required this.text, required this.color});
}

class _SearchBarWidget extends StatelessWidget {
  final TextEditingController controller;
  const _SearchBarWidget({required this.controller});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: 'Cari aktivitas (Tujuan, Tipe, Plat)...',
        hintStyle: GoogleFonts.poppins(color: Colors.grey.shade500),
        prefixIcon: Icon(Icons.search, color: Colors.grey.shade500),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(25),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(25),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(25),
          borderSide: BorderSide(color: Theme.of(context).primaryColor),
        ),
      ),
      style: GoogleFonts.poppins(),
    );
  }
}
