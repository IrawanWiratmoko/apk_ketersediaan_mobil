import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:excel/excel.dart' as excel;
import 'package:lottie/lottie.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:open_file/open_file.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:cached_network_image/cached_network_image.dart'; // Add this import for CachedNetworkImageProvider

class CekMobilScreen extends StatefulWidget {
  const CekMobilScreen({super.key});

  @override
  State<CekMobilScreen> createState() => _CekMobilScreenState();
}

class _CekMobilScreenState extends State<CekMobilScreen>
    with SingleTickerProviderStateMixin {
  String _searchQuery = '';
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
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

    // Simulating loading time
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

  void _updateSearchQuery(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
    });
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

      // Fetch all mobil data
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('data_mobil')
          .orderBy('createdAt', descending: false)
          .get();

      if (querySnapshot.docs.isEmpty) {
        if (mounted) Navigator.pop(context); // Close loading dialog
        _showSnackBar('Tidak ada data mobil untuk diekspor.', Colors.orange);
        return;
      }

      // Create Excel workbook
      var excelFile = excel.Excel.createExcel();
      excel.Sheet sheetObject = excelFile['Sheet1'];

      // Add headers
      List<String> headers = [
        'No',
        'Merk',
        'Tipe',
        'Plat Nomor',
        'Tanggal Masuk',
        'Kondisi'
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

        // Format tanggal jika ada
        String tanggalMasukString = '-';
        final dynamic rawTanggalMasuk = data['tanggalMasuk'];

        if (rawTanggalMasuk != null) {
          DateTime? date;
          if (rawTanggalMasuk is Timestamp) {
            date = rawTanggalMasuk.toDate();
          } else if (rawTanggalMasuk is String) {
            try {
              // Attempt to parse string as DateTime. Assuming 'DD/MM/YYYY' or 'YYYY-MM-DD'
              List<String> parts = rawTanggalMasuk.split('/');
              if (parts.length == 3) {
                // Assuming DD/MM/YYYY format
                date = DateTime.tryParse(
                    '${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}');
              } else {
                // Try parsing as ISO 8601 or other common formats
                date = DateTime.tryParse(rawTanggalMasuk);
              }
            } catch (e) {
              debugPrint('Error parsing tanggalMasuk string: $e');
              // If parsing fails, keep it as '-'
            }
          }

          if (date != null) {
            tanggalMasukString =
                '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
          }
        }

        List<dynamic> rowValues = [
          i + 1,
          data['merkMobil'] ?? '-',
          data['typeMobil'] ?? '-',
          data['platNomor'] ?? '-',
          tanggalMasukString,
          data['kondisi'] ?? '-',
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
          'Data_Mobil_${DateTime.now().millisecondsSinceEpoch}.xlsx';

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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return DefaultTabController(
      length: 3,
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
                        _buildHeader(size),

                        // Tabs
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Container(
                            height: 50,
                            decoration: BoxDecoration(
                              // ignore: deprecated_member_use
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: TabBar(
                              indicator: BoxDecoration(
                                borderRadius: BorderRadius.circular(25),
                                color: Colors.white,
                              ),
                              labelColor: const Color(0xFF3AB2FF),
                              unselectedLabelColor: Colors.white,
                              tabs: const [
                                Tab(text: 'All'),
                                Tab(text: 'Terpakai'),
                                Tab(text: 'Tersedia'),
                              ],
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
                                  child:
                                      _SearchBar(onChanged: _updateSearchQuery),
                                ),
                                Expanded(
                                  child: _MobilTabBarView(
                                    searchQuery: _searchQuery,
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
        // Ganti kode floatingActionButton yang ada dengan:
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
                      onPressed: _exportToExcel, // Panggil fungsi export
                      icon: const Icon(Icons.download),
                      label: const Text('Export Data'),
                    ),
                  );
                },
              ),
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
            'Cek Mobil',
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
                // ignore: deprecated_member_use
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
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream:
              FirebaseFirestore.instance.collection('data_mobil').snapshots(),
          builder: (context, snapshot) {
            int total = 0;
            int tersedia = 0;
            int terpakai = 0;

            if (snapshot.hasData) {
              final docs = snapshot.data!.docs;
              total = docs.length;

              for (var doc in docs) {
                final kondisi = (doc['kondisi'] ?? '').toString().toLowerCase();
                if (kondisi == 'tersedia') {
                  tersedia++;
                } else if (kondisi == 'terpakai' || kondisi == 'perawatan') {
                  terpakai++;
                }
              }
            }

            return Row(
              children: [
                _buildSummaryCard(
                  title: 'Total',
                  value: total.toString(),
                  icon: Icons.directions_car,
                  color: Colors.blue,
                ),
                const SizedBox(width: 15),
                _buildSummaryCard(
                  title: 'Tersedia',
                  value: tersedia.toString(),
                  icon: Icons.check_circle,
                  color: Colors.green,
                ),
                const SizedBox(width: 15),
                _buildSummaryCard(
                  title: 'Terpakai',
                  value: terpakai.toString(),
                  icon: Icons.access_time,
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
}

class _MobilTabBarView extends StatelessWidget {
  final String searchQuery;
  const _MobilTabBarView({required this.searchQuery});

  @override
  Widget build(BuildContext context) {
    return TabBarView(
      children: [
        _MobilList(searchQuery: searchQuery, filter: null),
        _MobilList(
            searchQuery: searchQuery,
            filter: const ['terpakai', 'perawatan', 'pending']),
        _MobilList(searchQuery: searchQuery, filter: const ['tersedia']),
      ],
    );
  }
}

class _MobilList extends StatelessWidget {
  final String searchQuery;
  final List<String>? filter;

  const _MobilList({
    required this.searchQuery,
    required this.filter,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('data_mobil')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(
            child: Lottie.network(
              'https://assets1.lottiefiles.com/packages/lf20_p8bfn5to.json',
              width: 100,
              height: 100,
            ),
          );
        }

        var docs = snapshot.data!.docs;

        if (filter != null) {
          docs = docs
              .where((doc) => filter!
                  .contains((doc['kondisi'] ?? '').toString().toLowerCase()))
              .toList();
        }

        if (searchQuery.isNotEmpty) {
          docs = docs.where((doc) {
            final data = doc.data();
            final merk = (data['merkMobil'] ?? '').toString().toLowerCase();
            final tipe = (data['typeMobil'] ?? '').toString().toLowerCase();
            final plat = (data['platNomor'] ?? '').toString().toLowerCase();
            return merk.contains(searchQuery) ||
                tipe.contains(searchQuery) ||
                plat.contains(searchQuery);
          }).toList();
        }

        if (docs.isEmpty) {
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
                  'Belum ada data',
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

        return AnimationLimiter(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();

              final merk = data['merkMobil'] ?? '-';
              final tipe = data['typeMobil'] ?? '-';
              final kondisi = data['kondisi']?.toString().toLowerCase() ?? '-';

              // Select car image based on merk (brand)
              String carImageUrl =
                  _getCarImageUrl(merk.toString().toLowerCase());

              // Determine status color and text
              final statusInfo = _getStatusInfo(kondisi);

              return AnimationConfiguration.staggeredList(
                position: index,
                duration: const Duration(milliseconds: 500),
                child: SlideAnimation(
                  verticalOffset: 50,
                  child: FadeInAnimation(
                    child: GestureDetector(
                      onTap: () {
                        _showDetailDialog(context, data);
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
                            // Car Image and Status
                            Container(
                              height: 120,
                              decoration: BoxDecoration(
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                ),
                                image: DecorationImage(
                                  image:
                                      CachedNetworkImageProvider(carImageUrl),
                                  fit: BoxFit.cover,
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

                            // Car details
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
                                          '$merk / $tipe',
                                          style: GoogleFonts.poppins(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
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
                                                data['platNomor'] ?? '-',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  // View detail button
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF3AB2FF)
                                          // ignore: deprecated_member_use
                                          .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: IconButton(
                                      icon: const Icon(Icons.visibility,
                                          color: Color(0xFF3AB2FF), size: 20),
                                      onPressed: () {
                                        _showDetailDialog(context, data);
                                      },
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

  void _showDetailDialog(BuildContext context, Map<String, dynamic> data) {
    final kondisi = data['kondisi']?.toString().toLowerCase() ?? '-';
    final statusInfo = _getStatusInfo(kondisi);
    final merk = data['merkMobil'] ?? '-';
    final carImageUrl = _getCarImageUrl(merk.toString().toLowerCase());

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            width: MediaQuery.of(context).size.width * 0.9,
            constraints: const BoxConstraints(maxHeight: 600),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header dengan gambar mobil
                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                    image: DecorationImage(
                      image: CachedNetworkImageProvider(carImageUrl),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          // ignore: deprecated_member_use
                          Colors.black.withOpacity(0.3),
                        ],
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Close button
                        Positioned(
                          top: 16,
                          right: 16,
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                // ignore: deprecated_member_use
                                color: Colors.black.withOpacity(0.5),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                        // Status badge
                        Positioned(
                          top: 16,
                          left: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: statusInfo.color,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  // ignore: deprecated_member_use
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              statusInfo.text,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        // Title di bagian bawah gambar
                        Positioned(
                          bottom: 16,
                          left: 16,
                          right: 16,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${data['merkMobil'] ?? '-'} ${data['typeMobil'] ?? '-'}',
                                style: GoogleFonts.poppins(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                      // ignore: deprecated_member_use
                                      color: Colors.black.withOpacity(0.5),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  // ignore: deprecated_member_use
                                  color: Colors.white.withOpacity(0.9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  data['platNomor'] ?? '-',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Content area
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Informasi Utama
                        Text(
                          'Informasi Kendaraan',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 12),

                        _buildDetailCard(
                          icon: Icons.event,
                          label: 'Tanggal Masuk',
                          value: data['tanggalMasuk'] ?? '-',
                          color: Colors.blue,
                        ),
                        const SizedBox(height: 12),

                        _buildDetailCard(
                          icon: Icons.branding_watermark,
                          label: 'Merk',
                          value: data['merkMobil'] ?? '-',
                          color: Colors.blue,
                        ),
                        const SizedBox(height: 12),

                        _buildDetailCard(
                          icon: Icons.category_rounded,
                          label: 'Tipe',
                          value: data['typeMobil'] ?? '-',
                          color: Colors.blue,
                        ),
                        const SizedBox(height: 12),

                        _buildDetailCard(
                          icon: Icons.info_outline,
                          label: 'Status',
                          value: statusInfo.text,
                          color: statusInfo.color,
                          isStatus: true,
                        ),
                      ],
                    ),
                  ),
                ),

                // Action buttons
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          style: TextButton.styleFrom(
                            backgroundColor: Colors.grey.shade200,
                            foregroundColor: Colors.grey.shade700,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Tutup',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w500,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    bool isStatus = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          // ignore: deprecated_member_use
          color: color.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            // ignore: deprecated_member_use
            color: Colors.grey.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              // ignore: deprecated_member_use
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isStatus ? color : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getCarImageUrl(String brand) {
    // Return different placeholder images based on car brand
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

  StatusInfo _getStatusInfo(String kondisi) {
    switch (kondisi) {
      case 'tersedia':
        return StatusInfo(
          text: 'Tersedia',
          color: Colors.green,
        );
      case 'terpakai':
        return StatusInfo(
          text: 'Terpakai',
          color: Colors.red,
        );
      case 'perawatan':
        return StatusInfo(
          text: 'Perawatan',
          color: Colors.red,
        );
      case 'pending':
        return StatusInfo(
          text: 'Pending',
          color: Colors.amber,
        );
      case 'rejected':
        return StatusInfo(
          text: 'Ditolak',
          color: Colors.red,
        );
      default:
        return StatusInfo(
          text: 'Unknown',
          color: Colors.grey,
        );
    }
  }
}

class StatusInfo {
  final String text;
  final Color color;

  StatusInfo({required this.text, required this.color});
}

class _SearchBar extends StatelessWidget {
  final Function(String) onChanged;
  const _SearchBar({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            // ignore: deprecated_member_use
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: TextField(
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: 'Cari berdasarkan merk, tipe, atau plat',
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
}
