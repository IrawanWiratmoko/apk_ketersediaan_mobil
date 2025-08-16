// File: lib/screens/request_form_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart'; // Tambahkan package untuk format tanggal

class RequestFormScreen extends StatefulWidget {
  final String mobilId;
  const RequestFormScreen({super.key, required this.mobilId});

  @override
  State<RequestFormScreen> createState() => _RequestFormScreenState();
}

class _RequestFormScreenState extends State<RequestFormScreen> {
  late Future<Map<String, dynamic>> _formData;
  final _noteController = TextEditingController();
  DateTime? _selectedDate;
  String? _selectedKeperluan;
  String? _selectedHubAsal;
  String? _selectedTujuan;

  final _keperluanList = ['Linehaul', 'Dedicated', 'B2B', 'Pengantaran'];
  final _hubAsalList = ['Hub Batuceper', 'Hub Bekasi', 'Hub Bandung'];
  List<String> _tujuanList = [];

  final Map<String, List<String>> tujuanMap = {
    'Linehaul': [
      'Hub Bekasi Medan Satria',
      'Hub Cilandak',
      'Hub Tubun',
      'Hub Cawang'
    ],
    'Dedicated': [
      'DS Pegangsaan',
      'DS Cawang',
      'DS Bogor Citeureup',
      'DS Cipondoh'
    ],
    'B2B': ['DS Tubun', 'Sarana Jaya', 'Djarum'],
    'Pengantaran': ['Jakbar 1', 'Jakbar 2', 'Jakbar 3', 'Jakpus 1', 'Jakpus 2'],
  };

  @override
  void initState() {
    super.initState();
    _formData = _fetchInitialData();
  }

  Future<Map<String, dynamic>> _fetchInitialData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception("User not logged in");

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final mobilDoc = await FirebaseFirestore.instance
        .collection('data_mobil')
        .doc(widget.mobilId)
        .get();

    if (!userDoc.exists || !mobilDoc.exists) throw Exception("Data not found");

