import 'package:flutter/material.dart';
import 'pages/lich_su_do_am_thanh.dart';
import 'pages/thong_ke_am_thanh.dart';
import 'pages/cai_dat_am_thanh.dart';
import 'pages/am_thanh_ai_simple.dart';
import 'pages/giam_sat_am_thanh_ai.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CamBienAmThanhApp());
}

class CamBienAmThanhApp extends StatelessWidget {
  const CamBienAmThanhApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cảm Biến Âm Thanh Thông Minh',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2196F3),
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      home: const MainNavigationPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  // Default to the AI page to verify model initialization at startup
  int _currentIndex = 1;

  final List<Widget> _pages = [
    const GiamSatAmThanhAI(), // Dashboard - Giám sát tổng quan
    const AmThanhPage(), // AI Sound Classification - Dự đoán AI
    const LichSuDoAmThanh(),
    const ThongKeAmThanh(),
    const CaiDatAmThanh(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.graphic_eq),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.psychology),
            label: 'Âm thanh AI',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'Lịch Sử',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics),
            label: 'Thống Kê',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings),
            label: 'Cài Đặt',
          ),
        ],
      ),
    );
  }
}
