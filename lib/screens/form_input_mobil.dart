// File: lib/screens/form_input_mobil.dart (Fungsi Penuh)

// ignore_for_file: deprecated_member_use, avoid_print, prefer_final_fields, avoid_init_to_null

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
// ignore: unused_import
import 'package:lottie/lottie.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math';
import 'dart:developer' as developer; // Import untuk developer.log

class FormInputMobil extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic>? initialData;

  const FormInputMobil({super.key, this.docId, this.initialData});

  @override
  State<FormInputMobil> createState() => _FormInputMobilState();
}

class _FormInputMobilState extends State<FormInputMobil>
    with SingleTickerProviderStateMixin {
  final _platController = TextEditingController();
  final _tanggalController = TextEditingController();
  String? _selectedType;
  String? _selectedMerk;
  String? _selectedKondisi;
  late AnimationController _animationController;
  bool _isEditing = false;

  // State management
  bool _isLoading = true;
  List<String> _tipeMobilItems = [];
  List<String> _merkMobilItems = [];

  // Variabel untuk menyimpan data kompatibilitas tipe mobil dan merek
  Map<String, List<String>> _typeBrandCompatibility = {};

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _loadDataAndInitialize();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        _animationController.forward();
      }
    });
  }

  /// Fungsi terpusat untuk memuat data dan inisialisasi
  Future<void> _loadDataAndInitialize() async {
    setState(() => _isLoading = true);
    try {
      await Future.wait([
        _fetchTipeMobil(),
        _fetchTypeBrandCompatibility(), // Panggil fungsi untuk mengambil data kompatibilitas
      ]);

      // Initial fetch untuk _merkMobilItems (semua merek jika tidak ada tipe awal yang dipilih)
      List<String> initialMerkItems = await _fetchMerkMobil();
      if (mounted) {
        setState(() {
          _merkMobilItems = initialMerkItems;
        });
      }

      if (widget.initialData != null && mounted) {
        _isEditing = true;
        final d = widget.initialData!;
        _platController.text = d['platNomor'] ?? '';
        _tanggalController.text = d['tanggalMasuk'] ?? '';
        _selectedKondisi = d['kondisi']?.toString().toLowerCase();

        final initialType = d['typeMobil'];
        if (_tipeMobilItems.contains(initialType)) {
          _selectedType = initialType;
          // Re-fetch merek yang kompatibel untuk tipe awal jika sedang mengedit
          List<String> compatibleMerkItems =
              await _fetchMerkMobil(forType: initialType);
          if (mounted) {
            setState(() {
              _merkMobilItems = compatibleMerkItems;
            });
          }
        }

        final initialMerk = d['merkMobil'];
        // Memastikan merk awal ada di daftar merk yang tersedia
        if (_merkMobilItems.contains(initialMerk)) {
          _selectedMerk = initialMerk;
        }
      }
    } catch (e) {
      developer.log("Error during data initialization: $e",
          name: 'FormInputMobil');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat data awal: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Fungsi untuk memuat data kompatibilitas tipe mobil dan merek
  Future<void> _fetchTypeBrandCompatibility() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('car_type_brand_compatibility')
          .get();
      if (mounted) {
        _typeBrandCompatibility.clear();
        for (var doc in snapshot.docs) {
          if (doc.data().containsKey('type')) {
            final type = doc['type'] as String?;
            List<String>? compatibleBrands;
            final rawBrands = doc['compatible_brands'];

            // Pengecekan tipe yang lebih kuat untuk 'compatible_brands'
            if (rawBrands is List) {
              compatibleBrands = rawBrands.map((e) => e.toString()).toList();
            } else {
              developer.log(
                  'Document ${doc.id} has "compatible_brands" field but it is not a List. Value: $rawBrands',
                  name: 'FormInputMobil');
            }

            if (type != null && compatibleBrands != null) {
              _typeBrandCompatibility[type] = compatibleBrands;
            }
          } else {
            developer.log(
                'Document ${doc.id} in car_type_brand_compatibility is missing "type" field.',
                name: 'FormInputMobil');
          }
        }
        developer.log('Fetched compatibility: $_typeBrandCompatibility',
            name: 'FormInputMobil');
      }
    } catch (e) {
      developer.log('Error fetching car type brand compatibility: $e',
          name: 'FormInputMobil');
    }
  }

  Future<void> _fetchTipeMobil() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('car_types').get();
      if (mounted) {
        _tipeMobilItems =
            snapshot.docs.map((doc) => doc['name'] as String).toSet().toList();
        _tipeMobilItems.sort();
      }
    } catch (e) {
      developer.log('Error fetching car types: $e', name: 'FormInputMobil');
    }
  }

  // MODIFIED: _fetchMerkMobil sekarang mengembalikan List<String>
  Future<List<String>> _fetchMerkMobil({String? forType}) async {
    List<String> fetchedBrands = [];
    if (forType != null && _typeBrandCompatibility.containsKey(forType)) {
      // Jika tipe spesifik diberikan, ambil merek yang kompatibel
      fetchedBrands = _typeBrandCompatibility[forType]!;
      developer.log('Fetching brands for type $forType: $fetchedBrands',
          name: 'FormInputMobil');
    } else {
      // Jika tidak ada tipe yang dipilih atau tidak ada data kompatibilitas untuk tipe tersebut,
      // ambil semua merek dari koleksi 'car_brands'
      try {
        final snapshot =
            await FirebaseFirestore.instance.collection('car_brands').get();
        // Pastikan field 'name' ada dan merupakan String
        fetchedBrands = snapshot.docs
            .where((doc) =>
                doc.data().containsKey('name') && doc['name'] is String)
            .map((doc) => doc['name'] as String)
            .toSet()
            .toList();
        developer.log('Fetching all brands: $fetchedBrands',
            name: 'FormInputMobil');
      } catch (e) {
        developer.log('Error fetching all car brands: $e',
            name: 'FormInputMobil');
      }
    }
    fetchedBrands.sort(); // Urutkan merek secara alfabetis
    return fetchedBrands;
  }

  @override
  void dispose() {
    _platController.dispose();
    _tanggalController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF3AB2FF),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF3AB2FF),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      _tanggalController.text = DateFormat('dd/MM/yyyy').format(picked);
    }
  }

  Future<void> _submit() async {
    if (_platController.text.trim().isEmpty ||
        _tanggalController.text.trim().isEmpty ||
        _selectedType == null ||
        _selectedMerk == null ||
        _selectedKondisi == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Text('Semua field harus diisi!', style: GoogleFonts.poppins()),
            ],
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(10),
          duration: const Duration(seconds: 3),
        ),
      );

      _animationController
        ..reset()
        ..forward();
      return;
    }

    // Validasi kompatibilitas Tipe Mobil dan Merk Mobil
    if (_selectedType != null &&
        _selectedMerk != null &&
        _typeBrandCompatibility.containsKey(_selectedType) &&
        !_typeBrandCompatibility[_selectedType]!.contains(_selectedMerk)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Text(
                  'Merk Mobil ${_selectedMerk!} tidak kompatibel dengan Tipe Mobil ${_selectedType!}.',
                  style: GoogleFonts.poppins()),
            ],
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(10),
          duration: const Duration(seconds: 5),
        ),
      );
      _animationController
        ..reset()
        ..forward();
      return;
    }

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF3AB2FF),
        ),
      ),
    );

    final data = {
      'platNomor': _platController.text.trim().toUpperCase(),
      'tanggalMasuk': _tanggalController.text.trim(),
      'typeMobil': _selectedType,
      'merkMobil': _selectedMerk,
      'kondisi': _selectedKondisi,
      'updatedAt': Timestamp.now(),
    };

    try {
      if (widget.docId != null) {
        await FirebaseFirestore.instance
            .collection('data_mobil')
            .doc(widget.docId)
            .update(data);
      } else {
        data['createdAt'] = Timestamp.now();
        await FirebaseFirestore.instance.collection('data_mobil').add(data);
      }

      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 10),
              Text(
                  _isEditing
                      ? 'Mobil berhasil diupdate'
                      : 'Mobil berhasil ditambahkan',
                  style: GoogleFonts.poppins()),
            ],
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(10),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 10),
              Text('Terjadi kesalahan, silakan coba lagi',
                  style: GoogleFonts.poppins()),
            ],
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(10),
        ),
      );
    }
  }

  Future<void> _showAddNewItemDialog({
    required String title,
    required String hint,
    required String collectionName,
    required Function(String) onSave,
  }) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: Text(title,
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              decoration: InputDecoration(
                hintText: hint,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama tidak boleh kosong';
                }
                return null;
              },
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text('Batal', style: GoogleFonts.poppins()),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3AB2FF),
                  foregroundColor: Colors.white),
              child: Text('Simpan', style: GoogleFonts.poppins()),
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final newItem = controller.text.trim();

                  final existingDocs = await FirebaseFirestore.instance
                      .collection(collectionName)
                      .where('name', isEqualTo: newItem)
                      .limit(1)
                      .get();

                  if (existingDocs.docs.isNotEmpty) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('$newItem sudah ada!',
                            style: GoogleFonts.poppins()),
                        backgroundColor: Colors.orange,
                      ),
                    );
                    return;
                  }

                  await FirebaseFirestore.instance
                      .collection(collectionName)
                      .add({'name': newItem});

                  Navigator.of(context).pop();
                  onSave(newItem);
                }
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showDeleteItemDialog({
    required String title,
    required String collectionName,
    required List<String> items,
    required VoidCallback onDelete,
  }) async {
    String? selectedItemToDelete;

    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: Text(title,
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return DropdownButtonFormField<String>(
                value: selectedItemToDelete,
                items: items
                    .map((item) => DropdownMenuItem(
                          value: item,
                          child: Text(
                            item,
                            style: GoogleFonts.poppins(
                                fontSize: 15, color: Colors.black87),
                          ),
                        ))
                    .toList(),
                onChanged: (val) {
                  setState(() {
                    selectedItemToDelete = val;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Pilih item untuk dihapus',
                  hintStyle: GoogleFonts.poppins(
                    color: Colors.grey.shade500,
                    fontSize: 14,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: Colors.grey.shade300, width: 1),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: Color(0xFF3AB2FF), width: 2),
                  ),
                ),
                icon: const Icon(Icons.keyboard_arrow_down_rounded,
                    color: Color(0xFF3AB2FF), size: 28),
                dropdownColor: Colors.white,
                borderRadius: BorderRadius.circular(12),
                isExpanded: true,
              );
            },
          ),
          actions: <Widget>[
            TextButton(
              child: Text('Batal', style: GoogleFonts.poppins()),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: Text('Hapus', style: GoogleFonts.poppins()),
              onPressed: () async {
                if (selectedItemToDelete != null) {
                  // Hapus dari koleksi 'car_brands'
                  final snapshot = await FirebaseFirestore.instance
                      .collection(collectionName)
                      .where('name', isEqualTo: selectedItemToDelete)
                      .get();
                  for (var doc in snapshot.docs) {
                    await doc.reference.delete();
                  }

                  // Hapus merek dari data kompatibilitas di semua tipe
                  await _removeBrandFromCompatibility(selectedItemToDelete!);

                  Navigator.of(context).pop();
                  onDelete(); // Ini akan memicu _loadDataAndInitialize di parent widget
                }
              },
            ),
          ],
        );
      },
    );
  }

  // Fungsi untuk menghapus merek dari data kompatibilitas
  Future<void> _removeBrandFromCompatibility(String brandToRemove) async {
    try {
      final batch = FirebaseFirestore.instance.batch();
      final compatibilitySnapshot = await FirebaseFirestore.instance
          .collection('car_type_brand_compatibility')
          .get();

      for (var doc in compatibilitySnapshot.docs) {
        List<String> compatibleBrands = [];
        final rawBrands = doc['compatible_brands'];
        if (rawBrands is List) {
          compatibleBrands = rawBrands.map((e) => e.toString()).toList();
        } else {
          developer.log(
              'Document ${doc.id} has "compatible_brands" field but it is not a List. Value: $rawBrands',
              name: 'FormInputMobil');
        }

        if (compatibleBrands.contains(brandToRemove)) {
          compatibleBrands.remove(brandToRemove);
          batch.update(doc.reference, {'compatible_brands': compatibleBrands});
        }
      }
      await batch.commit();
      developer.log('Removed $brandToRemove from all compatibility lists.',
          name: 'FormInputMobil');
    } catch (e) {
      developer.log('Error removing brand from compatibility: $e',
          name: 'FormInputMobil');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF3AB2FF),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          _isEditing ? 'Edit Data Mobil' : 'Tambah Mobil Baru',
          style: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: const [
          // Tombol untuk mengelola kompatibilitas (DIHAPUS)
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.white),
            )
          : Stack(
              children: [
                Positioned(
                  top: -100,
                  right: -50,
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  bottom: -50,
                  left: -30,
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Column(
                  children: [
                    SizedBox(
                        height: MediaQuery.of(context).padding.top +
                            kToolbarHeight +
                            20),
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.only(top: 30),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(36),
                            topRight: Radius.circular(36),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 10,
                              offset: Offset(0, -5),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(36),
                            topRight: Radius.circular(36),
                          ),
                          child: AnimatedBuilder(
                            animation: _animationController,
                            builder: (context, child) {
                              final sineValue =
                                  sin(_animationController.value * 2 * pi * 3);
                              return Transform.translate(
                                offset: Offset(sineValue * 8, 0),
                                child: child,
                              );
                            },
                            child: ListView(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              children: [
                                _buildInputField(
                                  Icons.directions_car_rounded,
                                  'Plat Nomor',
                                  'Masukkan nomor plat kendaraan',
                                  _platController,
                                )
                                    .animate()
                                    .fadeIn(delay: 100.ms)
                                    .slideX(begin: 0.1),
                                _buildDateField(
                                  Icons.event,
                                  'Tanggal Masuk',
                                  'Pilih tanggal masuk kendaraan',
                                )
                                    .animate()
                                    .fadeIn(delay: 200.ms)
                                    .slideX(begin: 0.1),
                                _buildDynamicDropdown(
                                  icon: Icons.category_rounded,
                                  label: 'Tipe Mobil',
                                  hint: 'Pilih tipe kendaraan',
                                  selectedValue: _selectedType,
                                  items: _tipeMobilItems,
                                  isEnabled: true,
                                  onChanged: (val) async {
                                    // Simpan tipe yang baru dipilih
                                    String? newSelectedType = val;
                                    // Reset merek yang dipilih saat tipe berubah
                                    String? newSelectedMerk = null;

                                    // Ambil daftar merek yang diperbarui secara asinkron
                                    List<String> updatedMerkItems =
                                        await _fetchMerkMobil(
                                            forType: newSelectedType);

                                    // Perbarui semua state dalam satu panggilan setState
                                    if (mounted) {
                                      setState(() {
                                        _selectedType = newSelectedType;
                                        _selectedMerk = newSelectedMerk;
                                        _merkMobilItems = updatedMerkItems;
                                      });
                                    }
                                  },
                                  onAddItem: () => _showAddNewItemDialog(
                                    title: 'Tambah Tipe Mobil',
                                    hint: 'Contoh: VAN, CDE',
                                    collectionName: 'car_types',
                                    onSave: (newItem) async {
                                      // MODIFIED: Perbarui logika onSave di sini
                                      // 1. Ambil ulang daftar tipe mobil (untuk memastikan tipe baru ada)
                                      await _fetchTipeMobil();
                                      // 2. Ambil ulang data kompatibilitas (untuk memastikan kompatibilitas tipe baru ada)
                                      await _fetchTypeBrandCompatibility();

                                      // 3. Ambil daftar merek yang kompatibel untuk tipe yang baru ditambahkan
                                      List<String> updatedMerkItems =
                                          await _fetchMerkMobil(
                                              forType: newItem);

                                      // 4. Perbarui state secara bersamaan
                                      if (mounted) {
                                        setState(() {
                                          _selectedType =
                                              newItem; // Pilih tipe yang baru ditambahkan
                                          _selectedMerk =
                                              null; // Reset merek yang dipilih
                                          _merkMobilItems =
                                              updatedMerkItems; // Perbarui daftar merek
                                        });
                                      }
                                    },
                                  ),
                                  onDeleteItem: () => _showDeleteItemDialog(
                                      title: 'Hapus Tipe Mobil',
                                      collectionName: 'car_types',
                                      items: _tipeMobilItems,
                                      onDelete: () async {
                                        setState(() {
                                          _selectedType = null;
                                          _selectedMerk = null;
                                        });
                                        await _loadDataAndInitialize();
                                      }),
                                )
                                    .animate()
                                    .fadeIn(delay: 300.ms)
                                    .slideX(begin: 0.1),
                                _buildDynamicDropdown(
                                  icon: Icons.branding_watermark,
                                  label: 'Merk Mobil',
                                  hint: 'Pilih merk kendaraan',
                                  selectedValue: _selectedMerk,
                                  // Gunakan _merkMobilItems yang sudah difilter
                                  items: _merkMobilItems,
                                  // Merk dropdown hanya aktif jika tipe sudah dipilih dan ada merek yang tersedia
                                  isEnabled: _selectedType != null &&
                                      _merkMobilItems.isNotEmpty,
                                  onChanged: (val) =>
                                      setState(() => _selectedMerk = val),
                                  onAddItem: () => _showAddNewItemDialog(
                                    title: 'Tambah Merk Mobil',
                                    hint: 'Contoh: Mitsubishi, Hino',
                                    collectionName: 'car_brands',
                                    onSave: (newItem) async {
                                      await _loadDataAndInitialize();
                                      setState(() => _selectedMerk = newItem);
                                    },
                                  ),
                                  onDeleteItem: () => _showDeleteItemDialog(
                                      title: 'Hapus Merk Mobil',
                                      collectionName: 'car_brands',
                                      items: _merkMobilItems,
                                      onDelete: () async {
                                        setState(() {
                                          _selectedMerk = null;
                                        });
                                        await _loadDataAndInitialize();
                                      }),
                                )
                                    .animate()
                                    .fadeIn(delay: 400.ms)
                                    .slideX(begin: 0.1),
                                _buildKondisiDropdown(
                                  Icons.health_and_safety_outlined,
                                  'Kondisi',
                                  'Pilih kondisi kendaraan',
                                  _selectedKondisi,
                                  ['tersedia'], // HANYA 'tersedia'
                                  (val) =>
                                      setState(() => _selectedKondisi = val),
                                )
                                    .animate()
                                    .fadeIn(delay: 500.ms)
                                    .slideX(begin: 0.1),
                                const SizedBox(height: 32),
                                ElevatedButton.icon(
                                  onPressed: _submit,
                                  icon: const Icon(Icons.save_rounded,
                                      color: Colors.white),
                                  label: Text(
                                    _isEditing ? 'Update Data' : 'Simpan Data',
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF00C853),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 16),
                                    elevation: 5,
                                    shadowColor: Colors.green.withOpacity(0.4),
                                  ),
                                )
                                    .animate()
                                    .fadeIn(delay: 600.ms)
                                    .slideY(begin: 0.2),
                                const SizedBox(height: 30),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildInputField(IconData icon, String label, String hint,
      TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF3AB2FF), size: 22),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              controller: controller,
              textCapitalization: TextCapitalization.characters,
              style: GoogleFonts.poppins(fontSize: 15, color: Colors.black87),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: GoogleFonts.poppins(
                  color: Colors.grey.shade500,
                  fontSize: 14,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: Color(0xFF3AB2FF), width: 2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateField(IconData icon, String label, String hint) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF3AB2FF), size: 22),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              controller: _tanggalController,
              readOnly: true,
              onTap: _selectDate,
              style: GoogleFonts.poppins(fontSize: 15, color: Colors.black87),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: GoogleFonts.poppins(
                  color: Colors.grey.shade500,
                  fontSize: 14,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: Color(0xFF3AB2FF), width: 2),
                ),
                suffixIcon: const Icon(Icons.calendar_today_rounded,
                    color: Color(0xFF3AB2FF)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDynamicDropdown({
    required IconData icon,
    required String label,
    required String hint,
    required String? selectedValue,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required VoidCallback onAddItem,
    required VoidCallback onDeleteItem,
    bool isEnabled = true,
  }) {
    final uniqueItems = items.toSet().toList();
    String? effectiveSelectedValue = selectedValue;

    if (selectedValue != null && !uniqueItems.contains(selectedValue)) {
      effectiveSelectedValue = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        onChanged(null);
      });
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF3AB2FF), size: 22),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
              const Spacer(),
              if (isEnabled) ...[
                IconButton(
                  icon: const Icon(Icons.add_circle, color: Color(0xFF3AB2FF)),
                  onPressed: onAddItem,
                  tooltip: 'Tambah $label Baru',
                ),
                IconButton(
                  icon: const Icon(Icons.remove_circle, color: Colors.red),
                  onPressed: onDeleteItem,
                  tooltip: 'Hapus $label',
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: ObjectKey(uniqueItems),
            value: effectiveSelectedValue,
            items: uniqueItems
                .map((item) => DropdownMenuItem(
                      value: item,
                      child: Text(
                        item,
                        style: GoogleFonts.poppins(
                            fontSize: 15, color: Colors.black87),
                      ),
                    ))
                .toList(),
            onChanged: isEnabled ? onChanged : null,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.poppins(
                color: Colors.grey.shade500,
                fontSize: 14,
              ),
              filled: true,
              fillColor:
                  isEnabled ? Colors.grey.shade100 : Colors.grey.shade200,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFF3AB2FF), width: 2),
              ),
            ),
            icon: const Icon(Icons.keyboard_arrow_down_rounded,
                color: Color(0xFF3AB2FF), size: 28),
            dropdownColor: Colors.white,
            borderRadius: BorderRadius.circular(12),
            isExpanded: true,
          ),
        ],
      ),
    );
  }

  Widget _buildKondisiDropdown(IconData icon, String label, String hint,
      String? value, List<String> items, ValueChanged<String?> onChanged) {
    final Map<String, Color> kondisiColors = {
      'tersedia': Colors.green.shade600,
      'terpakai': Colors.orange.shade700,
      'perawatan': Colors.red.shade600,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF3AB2FF), size: 22),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonFormField<String>(
              value: value,
              items: items
                  .map((item) => DropdownMenuItem(
                        value: item,
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: kondisiColors[item.toLowerCase()] ??
                                    Colors.grey,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              item[0].toUpperCase() + item.substring(1),
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ))
                  .toList(),
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: GoogleFonts.poppins(
                  color: Colors.grey.shade500,
                  fontSize: 14,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: Color(0xFF3AB2FF), width: 2),
                ),
              ),
              icon: const Icon(Icons.keyboard_arrow_down_rounded,
                  color: Color(0xFF3AB2FF), size: 28),
              dropdownColor: Colors.white,
              borderRadius: BorderRadius.circular(12),
              isExpanded: true,
              selectedItemBuilder: (BuildContext context) {
                return items.map<Widget>((String item) {
                  return Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color:
                              kondisiColors[item.toLowerCase()] ?? Colors.grey,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        item[0].toUpperCase() + item.substring(1),
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          color: kondisiColors[item.toLowerCase()] ??
                              Colors.black87,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  );
                }).toList();
              },
            ),
          ),
        ],
      ),
    );
  }
}