    return {
      'username': userDoc['username'] ?? '',
      'typeMobil': mobilDoc['typeMobil'] ?? '',
      'merkMobil': mobilDoc['merkMobil'] ?? '',
      'platNomor': mobilDoc['platNomor'] ?? '',
    };
  }

  Future<void> _submitRequest(Map<String, dynamic> formData) async {
    if (_selectedDate == null ||
        _selectedKeperluan == null ||
        _selectedHubAsal == null ||
        _selectedTujuan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Semua field wajib diisi."),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      },
    );

    try {
      await FirebaseFirestore.instance.collection('request_mobil').add({
        'userId': FirebaseAuth.instance.currentUser!.uid,
        'username': formData['username'],
        'typeMobil': formData['typeMobil'],
        'merkMobil': formData['merkMobil'],
        'platNomor': formData['platNomor'],
        'tanggal': _selectedDate!.toIso8601String(),
        'keperluan': _selectedKeperluan,
        'hubAsal': _selectedHubAsal,
        'tujuan': _selectedTujuan,
        'catatan': _noteController.text.trim(),
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      await FirebaseFirestore.instance
          .collection('data_mobil')
          .doc(widget.mobilId)
          .update({'kondisi': 'pending'});

      Navigator.pop(context); // Close loading dialog

      // Show success dialog
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 10),
                Text("Berhasil"),
              ],
            ),
            content: const Text("Request mobil berhasil dikirim."),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context); // Back to previous screen
                },
                child: const Text("OK"),
              ),
            ],
          );
        },
      );
    } catch (e) {
      Navigator.pop(context); // Close loading dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF3AB2FF),
      appBar: AppBar(
        title: const Text('Form Request Mobil',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            )),
        backgroundColor: const Color(0xFF3AB2FF),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _formData,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(
                color: Colors.white,
              ),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.redAccent,
                    size: 60,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(
              child: Text(
                'Data tidak ditemukan',
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          final formData = snapshot.data!;

          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(35),
                topRight: Radius.circular(35),
              ),
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 30),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        // ignore: deprecated_member_use
                        color: const Color(0xFF3498DB).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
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
                        children: [
                          const Icon(
                            Icons.directions_car,
                            size: 50,
                            color: Color(0xFF3498DB),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            formData['merkMobil'],
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            formData['platNomor'],
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  const Padding(
                    padding: EdgeInsets.only(left: 15, bottom: 10),
                    child: Text(
                      "Informasi Pengguna",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                  ),
                  _buildInfoCard(
                    icon: Icons.person,
                    title: 'Nama Pengguna',
                    value: formData['username'],
                  ),
                  _buildInfoCard(
                    icon: Icons.directions_car,
                    title: 'Type Mobil',
                    value: formData['typeMobil'],
                  ),
                  const SizedBox(height: 25),
                  const Padding(
                    padding: EdgeInsets.only(left: 15, bottom: 10),
                    child: Text(
                      "Detail Request",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                  ),
                  _buildDateField(),
                  const SizedBox(height: 15),
                  _buildDropdownField(
                    labelText: 'Keperluan',
                    hintText: 'Pilih keperluan',
                    items: _keperluanList,
                    value: _selectedKeperluan,
                    icon: Icons.assignment,
                    onChanged: (value) {
                      setState(() {
                        _selectedKeperluan = value;
                        _tujuanList = tujuanMap[value] ?? [];
                        _selectedTujuan = null;
                      });
                    },
                  ),
                  const SizedBox(height: 15),
                  _buildDropdownField(
                    labelText: 'Hub Asal',
                    hintText: 'Pilih hub asal',
                    items: _hubAsalList,
                    value: _selectedHubAsal,
                    icon: Icons.location_on,
                    onChanged: (value) {
                      setState(() {
                        _selectedHubAsal = value;
                      });
                    },
                  ),
                  const SizedBox(height: 15),
                  _buildDropdownField(
                    labelText: 'Tujuan',
                    hintText: 'Pilih tujuan',
                    items: _tujuanList,
                    value: _selectedTujuan,
                    icon: Icons.flag,
                    onChanged: (value) {
                      setState(() {
                        _selectedTujuan = value;
                      });
                    },
                  ),
                  const SizedBox(height: 15),
                  _buildTextField(
                    labelText: 'Catatan',
                    hintText: 'Tambahkan catatan jika diperlukan',
                    controller: _noteController,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 30),
                  _buildSubmitButton(formData),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            // ignore: deprecated_member_use
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
          ),
        ],
        border: Border.all(
          // ignore: deprecated_member_use
          color: Colors.grey.withOpacity(0.1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              // ignore: deprecated_member_use
              color: const Color(0xFF3498DB).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF3498DB),
              size: 24,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateField() {
    String displayDate = _selectedDate != null
        ? DateFormat('dd MMMM yyyy').format(_selectedDate!)
        : 'Pilih tanggal';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 5, bottom: 8),
          child: Text(
            'Tanggal Pemakaian',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Color(0xFF2C3E50),
            ),
          ),
        ),
        GestureDetector(
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: DateTime.now(),
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 365)),
              builder: (context, child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: const ColorScheme.light(
                      primary: Color(0xFF3498DB),
                      onPrimary: Colors.white,
                      onSurface: Color(0xFF2C3E50),
                    ),
                    textButtonTheme: TextButtonThemeData(
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF3498DB),
                      ),
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (date != null) setState(() => _selectedDate = date);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFE0E0E0),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  color: Color(0xFF3498DB),
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text(
                  displayDate,
                  style: TextStyle(
                    fontSize: 16,
                    color: _selectedDate != null
                        ? Colors.black87
                        : Colors.grey[600],
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.arrow_drop_down,
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String labelText,
    required String hintText,
    required List<String> items,
    required String? value,
    required IconData icon,
    required Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 5, bottom: 8),
          child: Text(
            labelText,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Color(0xFF2C3E50),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFFE0E0E0),
              width: 1,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: value,
              hint: Row(
                children: [
                  Icon(
                    icon,
                    color: const Color(0xFF3498DB),
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    hintText,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              icon: const Icon(
                Icons.arrow_drop_down,
                color: Colors.grey,
              ),
              items: items.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Row(
                    children: [
                      Icon(
                        icon,
                        color: const Color(0xFF3498DB),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        value,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required String labelText,
    required String hintText,
    required TextEditingController controller,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 5, bottom: 8),
          child: Text(
            labelText,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Color(0xFF2C3E50),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                // ignore: deprecated_member_use
                color: Colors.grey.withOpacity(0.05),
                spreadRadius: 1,
                blurRadius: 5,
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(
                color: Colors.grey[400],
                fontSize: 16,
              ),
              prefixIcon: const Padding(
                padding: EdgeInsets.only(left: 15, right: 10),
                child: Icon(
                  Icons.note,
                  color: Color(0xFF3498DB),
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFE0E0E0),
                  width: 1,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFE0E0E0),
                  width: 1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF3498DB),
                  width: 1.5,
                ),
              ),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitButton(Map<String, dynamic> formData) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: () => _submitRequest(formData),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3498DB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.send),
                SizedBox(width: 10),
                Text(
                  'Kirim Request',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Colors.grey[700],
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                // ignore: deprecated_member_use
                color: Colors.grey.withOpacity(0.5),
                width: 1,
              ),
            ),
            elevation: 0,
          ),
          child: const Text(
            'Batal',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
