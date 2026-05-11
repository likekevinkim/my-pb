import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ClubPostDetail extends StatefulWidget {
  final Map<String, dynamic> post;

  const ClubPostDetail({super.key, required this.post});

  @override
  State<ClubPostDetail> createState() => _ClubPostDetailState();
}

class _ClubPostDetailState extends State<ClubPostDetail> {
  final TextEditingController _commentCtrl = TextEditingController();
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _isSecret = false;
  bool _isLiked = false;
  List<Map<String, dynamic>> _comments = [];
  bool _isLoadingComments = true;

  @override
  void initState() {
    super.initState();
    _fetchComments();
  }

  Future<void> _fetchComments() async {
    try {
      final data = await _supabase
          .from('club_post_comments')
          .select()
          .eq('post_id', widget.post['id'])
          .order('created_at', ascending: true);

      if (mounted) {
        setState(() {
          _comments = List<Map<String, dynamic>>.from(data);
          _isLoadingComments = false;
        });
      }
    } catch (e) {
      debugPrint("❌ 댓글 로드 실패: $e");
      if (mounted) setState(() => _isLoadingComments = false);
    }
  }

  // ✅ [수정] 유저 이름 추출 및 저장 로직 강화
  Future<void> _submitComment() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("로그인이 필요합니다.")));
      return;
    }

    // 1. 유저 이름 찾기 순서: 메타데이터(full_name) -> 메타데이터(name) -> 이메일 아이디
    String? rawName =
        user.userMetadata?['full_name'] ?? user.userMetadata?['name'];
    String finalName = (rawName != null && rawName.toString().isNotEmpty)
        ? rawName.toString()
        : user.email!.split('@')[0];

    final content = _commentCtrl.text.trim();
    if (content.isEmpty) return;

    try {
      // 디버깅용: 저장하려는 이름 확인
      debugPrint("저장 시도 이름: $finalName, 이메일: ${user.email}");

      await _supabase.from('club_post_comments').insert({
        'post_id': widget.post['id'],
        'author_email': user.email,
        'author_name': finalName, // ✅ 확실하게 이름 저장
        'content': content,
        'is_secret': _isSecret,
      });

      _commentCtrl.clear();
      setState(() => _isSecret = false);
      _fetchComments();
    } catch (e) {
      debugPrint("❌ 댓글 저장 실패 에러: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("저장 실패: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          decoration: const BoxDecoration(
            color: Color(0xFF1C1C1C),
            borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: [
                    _buildHeader(),
                    const Divider(color: Colors.white10, height: 40),
                    _buildContent(),
                    const SizedBox(height: 30),
                    _buildInteractionBar(),
                    const Divider(color: Colors.white10, height: 40),
                    _buildCommentSection(),
                  ],
                ),
              ),
              _buildCommentInput(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    // 게시글 작성자 이름 처리
    final String postAuthor =
        widget.post['author_name'] ??
        widget.post['author_email']?.split('@')[0] ??
        'Unknown';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "COMMUNITY",
              style: TextStyle(
                color: Color(0xFFC0FF00),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white54),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
        Text(
          widget.post['title'] ?? "",
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 15),
        Text(
          "$postAuthor • ${widget.post['created_at'].toString().substring(0, 16).replaceAll('T', ' ')}",
          style: const TextStyle(color: Colors.white38, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Text(
      widget.post['content'] ?? "",
      style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.6),
    );
  }

  Widget _buildInteractionBar() {
    return Row(
      children: [
        GestureDetector(
          onTap: () => setState(() => _isLiked = !_isLiked),
          child: Row(
            children: [
              Icon(
                _isLiked ? Icons.favorite : Icons.favorite_border,
                color: _isLiked ? Colors.red : Colors.white54,
                size: 20,
              ),
              const SizedBox(width: 5),
              Text(
                _isLiked ? "1" : "좋아요",
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(width: 20),
        const Icon(Icons.chat_bubble_outline, color: Colors.white54, size: 20),
        const SizedBox(width: 5),
        Text(
          "${_comments.length}",
          style: const TextStyle(color: Colors.white54, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildCommentSection() {
    if (_isLoadingComments)
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFC0FF00)),
      );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "댓글",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 15),
        if (_comments.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
              "아직 댓글이 없습니다.",
              style: TextStyle(color: Colors.white24, fontSize: 13),
            ),
          ),
        ..._comments.map((c) => _buildCommentTile(c)),
      ],
    );
  }

  // ✅ [수정] 표시 로직: author_name이 있으면 무조건 사용
  Widget _buildCommentTile(Map<String, dynamic> comment) {
    final currentUserEmail = _supabase.auth.currentUser?.email;
    final bool isSecret = comment['is_secret'] ?? false;

    // DB의 author_name을 먼저 확인, 없으면 이메일 아이디 사용
    String displayName = "익명";
    if (comment['author_name'] != null &&
        comment['author_name'].toString().isNotEmpty &&
        comment['author_name'] != "익명") {
      displayName = comment['author_name'].toString();
    } else if (comment['author_email'] != null) {
      displayName = comment['author_email'].toString().split('@')[0];
    }

    final bool canView =
        !isSecret ||
        (currentUserEmail != null &&
            comment['author_email'] == currentUserEmail) ||
        (currentUserEmail != null &&
            widget.post['author_email'] == currentUserEmail);

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                displayName,
                style: const TextStyle(
                  color: Color(0xFFC0FF00),
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (isSecret) ...[
                const SizedBox(width: 6),
                const Icon(Icons.lock, color: Colors.white24, size: 12),
              ],
            ],
          ),
          const SizedBox(height: 4),
          if (canView)
            Text(
              comment['content'],
              style: const TextStyle(color: Colors.white, fontSize: 14),
            )
          else
            const Text(
              "비밀 댓글입니다.",
              style: TextStyle(
                color: Colors.white24,
                fontSize: 14,
                fontStyle: FontStyle.italic,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCommentInput() {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 15,
        left: 20,
        right: 10,
        top: 10,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF2C2C2C),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: "비밀 댓글",
            icon: Icon(
              _isSecret ? Icons.lock : Icons.lock_open,
              color: _isSecret ? const Color(0xFFC0FF00) : Colors.white24,
            ),
            onPressed: () => setState(() => _isSecret = !_isSecret),
          ),
          Expanded(
            child: TextField(
              controller: _commentCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: "댓글을 입력하세요...",
                hintStyle: TextStyle(color: Colors.white24),
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send, color: Color(0xFFC0FF00)),
            onPressed: _submitComment,
          ),
        ],
      ),
    );
  }
}
