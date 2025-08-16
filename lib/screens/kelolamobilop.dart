// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'form_input_mobil.dart';

class KelolaMobilOperator extends StatefulWidget {
  const KelolaMobilOperator({super.key});

  @override
  State<KelolaMobilOperator> createState() => _KelolaMobilOperatorState();
}

class _KelolaMobilOperatorState extends State<KelolaMobilOperator>
    with SingleTickerProviderStateMixin {
  // ignore: prefer_final_fields
  String _userRole = 'operator';
  String _searchQuery = '';
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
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
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _fetchUserRole() async {
    // Implementasi role fetching Anda
  }

  void _updateSearchQuery(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
    });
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
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF3AB2FF), Color(0xFF2C8ED6)],
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Column(
                      children: [
                        _buildHeader(size),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Container(
                            height: 50,
                            decoration: BoxDecoration(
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
                                      _SearchBar(onChanged: _updateSearchQuery),
                                ),
                                Expanded(
                                  child: _MobilTabBarView(
                                    userRole: _userRole,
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
        floatingActionButton: _isLoading
            ? null
            : AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _animationController.value,
                    child: FloatingActionButton.extended(
                      heroTag: 'add',
                      backgroundColor: const Color(0xFF4CAF50),
                      onPressed: () {
                        Navigator.push(
                          context,
                          PageRouteBuilder(
                            pageBuilder: (_, __, ___) => const FormInputMobil(),
                            transitionDuration:
                                const Duration(milliseconds: 500),
                            transitionsBuilder: (_, animation, __, child) {
                              return FadeTransition(
                                opacity: animation,
                                child: child,
                              );
                            },
                          ),
                        ).then((_) {
                          // Refresh state when returning from form
                          setState(() {});
                        });
                      },
                      icon: const Icon(Icons.add, color: Colors.white),
                      label: const Text('Tambah Mobil',
                          style: TextStyle(color: Colors.white)),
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
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          Text(
            'Kelola Mobil',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          GestureDetector(
            onTap: () {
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
                } else if (kondisi == 'terpakai' ||
                    kondisi == 'perawatan' ||
                    kondisi == 'pending') {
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
}

class _MobilTabBarView extends StatelessWidget {
  final String userRole;
  final String searchQuery;
  const _MobilTabBarView({required this.userRole, required this.searchQuery});

  @override
  Widget build(BuildContext context) {
    return TabBarView(
      children: [
        _MobilList(userRole: userRole, searchQuery: searchQuery, filter: null),
        _MobilList(
            userRole: userRole,
            searchQuery: searchQuery,
            filter: const ['terpakai', 'perawatan', 'pending']),
        _MobilList(
            userRole: userRole,
            searchQuery: searchQuery,
            filter: const ['tersedia']),
      ],
    );
  }
}

class _MobilList extends StatelessWidget {
  final String userRole;
  final String searchQuery;
  final List<String>? filter;

  const _MobilList({
    required this.userRole,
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

              final isTersedia = kondisi == 'tersedia';
              final isRejected = kondisi == 'rejected';
              final isEditable = isTersedia || isRejected;
              final isTerpakai = kondisi == 'terpakai';
              String carImageUrl =
                  _getCarImageUrl(merk.toString().toLowerCase());
              final statusInfo = _getStatusInfo(kondisi);

              return AnimationConfiguration.staggeredList(
                position: index,
                duration: const Duration(milliseconds: 500),
                child: SlideAnimation(
                  verticalOffset: 50,
                  child: FadeInAnimation(
                    child: Opacity(
                      opacity: isTerpakai ? 0.6 : 1.0,
                      child: GestureDetector(
                        onTap: isTerpakai
                            ? null
                            : (isEditable && userRole == 'operator'
                                ? () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => FormInputMobil(
                                          docId: doc.id,
                                          initialData: data,
                                        ),
                                      ),
                                    );
                                  }
                                : () {
                                    _showDetailDialog(context, data);
                                  }),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: isTerpakai
                                ? Colors.grey.shade200
                                : Colors.white,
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
                                    image:
                                        CachedNetworkImageProvider(carImageUrl),
                                    fit: BoxFit.cover,
                                    colorFilter: isTerpakai
                                        ? const ColorFilter.mode(
                                            Colors.grey, BlendMode.saturation)
                                        : null,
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
                                    Row(
                                      children: [
                                        if (!isTerpakai) ...[
                                          if (isEditable &&
                                              userRole == 'operator')
                                            _buildActionButton(
                                              icon: Icons.edit,
                                              color: Colors.blue,
                                              onPressed: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) =>
                                                        FormInputMobil(
                                                      docId: doc.id,
                                                      initialData: data,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          if (userRole == 'operator')
                                            _buildActionButton(
                                              icon: Icons.delete,
                                              color: Colors.red,
                                              onPressed: () async {
                                                final confirm =
                                                    await _showDeleteConfirmation(
                                                        context);
                                                if (confirm == true) {
                                                  await FirebaseFirestore
                                                      .instance
                                                      .collection('data_mobil')
                                                      .doc(doc.id)
                                                      .delete();
                                                }
                                              },
                                            ),
                                        ] else ...[
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color:
                                                  Colors.grey.withOpacity(0.2),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Icon(Icons.visibility_off,
                                                color: Colors.grey[600],
                                                size: 20),
                                          ),
                                        ]
                                      ],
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
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildActionButton(
      {required IconData icon,
      required Color color,
      required VoidCallback onPressed}) {
    return Container(
      width: 40,
      height: 40,
      margin: const EdgeInsets.only(left: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: IconButton(
        icon: Icon(icon, color: color, size: 20),
        onPressed: onPressed,
      ),
    );
  }

  Future<bool?> _showDeleteConfirmation(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          'Hapus Mobil',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Yakin ingin menghapus mobil ini?',
          style: GoogleFonts.poppins(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Batal',
              style: GoogleFonts.poppins(),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: Text(
              'Hapus',
              style: GoogleFonts.poppins(
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDetailDialog(BuildContext context, Map<String, dynamic> data) {
    // Implementasi dialog detail Anda
  }

  String _getCarImageUrl(String brand) {
    final imageMap = {
      'mitsubishi':
          'https://i.pinimg.com/1200x/f6/eb/dc/f6ebdcd6f61b2392e640c1c58b3ee900.jpg',
      'hino': 'https://gomotors.net/pics/Hino/hino-500-1221-02.jpg?i',
      'grandmax':
          'https://i.pinimg.com/736x/a0/e1/99/a0e19929219e8126e5b2fc2a3f8eeef7.jpg',
      'toyota':
          'https://i.pinimg.com/originals/c3/89/23/c389238e33a4d33a242c2d3997b835f8.png',
      'daihatsu':
          'https://img.cintamobil.com/2020/04/01/5SgMvJuc/daihatsu-gran-max-pu-spesifikasi-1-a06c.jpg',
    };
    return imageMap[brand.toLowerCase()] ??
        'https://placehold.co/600x400/e2e8f0/e2e8f0?text=Gambar';
  }

  StatusInfo _getStatusInfo(String kondisi) {
    switch (kondisi) {
      case 'tersedia':
        return StatusInfo(text: 'Tersedia', color: Colors.green);
      case 'terpakai':
        return StatusInfo(text: 'Terpakai', color: Colors.grey);
      case 'perawatan':
        return StatusInfo(text: 'Perawatan', color: Colors.red);
      case 'pending':
        return StatusInfo(text: 'Pending', color: Colors.amber);
      case 'rejected':
        return StatusInfo(text: 'Ditolak', color: Colors.red);
      default:
        return StatusInfo(text: 'Unknown', color: Colors.grey);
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
