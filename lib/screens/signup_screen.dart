import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _birthController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;

  //
  // 🔥 로그인 다이얼로그 (그대로 유지)
  //
  void _showLoginDialog() {
    final emailCtrl = TextEditingController();
    final pwCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1C),
        title: const Text("LOGIN"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: emailCtrl),
            TextField(controller: pwCtrl, obscureText: true),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("취소"),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final res = await supabase.auth.signInWithPassword(
                  email: emailCtrl.text.trim(),
                  password: pwCtrl.text.trim(),
                );

                if (res.session != null) {
                  if (!mounted) return;
                  Navigator.pop(dialogContext);
                  Navigator.pop(context);
                }
              } catch (e) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
            child: const Text("확인"),
          ),
        ],
      ),
    );
  }

  //
  // 🔥 회원가입 (핵심 수정)
  //
  Future<void> _signUp() async {
    if (_nameController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("필수 정보 입력")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();
      final name = _nameController.text.trim();
      final phone = _phoneController.text.trim();
      final birth = _birthController.text.trim();

      //
      // 🔥 1. Auth 생성
      //
      final authRes = await supabase.auth.signUp(
        email: email,
        password: password,
      );

      final user = authRes.user;

      if (user == null) {
        throw Exception("회원가입 실패");
      }

      //
      // 🔥 2. profiles 저장 (user.id 기반 - 중요)
      //
      await supabase.from('profiles').insert({
        'id': user.id, // 🔥 중요 (RLS 대응)
        'name': name, // 🔥 이메일 절대 안 씀
        'phone': phone,
        'birth': birth,
        'email': email,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("회원가입 완료")));

      Navigator.pop(context);
    } catch (e) {
      debugPrint("❌ SIGNUP ERROR: $e");

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("에러: $e")));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  //
  // UI
  //
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("JOIN")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _build("이름", _nameController),
            _build("연락처", _phoneController),
            _build("생년월일", _birthController),
            _build("이메일", _emailController),
            _build("비밀번호", _passwordController, isPw: true),

            const SizedBox(height: 30),

            ElevatedButton(
              onPressed: _isLoading ? null : _signUp,
              child: const Text("가입하기"),
            ),

            TextButton(onPressed: _showLoginDialog, child: const Text("로그인")),
          ],
        ),
      ),
    );
  }

  Widget _build(String label, TextEditingController c, {bool isPw = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextField(
        controller: c,
        obscureText: isPw,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
