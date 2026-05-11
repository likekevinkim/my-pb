import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

class ClubPostEditor extends StatefulWidget {
  final int boardId;
  final int clubId;
  final String userEmail;
  final VoidCallback onSave;

  const ClubPostEditor({
    super.key,
    required this.boardId,
    required this.clubId,
    required this.userEmail,
    required this.onSave,
  });

  @override
  State<ClubPostEditor> createState() => _ClubPostEditorState();
}

class _ClubPostEditorState extends State<ClubPostEditor> {
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _contentCtrl = TextEditingController();

  bool _isSaving = false;
  final List<XFile> _images = [];

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage();

    if (picked.isNotEmpty) {
      setState(() {
        _images.addAll(picked);
      });
    }
  }

  // 🔥 핵심: author_name 완전 제거
  Future<void> _savePost() async {
    if (_titleCtrl.text.trim().isEmpty || _contentCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("제목과 내용을 입력하세요")));
      return;
    }

    setState(() => _isSaving = true);

    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception("로그인이 필요합니다.");
      }

      await supabase.from('club_posts').insert({
        'board_id': widget.boardId,
        'club_id': widget.clubId,
        'title': _titleCtrl.text.trim(),
        'content': _contentCtrl.text.trim(),

        // 🔥 핵심: 이것만 저장
        'author_id': user.id,

        'image_urls': [],
      });

      if (!mounted) return;

      widget.onSave();
      Navigator.pop(context);
    } catch (e) {
      debugPrint("❌ 게시글 저장 에러: $e");

      if (mounted) {
        setState(() => _isSaving = false);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Color(0xFF1C1C1C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        children: [
          // 상단
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              const Text(
                "글쓰기",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFFC0FF00),
                      ),
                    )
                  : TextButton(
                      onPressed: _savePost,
                      child: const Text(
                        "등록",
                        style: TextStyle(
                          color: Color(0xFFC0FF00),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
            ],
          ),

          const Divider(color: Colors.white10),

          // 제목
          TextField(
            controller: _titleCtrl,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            decoration: const InputDecoration(
              hintText: "제목",
              hintStyle: TextStyle(color: Colors.white24),
              border: InputBorder.none,
            ),
          ),

          const Divider(color: Colors.white10),

          // 내용
          Expanded(
            child: TextField(
              controller: _contentCtrl,
              maxLines: null,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: "내용을 입력하세요",
                hintStyle: TextStyle(color: Colors.white24),
                border: InputBorder.none,
              ),
            ),
          ),

          const Divider(color: Colors.white10),

          // 이미지
          if (_images.isNotEmpty)
            SizedBox(
              height: 90,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _images.length,
                itemBuilder: (context, i) => Container(
                  margin: const EdgeInsets.only(right: 10),
                  width: 90,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    image: DecorationImage(
                      image: FileImage(File(_images[i].path)),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),

          Row(
            children: [
              IconButton(
                onPressed: _pickImage,
                icon: const Icon(Icons.photo_library, color: Color(0xFFC0FF00)),
              ),
              const Spacer(),
              const Text(
                "COMMUNITY",
                style: TextStyle(color: Colors.white24, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
