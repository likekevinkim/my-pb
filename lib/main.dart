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
// 🔥 AUTH GATE (실시간 세션 감지)
//
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        // 현재 세션 유저 가져오기
        final user = Supabase.instance.client.auth.currentUser;

        debugPrint("🔍 AuthGate 감지 - 세션 유저: ${user?.email}");

        // 세션이 있든 없든 일단 네비게이션으로 보냄 (안에서 이메일 유무로 판단)
        return MainNavigation(userEmail: user?.email);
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
  // 🔥 SAFE EMAIL 로직 수정
  //
  String get effectiveEmail {
    // 1. 현재 세션에서 이메일 확인
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser?.email != null) {
      return currentUser!.email!;
    }
    // 2. 세션에 없으면 생성자에서 받은 이메일 반환 (둘 다 없으면 빈 문자열)
    return widget.userEmail ?? "";
  }

  void _onItemTapped(int index) {
    // 현재 세션이 있는지 실시간 확인
    final isLogin = Supabase.instance.client.auth.currentSession != null;

    // 홈(0)은 로그인 없이 가능, 나머지는 로그인 체크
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text(
          "로그인 필요",
          style: TextStyle(
            color: Color(0xFFC0FF00),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text("로그인하시면 모든 기능을 이용할 수 있습니다."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("닫기", style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC0FF00),
            ),
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SignupScreen()),
              );
            },
            child: const Text(
              "로그인/가입",
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = effectiveEmail;
    debugPrint("✅ 현재 effectiveEmail: '$email'");

    // 🔥 [중요 수정] 하얀 화면 방지 로직 제거
    // 이메일이 없어도(비로그인) 홈 화면은 보여줘야 하므로 무조건 Scaffold를 리턴합니다.

    Widget currentBody;

    // 클럽 상세 화면 모드
    if (_selectedIndex == 1 && _selectedClub != null) {
      currentBody = ClubDetailScreen(
        club: _selectedClub!,
        userEmail: email,
        isAdmin: (_selectedClub?['creator_email'] ?? '') == email,
        onBack: () {
          setState(() {
            _selectedClub = null;
          });
        },
      );
    } else {
      // 일반 탭 모드
      final List<Widget> screens = [
        HomeScreen(userEmail: email.isEmpty ? null : email),
        ClubScreen(
          userEmail: email.isEmpty ? null : email,
          onEnterClub: _enterClub,
        ),
        RunningScreen(userEmail: email.isEmpty ? null : email),
        CommunityScreen(userEmail: email.isEmpty ? null : email),
        ProfileScreen(userEmail: email.isEmpty ? null : email),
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
          BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: '홈'),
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
