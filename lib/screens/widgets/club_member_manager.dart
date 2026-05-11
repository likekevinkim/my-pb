import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ClubMemberManager extends StatefulWidget {
  final Map<String, dynamic> club;
  final String currentUserEmail;

  const ClubMemberManager({
    super.key,
    required this.club,
    required this.currentUserEmail,
  });

  @override
  State<ClubMemberManager> createState() => _ClubMemberManagerState();
}

class _ClubMemberManagerState extends State<ClubMemberManager> {
  List<Map<String, dynamic>> _members = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchMembers();
  }

  Future<void> _fetchMembers() async {
    setState(() => _isLoading = true);
    try {
      final data = await Supabase.instance.client
          .from('club_members')
          .select()
          .eq('club_id', widget.club['id'])
          .order('status', ascending: false); // pending이 위로 오게 정렬 가능

      setState(() {
        _members = List<Map<String, dynamic>>.from(data);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("멤버 로드 에러: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateMemberStatus(
    int memberId,
    String status,
    int role,
  ) async {
    try {
      await Supabase.instance.client
          .from('club_members')
          .update({'status': status, 'role': role})
          .eq('id', memberId);
      _fetchMembers();
    } catch (e) {
      debugPrint("상태 업데이트 에러: $e");
    }
  }

  Future<void> _kickMember(int memberId) async {
    try {
      await Supabase.instance.client
          .from('club_members')
          .delete()
          .eq('id', memberId);
      _fetchMembers();
    } catch (e) {
      debugPrint("추방 에러: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading)
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFC0FF00)),
      );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.all(20.0),
          child: Text(
            "멤버 관리",
            style: TextStyle(
              color: Color(0xFFC0FF00),
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            itemCount: _members.length,
            itemBuilder: (context, index) {
              final m = _members[index];
              final bool isPending = m['status'] == 'pending';
              final bool isCreator =
                  m['user_email'] == widget.club['creator_email'];

              return Card(
                color: const Color(0xFF1C1C1C),
                margin: const EdgeInsets.symmetric(vertical: 5),
                child: ListTile(
                  title: Text(
                    m['user_email'],
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    isPending ? "승인 대기중" : (isCreator ? "클럽장" : "정회원"),
                    style: TextStyle(
                      color: isPending ? Colors.orange : Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                  trailing: isCreator
                      ? const Icon(Icons.stars, color: Color(0xFFC0FF00))
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isPending)
                              IconButton(
                                icon: const Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                ),
                                onPressed: () =>
                                    _updateMemberStatus(m['id'], 'approved', 1),
                              ),
                            IconButton(
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                color: Colors.redAccent,
                              ),
                              onPressed: () => _kickMember(m['id']),
                            ),
                          ],
                        ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
