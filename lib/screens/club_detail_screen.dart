import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'widgets/club_member_manager.dart';
import 'widgets/club_board_view.dart';

class ClubDetailScreen extends StatefulWidget {
  final Map<String, dynamic> club;
  final String userEmail;
  final bool isAdmin;
  final VoidCallback onBack;

  const ClubDetailScreen({
    super.key,
    required this.club,
    required this.userEmail,
    required this.isAdmin,
    required this.onBack,
  });

  @override
  State<ClubDetailScreen> createState() => _ClubDetailScreenState();
}

class _ClubDetailScreenState extends State<ClubDetailScreen> {
  late Map<String, dynamic> _currentClub;
  List<Map<String, dynamic>> _boards = [];
  bool _isLoading = true;

  String _selectedMenu = "홈";
  int? _selectedBoardId;

  @override
  void initState() {
    super.initState();
    _currentClub = widget.club;
    _fetchInitialData();
  }

  Future<void> _fetchInitialData() async {
    setState(() => _isLoading = true);
    try {
      final data = await Supabase.instance.client
          .from('club_boards')
          .select()
          .eq('club_id', _currentClub['id'])
          .order('order_index', ascending: true);

      if (mounted) {
        setState(() {
          _boards = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("초기 데이터 로드 실패: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showClubSettings() {
    final nameCtrl = TextEditingController(text: _currentClub['name']);
    final descCtrl = TextEditingController(
      text: _currentClub['description'] ?? "",
    );
    bool isPrivate = _currentClub['is_private'] ?? false;
    bool isAutoApproval = _currentClub['is_auto_approval'] ?? false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C1C),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDS) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "클럽 설정",
                style: TextStyle(
                  color: Color(0xFFC0FF00),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextField(
                controller: nameCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: "클럽 이름"),
              ),
              TextField(
                controller: descCtrl,
                style: const TextStyle(color: Colors.white),
                maxLines: 3,
                decoration: const InputDecoration(labelText: "클럽 소개 (인사말)"),
              ),
              SwitchListTile(
                title: const Text("즉시 가입"),
                value: isAutoApproval,
                activeColor: const Color(0xFFC0FF00),
                onChanged: (v) => setDS(() => isAutoApproval = v),
              ),
              SwitchListTile(
                title: const Text("비공개"),
                value: isPrivate,
                activeColor: const Color(0xFFC0FF00),
                onChanged: (v) => setDS(() => isPrivate = v),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC0FF00),
                  ),
                  onPressed: () async {
                    final updated = await Supabase.instance.client
                        .from('clubs')
                        .update({
                          'name': nameCtrl.text,
                          'description': descCtrl.text,
                          'is_private': isPrivate,
                          'is_auto_approval': isAutoApproval,
                        })
                        .eq('id', _currentClub['id'])
                        .select()
                        .single();

                    setState(() => _currentClub = updated);
                    Navigator.pop(ctx);
                  },
                  child: const Text(
                    "설정 저장",
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainBody() {
    if (_isLoading)
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFC0FF00)),
      );

    if (_selectedMenu == "멤버관리") {
      return ClubMemberManager(
        club: _currentClub,
        currentUserEmail: widget.userEmail,
      );
    }

    if (_selectedBoardId != null) {
      return ClubBoardView(
        boardId: _selectedBoardId!,
        boardName: _selectedMenu,
        clubId: _currentClub['id'],
        userEmail: widget.userEmail,
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // ✅ Icons.Sensors 를 Icons.sensors (소문자)로 수정
            const Icon(Icons.sensors, size: 80, color: Color(0xFFC0FF00)),
            const SizedBox(height: 20),
            // ✅ 여기서 const를 제거해야 변수(_currentClub['name'])를 사용할 수 있습니다.
            Text(
              _currentClub['name'] ?? "myPB 클럽",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _currentClub['description'] ?? "함께 달리는 즐거움, myPB",
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: Row(
        children: [
          _buildSidebar(),
          Container(width: 1, color: Colors.white10),
          Expanded(
            child: Column(
              children: [
                AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white70),
                    onPressed: widget.onBack,
                  ),
                  title: Text(_currentClub['name'] ?? ''),
                  actions: [
                    if (widget.userEmail == _currentClub['creator_email'])
                      IconButton(
                        icon: const Icon(
                          Icons.settings,
                          color: Color(0xFFC0FF00),
                        ),
                        onPressed: _showClubSettings,
                      ),
                  ],
                ),
                Expanded(child: _buildMainBody()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    final logoUrl = _currentClub['logo_url'];
    final isOwner = widget.userEmail == _currentClub['creator_email'];

    return Container(
      width: 250,
      color: const Color(0xFF1C1C1C),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 60, 20, 30),
            color: const Color(0xFF2C2C2C),
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: const Color(0xFFC0FF00),
                  backgroundImage: (logoUrl != null)
                      ? NetworkImage(logoUrl)
                      : null,
                  child: (logoUrl == null)
                      ? const Icon(Icons.group, color: Colors.black)
                      : null,
                ),
                const SizedBox(height: 15),
                Text(
                  _currentClub['name'] ?? '',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                _buildMenuTile(
                  Icons.home,
                  "클럽 홈",
                  isSelected: _selectedMenu == "홈",
                  onTap: () => setState(() {
                    _selectedMenu = "홈";
                    _selectedBoardId = null;
                  }),
                ),
                const Divider(color: Colors.white10),
                ..._boards.map(
                  (b) => _buildMenuTile(
                    Icons.assignment_outlined,
                    b['name'],
                    isSelected: _selectedBoardId == b['id'],
                    onTap: () => setState(() {
                      _selectedMenu = b['name'];
                      _selectedBoardId = b['id'];
                    }),
                  ),
                ),
              ],
            ),
          ),
          if (isOwner) ...[
            Container(height: 1, color: Colors.white10),
            _buildMenuTile(
              Icons.people,
              "멤버 관리",
              color: const Color(0xFFC0FF00),
              isSelected: _selectedMenu == "멤버관리",
              onTap: () => setState(() {
                _selectedMenu = "멤버관리";
                _selectedBoardId = null;
              }),
            ),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }

  Widget _buildMenuTile(
    IconData icon,
    String title, {
    required VoidCallback onTap,
    bool isSelected = false,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isSelected ? const Color(0xFFC0FF00) : (color ?? Colors.white70),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isSelected ? const Color(0xFFC0FF00) : (color ?? Colors.white),
        ),
      ),
      onTap: onTap,
    );
  }
}
