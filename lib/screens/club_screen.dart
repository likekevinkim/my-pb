import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class ClubScreen extends StatefulWidget {
  final String? userEmail;
  // ✅ 부모(MainNavigation)로부터 상세 화면 입장을 제어할 함수
  final Function(Map<String, dynamic>) onEnterClub;

  const ClubScreen({super.key, this.userEmail, required this.onEnterClub});

  @override
  State<ClubScreen> createState() => _ClubScreenState();
}

class _ClubScreenState extends State<ClubScreen> {
  List<dynamic> _clubs = [];
  List<int> _myJoinedClubIds = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    await Future.wait([_fetchMyJoinedClubs(), _fetchClubs()]);
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _fetchMyJoinedClubs() async {
    if (widget.userEmail == null) return;
    try {
      final List<dynamic> data = await Supabase.instance.client
          .from('club_members')
          .select('club_id')
          .eq('user_email', widget.userEmail!)
          .eq('status', 'approved');
      if (mounted) {
        setState(() {
          _myJoinedClubIds = data
              .map((item) => int.parse(item['club_id'].toString()))
              .toList();
        });
      }
    } catch (e) {
      debugPrint("가입 정보 로드 에러: $e");
    }
  }

  Future<void> _fetchClubs() async {
    try {
      final data = await Supabase.instance.client
          .from('clubs')
          .select()
          .order('created_at', ascending: false);
      if (mounted) setState(() => _clubs = data);
    } catch (e) {
      debugPrint("클럽 로드 에러: $e");
    }
  }

  // ✅ 클럽 카드 클릭 시 상세 로직 (인사말 노출 및 조건부 입장)
  void _onClubTap(Map<String, dynamic> club, bool isJoined) {
    final bool isPublic = club['is_public'] ?? true;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          club['name'],
          style: const TextStyle(
            color: Color(0xFFC0FF00),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "클럽장의 인사말",
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Text(
              club['description'] ?? "환영합니다! myPB 클럽입니다.",
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
            const SizedBox(height: 20),
            // 비공개 클럽이면서 미가입자인 경우 안내 문구
            if (!isJoined && !isPublic)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.lock_person, color: Colors.redAccent, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "비공개 클럽입니다. 클럽 가입 및 승인 후 내부 서비스를 이용하실 수 있습니다.",
                        style: TextStyle(color: Colors.redAccent, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("닫기", style: TextStyle(color: Colors.grey)),
          ),
          if (isJoined || isPublic)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC0FF00),
              ),
              onPressed: () {
                Navigator.pop(context);
                widget.onEnterClub(club);
              },
              child: const Text(
                "입장하기",
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          else
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC0FF00),
              ),
              onPressed: () {
                Navigator.pop(context);
                _handleJoinOrApply(club);
              },
              child: const Text(
                "가입 신청",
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

  Future<void> _handleJoinOrApply(Map<String, dynamic> club) async {
    if (widget.userEmail == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("로그인이 필요합니다.")));
      return;
    }

    final int clubId = int.parse(club['id'].toString());

