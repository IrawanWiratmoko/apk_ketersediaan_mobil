import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

class ActivityOperatorScreen extends StatefulWidget {
  const ActivityOperatorScreen({super.key});

  @override
  State<ActivityOperatorScreen> createState() => _ActivityOperatorScreenState();
}

class _ActivityOperatorScreenState extends State<ActivityOperatorScreen>
    with SingleTickerProviderStateMixin {
  // File? _fotoKunci; // Dihapus
  // File? _fotoMobil; // Dihapus
  // String? _uploadError; // Dihapus
  // bool _fotoKunciUploaded = false; // Dihapus
  // bool _fotoMobilUploaded = false; // Dihapus
  // BuildContext? _dialogContext; // Dihapus

  final TextEditingController _searchController = TextEditingController();
  String _searchText = '';
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _isLoading = true;
  final ScrollController _scrollController =
      ScrollController(); // Mungkin tidak terlalu krusial jika dialog disederhanakan

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) {
        // Ditambahkan mounted check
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

  // Future<void> _pickImage(bool isKunci) async { ... } // Dihapus
  // Future<String> _convertToBase64(File file) async { ... } // Dihapus
  // Future<void> _handleSelesai(...) async { ... } // Dihapus

  StatusInfo _getStatusInfo(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return StatusInfo(
          text: 'Approved',
          color: Colors.green,
        );
      // Kasus lain mungkin tidak relevan jika hanya 'approved' yang ditampilkan,
      // tapi bisa disimpan untuk keamanan jika ada data tidak terfilter sementara.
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
    // final currentUser = FirebaseAuth.instance.currentUser; // Tidak digunakan lagi untuk query utama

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
                      const SizedBox(height: 10),
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child:
                            _buildDashboardSummary(), // Summary akan disederhanakan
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
                                // MODIFIED: Removed TabBarView, directly using _buildActivityList
                                child:
                                    _buildActivityList(), // Tanpa parameter filter status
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
      color: const Color(0xFF3AB2FF), // Latar belakang loading
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 150, // Ukuran animasi Lottie
              width: 150,
              child: Lottie.network(
                'https://lottie.host/aafc5722-0e09-4f0b-bcb0-1c8704c02c8b/ZiExaWL9zB.json', // URL animasi Lottie
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Loading...', // Teks loading
              style: GoogleFonts.poppins(
                // Gaya teks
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
              fontSize: 20, // Ukuran font disesuaikan
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          Container(
            // Refresh button
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              // ignore: deprecated_member_use
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: GestureDetector(
              onTap: () {
                if (mounted) {
                  setState(() {}); // Panggil setState untuk refresh stream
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
    // MODIFIED: Query dan summary disederhanakan, hanya untuk 'approved'
    return StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('request_mobil')
            .where('status', isEqualTo: 'approved') // Hanya status 'approved'
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(height: 100), // Placeholder saat loading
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
                    // Hanya satu card untuk aktivitas yang disetujui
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

  // MODIFIED: Dihapus parameter {String? filter}, query diubah
  Widget _buildActivityList() {
    Query baseQuery = FirebaseFirestore.instance
        .collection('request_mobil')
        .where('status', isEqualTo: 'approved') // Selalu filter 'approved'
        .orderBy('timestamp', descending: true);

    return StreamBuilder<QuerySnapshot>(
      stream: baseQuery.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: Lottie.network(
              // Animasi loading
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
                  // Animasi jika tidak ada data
                  'https://lottie.host/7c493a1e-65de-4f2b-aa7d-6bca0d39187f/aRp2DzfaP1.json',
                  width: 200,
                  height: 200,
                ),
                const SizedBox(height: 16),
                Text(
                  'Tidak ada aktivitas yang disetujui saat ini', // Pesan jika kosong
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
            final driverName = (data['username'] ?? '')
                .toString()
                .toLowerCase(); // Tambah pencarian nama driver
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
                  'https://lottie.host/7c493a1e-65de-4f2b-aa7d-6bca0d39187f/aRp2DzfaP1.json', // Your Lottie animation URL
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

              final status = (data['status'] ?? '')
                  .toString(); // Seharusnya selalu 'approved'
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
                        // Selalu panggil _showActivityDetailDialog karena hanya item 'approved' yang ada
                        _showActivityDetailDialog(context, data, doc.id);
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
                                      const Icon(
                                          Icons.broken_image), // Handle error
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
                                  color: statusInfo
                                      .color, // Akan selalu hijau (approved)
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  statusInfo.text, // Akan selalu "Approved"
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
                                          // Menampilkan Tipe Mobil dan Plat Nomor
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
                                          // Menampilkan Nama Driver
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
                                          // Baris untuk Tujuan dan Tanggal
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
                                                    fontSize:
                                                        14, // Ukuran font disesuaikan
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Icon(
                                              // Ikon kalender
                                              Icons.calendar_today,
                                              size: 16,
                                              color: Colors.grey,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              // Tanggal format
                                              formattedDate,
                                              style: GoogleFonts.poppins(
                                                fontSize:
                                                    14, // Ukuran font disesuaikan
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    // Ikon panah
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
    // Tidak perlu lagi reset state foto karena fitur upload dihilangkan
    // _fotoKunci = null; ...dst.

    final tanggal = (data['tanggal'] as String?) ?? '';
    final parsedDate = DateTime.tryParse(tanggal);
    final formattedDate =
        parsedDate != null ? DateFormat('dd/MM/yyyy').format(parsedDate) : '-';

    showDialog(
      context: context,
      builder: (dialogPageContext) {
        // Tidak perlu StatefulBuilder jika tidak ada state internal dialog yang berubah
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: LayoutBuilder(builder: (context, constraints) {
              return SingleChildScrollView(
                controller:
                    _scrollController, // Masih bisa berguna jika konten panjang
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
                              'Detail Activity Driver', // Judul dialog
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

                        // Bagian Upload Dokumentasi Dihilangkan
                        // Text('Upload Dokumentasi', ...),
                        // _buildUploadSection(...),

                        // Tombol Selesaikan Perjalanan Dihilangkan
                        // SizedBox(width: double.infinity, child: ElevatedButton(...)),

                        // Pesan error upload dihilangkan
                        // if (_uploadError != null) ...

                        // Tombol Kembali/Tutup jika diperlukan (atau cukup IconButton close di atas)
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

  // _showCompletedActivityDialog(...) // Dihapus karena tidak relevan lagi

  Widget _buildInfoField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12, // Ukuran font disesuaikan
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 16, // Ukuran font disesuaikan
            fontWeight: FontWeight.w500, // Bobot font disesuaikan
          ),
        ),
        const SizedBox(height: 10), // Spasi antar field
      ],
    );
  }

  // _buildUploadSection(...) // Dihapus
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
        borderRadius: BorderRadius.circular(12), // Radius border
        boxShadow: [
          BoxShadow(
            // ignore: deprecated_member_use
            color: Colors.grey.withOpacity(0.1), // Warna shadow
            blurRadius: 7, // Radius blur shadow
            offset: const Offset(0, 3), // Posisi shadow
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: 'Cari (Tujuan, Tipe, Plat, Driver)...', // Hint text diubah
          hintStyle: GoogleFonts.poppins(
            // Gaya hint text
            fontSize: 14,
            color: Colors.grey,
          ),
          prefixIcon:
              const Icon(Icons.search, color: Colors.grey), // Ikon search
          border: InputBorder.none, // Menghilangkan border default
          contentPadding: const EdgeInsets.symmetric(
            // Padding konten
            horizontal: 16,
            vertical: 14,
          ),
        ),
        style: GoogleFonts.poppins(fontSize: 14), // Gaya teks input
      ),
    );
  }
}
