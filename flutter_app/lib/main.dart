import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/history_screen.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const DuyguAnalizApp()); //Uygulamayı başlat
}

class DuyguAnalizApp extends StatelessWidget {
  const DuyguAnalizApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DuyguAnaliz AI', //Uygulama adı
      theme: ThemeData(
        useMaterial3: true, //Google'ın yeni tasarımı
      ),
      home: const AuthGate(), //uygulama açılınca ilk gösterilen ekran
    );
  }
}

//Giriş Kontrolü
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _girisYapildi = false; //Giriş yapıldı mı? 

  void _onLoginSuccess() => setState(() => _girisYapildi = true); //Giriş başarılı olunca

  @override
  Widget build(BuildContext context) {
    if (!_girisYapildi) { //Giriş yapılmadıysa
      return LoginScreen(onLoginSuccess: _onLoginSuccess); //login ekranı göster
    }
    return const MainScreen(); //ana ekrana git
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0; //Hangi sekme açık? (0=Ana, 1=İstatistik, 2=Geçmiş)

  void _navigateTo(int index) => setState(() => _currentIndex = index); //sekme değiştir

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(onNavigateToHistory: () => _navigateTo(2)), //0: Ana Sayfa
      const StatsScreen(), //1:İstatistik
      const HistoryScreen(), //2:Geçmiş
    ];

    return Scaffold(
      body: screens[_currentIndex], //o an seçili ekranı göster
      //Alt menü
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow( //alt navigasyon çubuğu 
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _navigateTo,
          backgroundColor: Colors.white,
          elevation: 0,
          indicatorColor: const Color(0xFF6C47FF).withValues(alpha: 0.12),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined), //seçili değilken
              selectedIcon: Icon(Icons.home, color: Color(0xFF6C47FF)), //seçiliyken
              label: 'Ana Sayfa',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart, color: Color(0xFF6C47FF)),
              label: 'İstatistikler',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history, color: Color(0xFF6C47FF)),
              label: 'Geçmiş',
            ),
          ],
        ),
      ),
    );
  }
}
