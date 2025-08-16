// ignore_for_file: deprecated_member_use

import 'dart:io'; // Tambahkan import ini
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:excel/excel.dart' as excel; // Tambahkan import ini
import 'package:path_provider/path_provider.dart'; // Tambahkan import ini
import 'package:permission_handler/permission_handler.dart'; // Tambahkan import ini
import 'package:open_file/open_file.dart'; // Tambahkan import ini
import 'package:device_info_plus/device_info_plus.dart'; // Tambahkan import ini

class ActivityKoordinatorScreen extends StatefulWidget {
  const ActivityKoordinatorScreen({super.key});

  @override
  State<ActivityKoordinatorScreen> createState() =>
      _ActivityKoordinatorScreenState();
}

class _ActivityKoordinatorScreenState extends State<ActivityKoordinatorScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  String _searchText = '';
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _isLoading = true;
  final ScrollController _scrollController = ScrollController();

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
    _scrollController.dispose();
    super.dispose();
  }

  StatusInfo _getStatusInfo(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return StatusInfo(
          text: 'Approved',
          color: Colors.green,
        );
      case 'pending':
        return StatusInfo(
          text: 'Pending',
          color: Colors.amber,
        );
      case 'ditolak':
        return StatusInfo(
          text: 'Ditolak',
          color: Colors.red,
        );
      case 'selesai':
        return StatusInfo(
          text: 'Selesai',
          color: Colors.blue,
        );
      default:
        return StatusInfo(
          text: 'Unknown',
          color: Colors.grey,
        );
    }
  }

  String _getCarImageUrl(String merk) {
    if (merk.toLowerCase().contains('grandmax')) {
      return 'https://i.pinimg.com/736x/a0/e1/99/a0e19929219e8126e5b2fc2a3f8eeef7.jpg';
    } else if (merk.toLowerCase().contains('mitsubishi')) {
      return 'https://i.pinimg.com/1200x/f6/eb/dc/f6ebdcd6f61b2392e640c1c58b3ee900.jpg';
    } else if (merk.toLowerCase().contains('hino')) {
      return 'https://gomotors.net/pics/Hino/hino-500-1221-02.jpg?i';
    } else {
      return 'https://via.placeholder.com/150/CCCCCC/FFFFFF/?Text=Mobil';
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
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
                      colors: [Color(0xFF3AB2FF), Color(0xFF3AB2FF)],
                    ),
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      _buildHeader(size),
                      const SizedBox(height: 10),
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: _buildDashboardSummary(),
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
                                child:
                                    _SearchBar(controller: _searchController),
                              ),
                              Expanded(
                                child: _buildActivityList(),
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
                    heroTag: 'export_activity',
                    backgroundColor: Colors.amber[600],
                    onPressed: _exportToExcel,
                    icon: const Icon(Icons.download),
                    label: const Text('Export Data'),
                  ),
                );
              },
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
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          Text(
            'Activity',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: GestureDetector(
              onTap: () {
                if (mounted) {
                  setState(() {});
                }
              },
              child: const Icon(Icons.refresh, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardSummary() {
    return StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('request_mobil')
            .where('status', isEqualTo: 'approved')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(height: 100),
            );
          }

          final approvedTasks = snapshot.data!.docs.length;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              height: 100,
              child: Row(
                children: [
                  _buildSummaryCard(
                    title: 'Aktivitas Disetujui',
                    value: approvedTasks.toString(),
                    icon: Icons.check_circle_outline,
                    color: Colors.green,
                  ),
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

  Widget _buildActivityList() {
    Query baseQuery = FirebaseFirestore.instance
        .collection('request_mobil')
        .where('status', isEqualTo: 'approved')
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
                  'Tidak ada aktivitas yang disetujui saat ini',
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

        List<DocumentSnapshot> docsToDisplay = snapshot.data!.docs;

        if (_searchText.isNotEmpty) {
          docsToDisplay = docsToDisplay.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final tujuan = (data['tujuan'] ?? '').toString().toLowerCase();
            final type = (data['typeMobil'] ?? '').toString().toLowerCase();
            final plat = (data['platNomor'] ?? '').toString().toLowerCase();
            final driverName =
                (data['username'] ?? '').toString().toLowerCase();
            return tujuan.contains(_searchText) ||
                type.contains(_searchText) ||
                plat.contains(_searchText) ||
                driverName.contains(_searchText);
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
                      ? 'Tidak ada aktivitas approved yang sesuai pencarian'
                      : 'Tidak ada aktivitas approved.',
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
              final merkMobil = data['merkMobil'] ?? '-';
              final carImageUrl = _getCarImageUrl(merkMobil.toString());

              return AnimationConfiguration.staggeredList(
                position: index,
                duration: const Duration(milliseconds: 500),
                child: SlideAnimation(
                  verticalOffset: 50,
                  child: FadeInAnimation(
                    child: GestureDetector(
                      onTap: () {
                        _showActivityDetailDialog(context, data, doc.id);
                      },
                      child: Container(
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
                            Container(
                              height: 120,
                              decoration: BoxDecoration(
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                ),
                                image: DecorationImage(
                                  image: NetworkImage(carImageUrl),
                                  fit: BoxFit.cover,
                                  onError: (exception, stackTrace) =>
                                      const Icon(Icons.broken_image),
                                ),
                              ),
                              alignment: Alignment.topRight,
                              child: Container(
                                margin: const EdgeInsets.all(10),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: statusInfo.color,
                                  borderRadius: BorderRadius.circular(20),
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
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Expanded(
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
                                        Text(
                                          'Driver: ${data['username'] ?? '-'}',
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.black54,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Container(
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
                                                  overflow:
                                                      TextOverflow.ellipsis,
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
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF009688)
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
    final tanggal = (data['tanggal'] as String?) ?? '';
    final parsedDate = DateTime.tryParse(tanggal);
    final formattedDate =
        parsedDate != null ? DateFormat('dd/MM/yyyy').format(parsedDate) : '-';

    showDialog(
      context: context,
      builder: (dialogPageContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: LayoutBuilder(builder: (context, constraints) {
              return SingleChildScrollView(
                controller: _scrollController,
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
                              'Detail Activity Driver',
                              style: GoogleFonts.poppins(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(dialogPageContext),
                              icon: const Icon(Icons.close),
                              color: Colors.grey,
                            ),
                          ],
                        ),
                        const Divider(height: 30),
                        _buildInfoField('Tanggal Pengajuan', formattedDate),
                        const SizedBox(height: 15),
                        _buildInfoField('Nama Driver', data['username'] ?? '-'),
                        _buildInfoField('Plat Nomor', data['platNomor'] ?? '-'),
                        _buildInfoField('Tipe Mobil', data['typeMobil'] ?? '-'),
                        _buildInfoField('Merk Mobil', data['merkMobil'] ?? '-'),
                        _buildInfoField('Keperluan', data['keperluan'] ?? '-'),
                        _buildInfoField('Hub Asal', data['hubAsal'] ?? '-'),
                        _buildInfoField('Tujuan', data['tujuan'] ?? '-'),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(dialogPageContext),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey.shade300,
                              foregroundColor: Colors.black87,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Tutup',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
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

  // === FUNGSI PERMISSION & EXPORT ===
  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      try {
        var androidInfo = await DeviceInfoPlugin().androidInfo;
        var sdkInt = androidInfo.version.sdkInt;
        debugPrint('Android SDK: $sdkInt');

        PermissionStatus status;
        if (sdkInt >= 30) {
          status = await Permission.manageExternalStorage.request();
          if (!status.isGranted) {
            status = await Permission.storage.request();
          }
        } else {
          status = await Permission.storage.request();
        }

        debugPrint('Storage Permission Status: $status');

        if (status.isGranted) {
          return true;
        } else if (status.isPermanentlyDenied) {
          _showPermissionDialog();
          return false;
        } else if (status.isDenied) {
          _showPermissionRationaleDialog();
          return false;
        }
      } catch (e) {
        debugPrint('Error requesting storage permission: $e');
        _showSnackBar('Gagal meminta izin penyimpanan: $e', Colors.red);
        return false;
      }
    }
    return true;
  }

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
              openAppSettings();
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
              _requestStoragePermission();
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
        return;
      }

      // Fetch all approved activities
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('request_mobil')
          .where('status', isEqualTo: 'approved')
          .orderBy('timestamp', descending: true)
          .get();

      if (querySnapshot.docs.isEmpty) {
        if (mounted) Navigator.pop(context); // Close loading dialog
        _showSnackBar(
            'Tidak ada data aktivitas untuk diekspor.', Colors.orange);
        return;
      }

      // Create Excel workbook
      var excelFile = excel.Excel.createExcel();
      excel.Sheet sheetObject = excelFile['Sheet1'];

      // Add headers
      List<String> headers = [
        'No',
        'Tanggal Pengajuan',
        'Nama Driver',
        'Plat Nomor',
        'Tipe Mobil',
        'Merk Mobil',
        'Keperluan',
        'Hub Asal',
        'Tujuan',
        'Status'
      ];

      for (int i = 0; i < headers.length; i++) {
        var cell = sheetObject.cell(
            excel.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
        cell.value = excel.TextCellValue(headers[i]);
      }

      // Add data rows
      for (int i = 0; i < querySnapshot.docs.length; i++) {
        var doc = querySnapshot.docs[i];
        var data = doc.data() as Map<String, dynamic>;

        // Format tanggal
        String tanggalString = '-';
        final dynamic rawTanggal = data['timestamp'];

        if (rawTanggal != null) {
          DateTime? date;
          if (rawTanggal is Timestamp) {
            date = rawTanggal.toDate();
          } else if (rawTanggal is String) {
            try {
              date = DateTime.tryParse(rawTanggal);
            } catch (e) {
              debugPrint('Error parsing tanggal: $e');
            }
          }
          if (date != null) {
            tanggalString = DateFormat('dd/MM/yyyy HH:mm').format(date);
          }
        }

        List<dynamic> rowValues = [
          i + 1,
          tanggalString,
          data['username'] ?? '-',
          data['platNomor'] ?? '-',
          data['typeMobil'] ?? '-',
          data['merkMobil'] ?? '-',
          data['keperluan'] ?? '-',
          data['hubAsal'] ?? '-',
          data['tujuan'] ?? '-',
          data['status'] ?? '-'
        ];

        for (int j = 0; j < rowValues.length; j++) {
          var cell = sheetObject.cell(excel.CellIndex.indexByColumnRow(
              columnIndex: j, rowIndex: i + 1));
          dynamic value = rowValues[j];
          if (value is int) {
            cell.value = excel.IntCellValue(value);
          } else if (value is String) {
            cell.value = excel.TextCellValue(value);
          } else if (value is double) {
            cell.value = excel.DoubleCellValue(value);
          } else if (value is bool) {
            cell.value = excel.BoolCellValue(value);
          } else {
            cell.value = excel.TextCellValue(value.toString());
          }
        }
      }

      // Auto-fit columns (approximate)
      for (int i = 0; i < headers.length; i++) {
        sheetObject.setColumnWidth(i, 20);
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
          'Data_Aktivitas_${DateTime.now().millisecondsSinceEpoch}.xlsx';

      if (Platform.isAndroid) {
        directory = await getExternalStorageDirectory();
        directory ??= await getApplicationDocumentsDirectory();
      } else {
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

  // Fungsi loading dialog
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
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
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
}

class StatusInfo {
  final String text;
  final Color color;
  StatusInfo({required this.text, required this.color});
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
  });

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 7,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: 'Cari (Tujuan, Tipe, Plat, Driver)...',
          hintStyle: GoogleFonts.poppins(
            fontSize: 14,
            color: Colors.grey,
          ),
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
        style: GoogleFonts.poppins(fontSize: 14),
      ),
    );
  }
}
