import 'package:apk_ketersediaan_mobil/screens/dashboard_driver.dart';
import 'package:apk_ketersediaan_mobil/screens/dashboard_koordinator.dart';
import 'package:apk_ketersediaan_mobil/screens/dashboard_operator.dart';
import 'package:apk_ketersediaan_mobil/screens/halprofileop_screen.dart';
import 'package:apk_ketersediaan_mobil/screens/halprofiledriv.dart';
import 'package:apk_ketersediaan_mobil/screens/halprofilekoor.dart';
import 'package:apk_ketersediaan_mobil/screens/halcekmobil_screen.dart';
import 'package:apk_ketersediaan_mobil/screens/form_input_mobil.dart';
import 'package:apk_ketersediaan_mobil/screens/halreq_screen.dart';
import 'package:apk_ketersediaan_mobil/screens/req_form_screens.dart';
import 'package:apk_ketersediaan_mobil/screens/kelolamobilop.dart';
import 'package:apk_ketersediaan_mobil/screens/approvop.dart';
import 'package:apk_ketersediaan_mobil/screens/activity_driver_screen.dart';
import 'package:apk_ketersediaan_mobil/screens/activity_operator_screen.dart';
import 'package:apk_ketersediaan_mobil/screens/activity_koor_screen.dart';
import 'package:apk_ketersediaan_mobil/screens/history_driver_screen.dart';
import 'package:apk_ketersediaan_mobil/screens/history_operator_screen.dart';
import 'package:apk_ketersediaan_mobil/screens/history_koor_screen.dart';
import 'package:apk_ketersediaan_mobil/screens/approvalkoor_screen.dart';
import 'package:apk_ketersediaan_mobil/screens/kelolakaryawan_screen.dart';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'screens/auth_gate.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screens.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Login App',
      debugShowCheckedModeBanner: false,
      home: const AuthGate(),
      routes: {
        '/login': (context) => const LoginPage(),
        '/signup': (context) => const SignUpPage(),
        '/koordinator': (context) => const KoordinatorDashboard(),
        '/operator': (context) => const OperatorDashboard(),
        '/driver': (context) => const DriverDashboard(),
        '/halprofileop': (context) => const ProfilOperatorScreen(),
        '/halprofiledriv': (context) => const ProfilDriverScreen(),
        '/halprofilekoor': (context) => const ProfilKoordinatorScreen(),
        '/halcekmobil': (context) => const CekMobilScreen(),
        '/form_input_mobil': (context) => const FormInputMobil(),
        '/halreq': (context) => const RequestMobilScreen(),
        '/kelolamobilop': (context) => const KelolaMobilOperator(),
        '/approvop': (context) => const ApprovalScreen(),
        '/activity_driver': (context) => const ActivityDriverScreen(),
        '/activity_operator': (context) => const ActivityOperatorScreen(),
        '/activity_koor': (context) => const ActivityKoordinatorScreen(),
        '/history_driver': (context) => const HistoryDriverScreen(),
        '/history_operator': (context) => const HistoryOperatorScreen(),
        '/history_koor': (context) => const HistoryKoordinatorScreen(),
        '/approvalkoor': (context) => const ApprovalkoorScreen(),
        '/kelolakaryawan': (context) => const KelolaKaryawanPage(),
        '/req_form': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as String;
          return RequestFormScreen(mobilId: args);
        },
      },
    );
  }
}
