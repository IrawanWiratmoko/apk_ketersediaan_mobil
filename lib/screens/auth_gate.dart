// File: lib/screens/auth_gate.dart
import 'package:apk_ketersediaan_mobil/screens/dashboard_driver.dart';
import 'package:apk_ketersediaan_mobil/screens/dashboard_koordinator.dart';
import 'package:apk_ketersediaan_mobil/screens/login_screen.dart';
import 'package:apk_ketersediaan_mobil/screens/dashboard_operator.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  Future<String?> _getUserDivision(String uid) async {
    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      return doc.data()?['division'];
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Loading state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Not logged in - PERBAIKAN: Langsung return LoginPage tanpa Navigator baru
        if (!snapshot.hasData || snapshot.data == null) {
          return const LoginPage();
        }

        // Logged in - redirect based on role
        final user = snapshot.data!;
        return FutureBuilder<String?>(
          future: _getUserDivision(user.uid),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (!snapshot.hasData || snapshot.data == null) {
              // Jika tidak ada data division atau error, logout dan kembali ke login
              FirebaseAuth.instance.signOut();
              return const Scaffold(
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error, size: 64, color: Colors.red),
                      SizedBox(height: 16),
                      Text('Error: Data pengguna tidak ditemukan'),
                      SizedBox(height: 8),
                      Text('Silakan login ulang'),
                    ],
                  ),
                ),
              );
            }

            final division = snapshot.data!;
            switch (division) {
              case 'Koordinator':
                return const KoordinatorDashboard();
              case 'Operator':
                return const OperatorDashboard();
              case 'Driver':
                return const DriverDashboard();
              default:
                return Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.warning,
                            size: 64, color: Colors.orange),
                        const SizedBox(height: 16),
                        Text('Division tidak dikenali: $division'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            FirebaseAuth.instance.signOut();
                          },
                          child: const Text('Logout'),
                        ),
                      ],
                    ),
                  ),
                );
            }
          },
        );
      },
    );
  }
}
