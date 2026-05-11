import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'club_post_editor.dart';
import 'club_post_detail.dart';

class ClubBoardView extends StatefulWidget {
  final int boardId;
  final String boardName;
  final int clubId;
  final String userEmail;

  const ClubBoardView({
    super.key,
    required this.boardId,
    required this.boardName,
    required this.clubId,
    required this.userEmail,
  });

  @override
  State<ClubBoardView> createState() => _ClubBoardViewState();
}

class _ClubBoardViewState extends State<ClubBoardView> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _posts = [];
  Map<String, String> _nameCache = {};

  bool _isLoading = false;

  int _currentPage = 0;
  final int _pageSize = 10;
  int _totalPostCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchPosts();
  }

  // 🔥 안정형 게시글 로딩 (null UUID 방어 포함)
  Future<void> _fetchPosts() async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      final from = _currentPage * _pageSize;
      final to = from + _pageSize - 1;

      // 1️⃣ 게시글 가져오기
      final posts = await supabase
          .from('club_posts')
          .select('*')
          .eq('board_id', widget.boardId)
          .order('created_at', ascending: false)
          .range(from, to);

      // 2️⃣ author_id null 제거 (핵심)
      final ids = posts
          .map((e) => e['author_id'])
          .where((id) => id != null)
          .toSet()
          .toList();

      // 3️⃣ profiles 가져오기
      if (ids.isNotEmpty) {
        final profiles = await supabase
            .from('profiles')
            .select('id, name')
            .inFilter('id', ids);

        _nameCache = {
          for (var p in profiles) p['id']: (p['name'] ?? '익명').toString(),
        };
      }

      // 4️⃣ count
      final count = await supabase
          .from('club_posts')
          .select('id')
          .eq('board_id', widget.boardId);

      if (!mounted) return;

      setState(() {
        _posts = List<Map<String, dynamic>>.from(posts);
        _totalPostCount = count.length;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("❌ 게시글 로드 실패: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 🔥 글쓰기 (author_name 절대 사용 금지)
  void _handleWritePost() {
    final user = supabase.auth.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("로그인이 필요합니다.")));
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ClubPostEditor(
        boardId: widget.boardId,
        clubId: widget.clubId,
        userEmail: widget.userEmail,
        onSave: _fetchPosts,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 헤더
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.boardName,
                    style: const TextStyle(
                      color: Color(0xFFC0FF00),
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    "총 $_totalPostCount개",
                    style: const TextStyle(color: Colors.white24, fontSize: 12),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: _handleWritePost,
                icon: const Icon(Icons.add, color: Colors.black),
                label: const Text("글쓰기", style: TextStyle(color: Colors.black)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC0FF00),
                ),
              ),
            ],
          ),
        ),

        // 리스트
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _posts.isEmpty
              ? const Center(child: Text("게시글 없음"))
              : ListView.builder(
                  itemCount: _posts.length,
                  itemBuilder: (ctx, i) {
                    final post = _posts[i];

                    final authorId = post['author_id'];

                    // 🔥 null 안전 처리
                    final authorName =
                        (authorId != null && _nameCache.containsKey(authorId))
                        ? _nameCache[authorId]!
                        : "익명";

                    return ListTile(
                      title: Text(
                        post['title'] ?? "",
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        "$authorName • ${post['created_at'].toString().substring(0, 10)}",
                        style: const TextStyle(color: Colors.white38),
                      ),
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          builder: (_) => ClubPostDetail(post: post),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