    try {
      final existing = await Supabase.instance.client
          .from('club_members')
          .select('id,status')
          .eq('club_id', clubId)
          .eq('user_email', widget.userEmail!)
          .maybeSingle();

      if (existing != null) {
        if (!mounted) return;
        final status = (existing['status'] ?? '').toString();
        final msg = status == 'approved'
            ? "이미 가입된 클럽입니다."
            : "이미 가입 신청 대기 중입니다.";
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
        return;
      }

      final bool requiresApproval = club['requires_approval'] == true;
      final String status = requiresApproval ? 'pending' : 'approved';

      await Supabase.instance.client.from('club_members').insert({
        'club_id': clubId,
        'user_email': widget.userEmail,
        'role': 'member',
        'status': status,
      });

      await _loadInitialData();
      if (!mounted) return;

      final String snackMsg = requiresApproval
          ? "가입 신청이 완료되었습니다."
          : "클럽 가입이 완료되었습니다.";
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(snackMsg)));

      if (!requiresApproval) {
        widget.onEnterClub(club);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("가입 처리 실패: $e")));
    }
  }

  Future<String> _getCurrentLocationAddr() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return "권한 거부됨";
      }
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      await setLocaleIdentifier("ko_KR");
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        return "${place.administrativeArea ?? ""} ${place.subLocality ?? place.locality ?? ""}"
            .trim();
      }
      return "위치 찾기 실패";
    } catch (e) {
      return "위치 조회 실패";
    }
  }

  void _showCreateClubDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    bool isPublic = true;
    bool reqAppr = false;
    bool isLocLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDS) => AlertDialog(
          backgroundColor: const Color(0xFF1C1C1C),
          title: const Text(
            "새 클럽 만들기",
            style: TextStyle(
              color: Color(0xFFC0FF00),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: "클럽명"),
                ),
                TextField(
                  controller: descCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: "소개 (인사말)"),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: locCtrl,
                        readOnly: true,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                        decoration: const InputDecoration(labelText: "지역"),
                      ),
                    ),
                    IconButton(
                      onPressed: isLocLoading
                          ? null
                          : () async {
                              setDS(() => isLocLoading = true);
                              String addr = await _getCurrentLocationAddr();
                              setDS(() {
                                locCtrl.text = addr;
                                isLocLoading = false;
                              });
                            },
                      icon: isLocLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFC0FF00),
                              ),
                            )
                          : const Icon(
                              Icons.my_location,
                              color: Color(0xFFC0FF00),
                            ),
                    ),
                  ],
                ),
                SwitchListTile(
                  title: const Text(
                    "공개 클럽 (누구나 검색 가능)",
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  value: isPublic,
                  activeThumbColor: const Color(0xFFC0FF00),
                  onChanged: (v) => setDS(() => isPublic = v),
                ),
                SwitchListTile(
                  title: const Text(
                    "가입 승인제 (방장 승인 필요)",
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  value: reqAppr,
                  activeThumbColor: const Color(0xFFC0FF00),
                  onChanged: (v) => setDS(() => reqAppr = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("취소"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC0FF00),
              ),
              onPressed: () async {
                if (nameCtrl.text.isNotEmpty && widget.userEmail != null) {
                  try {
                    final club = await Supabase.instance.client
                        .from('clubs')
                        .insert({
                          'name': nameCtrl.text,
                          'description': descCtrl.text,
                          'location': locCtrl.text,
                          'creator_email': widget.userEmail,
                          'is_public': isPublic,
                          'requires_approval': reqAppr,
                        })
                        .select()
                        .single();
                    await Supabase.instance.client.from('club_members').insert({
                      'club_id': club['id'],
                      'user_email': widget.userEmail,
                      'role': 'admin',
                      'status': 'approved',
                    });
                    if (mounted) {
                      Navigator.pop(context);
                      _loadInitialData();
                    }
                  } catch (e) {
                    debugPrint("생성 에러: $e");
                  }
                }
              },
              child: const Text(
                "생성하기",
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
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
      appBar: AppBar(
        title: const Text(
          "CLUBS",
          style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _showCreateClubDialog,
            icon: const Icon(
              Icons.add_circle_outline,
              color: Color(0xFFC0FF00),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadInitialData,
        color: const Color(0xFFC0FF00),
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFFC0FF00)),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _clubs.length,
                itemBuilder: (context, index) {
                  final club = _clubs[index];
                  final int clubId = int.parse(club['id'].toString());
                  bool isJoined = _myJoinedClubIds.contains(clubId);

                  return _buildClubCard(club, isJoined);
                },
              ),
      ),
    );
  }

  Widget _buildClubCard(Map<String, dynamic> club, bool isJoined) {
    final bool isPublic = club['is_public'] ?? true;

    return GestureDetector(
      onTap: () => _onClubTap(club, isJoined), // 카드 전체 클릭 시 상세/가입 안내 팝업
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1C),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isJoined
                ? const Color(0xFFC0FF00).withOpacity(0.3)
                : Colors.white10,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC0FF00).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    club['location'] ?? "전국",
                    style: const TextStyle(
                      color: Color(0xFFC0FF00),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (!isPublic)
                  const Icon(Icons.lock_outline, color: Colors.grey, size: 14),
                const Spacer(),
                if (isJoined)
                  const Text(
                    "나의 클럽",
                    style: TextStyle(
                      color: Color(0xFFC0FF00),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              club['name'],
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              club['description'] ?? "",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const Divider(color: Colors.white10, height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "방장: ${club['creator_email'].split('@')[0]}",
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isJoined || isPublic
                        ? Colors.white10
                        : const Color(0xFFC0FF00),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isJoined ? "입장하기" : (isPublic ? "구경하기" : "가입신청"),
                    style: TextStyle(
                      color: isJoined || isPublic ? Colors.white : Colors.black,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
