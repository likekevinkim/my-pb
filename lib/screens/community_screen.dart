import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CommunityScreen extends StatefulWidget {
  // 1. 이메일을 저장할 변수 선언
  final String? userEmail;

  // 2. 생성자에서 이메일을 받도록 수정 (이 부분이 없어서 에러가 났던 것입니다)
  const CommunityScreen({super.key, this.userEmail});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final TextEditingController _postController = TextEditingController();
  List<dynamic> _posts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPosts();
  }

  // 게시글 가져오기
  Future<void> _fetchPosts() async {
    try {
      final data = await Supabase.instance.client
          .from('posts')
          .select()
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _posts = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("게시글 로드 에러: $e");
    }
  }

  // 글 쓰기 함수
  Future<void> _addPost() async {
    if (_postController.text.trim().isEmpty) return;

    // ✅ widget.userEmail을 사용합니다.
    if (widget.userEmail == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("로그인이 필요한 서비스입니다.")));
      return;
    }

    try {
      await Supabase.instance.client.from('posts').insert({
        'user_email': widget.userEmail,
        'content': _postController.text,
      });
      _postController.clear();
      _fetchPosts(); // 리스트 새로고침
    } catch (e) {
      debugPrint("글쓰기 에러: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text(
          "COMMUNITY",
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        backgroundColor: Colors.transparent,
      ),
      body: Column(
        children: [
          // 글쓰기 입력창
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _postController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "오늘의 러닝은 어땠나요?",
                      hintStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: const Color(0xFF1C1C1C),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  onPressed: _addPost,
                  icon: const Icon(Icons.send, color: Color(0xFFC0FF00)),
                ),
              ],
            ),
          ),
          // 게시글 리스트
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFFC0FF00)),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _posts.length,
                    itemBuilder: (context, index) {
                      final post = _posts[index];
                      return _buildPostItem(post);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostItem(Map<String, dynamic> post) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: Colors.grey,
                radius: 15,
                child: Icon(Icons.person, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                post['user_email']?.toString().split('@')[0] ?? "Unknown",
                style: const TextStyle(
                  color: Color(0xFFC0FF00),
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                post['created_at']
                    .toString()
                    .substring(5, 16)
                    .replaceAll('T', ' '),
                style: const TextStyle(color: Colors.grey, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            post['content'],
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
        ],
      ),
    );
  }
}
