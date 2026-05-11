import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/signup_screen.dart';
import 'screens/home_screen.dart';
import 'screens/club_screen.dart';
import 'screens/running_screen.dart';
import 'screens/community_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/club_detail_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://ywbnpwwjmoqkcgjexsnu.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inl3Ym5wd3dqbW9xa2NnamV4c251Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzgyMzk3OTAsImV4cCI6MjA5MzgxNTc5MH0.zW0qqp0A7WXDAghxlxCjDUWwCigkauyj7G0xKgJCGHA',
  );

  runApp(const MyPBApp());
}

class MyPBApp extends StatelessWidget {
  const MyPBApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'myPB',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        fontFamily: 'Pretendard',
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

//
// 🔥 AUTH GATE (완전 안전)
//
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = Supabase.instance.client.auth.currentSession;
        final user = session?.user;

        debugPrint("🟢 session: $session");
        debugPrint("🟢 user: ${user?.email}");

        return MainNavigation(userEmail: user?.email ?? "");
      },
    );
  }
}

//
// 🔥 MAIN NAVIGATION
//
class MainNavigation extends StatefulWidget {
  final String? userEmail;

  const MainNavigation({super.key, this.userEmail});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;
  Map<String, dynamic>? _selectedClub;

  //
  // 🔥 SAFE EMAIL (핵심 수정)
  //
  String get effectiveEmail {
    final session = Supabase.instance.client.auth.currentSession;

    final email = session?.user.email;

    if (email != null && email.isNotEmpty) {
      return email;
    }

    return widget.userEmail ?? "";
  }

  void _onItemTapped(int index) {
    final isLogin = Supabase.instance.client.auth.currentSession != null;

    if (index != 0 && !isLogin) {
      _showLoginGuideDialog();
      return;
    }

    setState(() {
      _selectedIndex = index;
      _selectedClub = null;
    });
  }

  void _enterClub(Map<String, dynamic> club) {
    setState(() {
      _selectedClub = club;
    });
  }

  void _showLoginGuideDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1C),
        title: const Text("로그인 필요", style: TextStyle(color: Color(0xFFC0FF00))),
        content: const Text("로그인이 필요합니다."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("닫기"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SignupScreen()),
              );
            },
            child: const Text("로그인"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    debugPrint("✅ effectiveEmail: $effectiveEmail");

    //
    // 🔥 하얀 화면 방지 핵심
    //
    if (effectiveEmail.trim().isEmpty) {
      return const Scaffold(
        body: Center(
          child: Text(
            "로그인 정보를 불러오는 중...",
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    Widget currentBody;

    //
    // 클럽 상세
    //
    if (_selectedIndex == 1 && _selectedClub != null) {
      currentBody = ClubDetailScreen(
        club: _selectedClub ?? {},
        userEmail: effectiveEmail,
        isAdmin: (_selectedClub?['creator_email'] ?? '') == effectiveEmail,
        onBack: () {
          setState(() {
            _selectedClub = null;
          });
        },
      );
    } else {
      final screens = [
        HomeScreen(userEmail: effectiveEmail),
        ClubScreen(userEmail: effectiveEmail, onEnterClub: _enterClub),
        RunningScreen(userEmail: effectiveEmail),
        CommunityScreen(userEmail: effectiveEmail),
        ProfileScreen(userEmail: effectiveEmail),
      ];

      currentBody = IndexedStack(index: _selectedIndex, children: screens);
    }

    return Scaffold(
      body: currentBody,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF121212),
        selectedItemColor: const Color(0xFFC0FF00),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: '홈'),
          BottomNavigationBarItem(icon: Icon(Icons.group), label: '클럽'),
          BottomNavigationBarItem(
            icon: Icon(Icons.directions_run),
            label: '러닝',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.forum), label: '커뮤니티'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: '프로필'),
        ],
      ),
    );
  }
}
