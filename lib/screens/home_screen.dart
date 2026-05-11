import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http; // ✅ 추가됨
import 'dart:convert'; // ✅ 추가됨

class HomeScreen extends StatefulWidget {
  final String? userEmail;
  const HomeScreen({super.key, this.userEmail});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _lastRun;
  bool _isLoading = true;

  // 🌡️ 날씨 관련 상태 변수
  String _temperature = "--°C";
  String _weatherStatus = "날씨 정보를 불러오는 중...";
  String _location = "Seoul, Korea";

  // ✅ [중요] 발급받은 API 키를 여기에 입력하세요!
  final String apiKey = "b4120fbb951fbf427dadbc60be30c275";

  @override
  void initState() {
    super.initState();
    _fetchLastRun();
    _fetchRealWeather(); // ✅ 실제 날씨 호출
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.userEmail != oldWidget.userEmail) {
      _fetchLastRun();
    }
  }

  // ✅ 실시간 날씨 데이터를 가져오는 함수
  Future<void> _fetchRealWeather() async {
    try {
      // 서울의 위도(lat), 경도(lon) 기준 호출
      final url = Uri.parse(
        'https://api.openweathermap.org/data/2.5/weather?lat=37.5665&lon=126.9780&appid=$apiKey&units=metric&lang=kr',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _temperature = "${data['main']['temp'].toStringAsFixed(1)}°C";
          _weatherStatus = data['weather'][0]['description']; // 예: '맑음', '구름조금'
          _location = data['name']; // 도시 이름
        });
      } else {
        debugPrint("날씨 API 에러: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("날씨 호출 에러: $e");
    }
  }

  Future<void> _fetchLastRun() async {
    if (widget.userEmail == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final data = await Supabase.instance.client
          .from('runs')
          .select()
          .eq('user_email', widget.userEmail!)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (mounted) {
        setState(() {
          _lastRun = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("홈 화면 데이터 로드 에러: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await _fetchLastRun();
            await _fetchRealWeather();
          },
          color: const Color(0xFFC0FF00),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Good Day,",
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
                const Text(
                  "Ready to Run?",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 30),

                _buildWeatherCard(),
                const SizedBox(height: 25),

                const Text(
                  "RECENT ACTIVITY",
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFFC0FF00),
                        ),
                      )
                    : _buildLastRunCard(),

                const SizedBox(height: 30),
                _buildTipCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWeatherCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2C2C2C), Color(0xFF1C1C1C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.location_on,
                    color: Color(0xFFC0FF00),
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _location,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _temperature,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _weatherStatus,
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
          const Icon(
            Icons.wb_sunny_rounded,
            color: Color(0xFFC0FF00),
            size: 55,
          ),
        ],
      ),
    );
  }

  Widget _buildLastRunCard() {
    if (_lastRun == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1C),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Column(
          children: [
            Icon(Icons.history, color: Colors.white10, size: 40),
            SizedBox(height: 10),
            Text(
              "아직 기록이 없습니다.\n첫 러닝을 시작해보세요!",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "최근 러닝",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                _lastRun!['created_at'].toString().substring(0, 10),
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
          const Divider(color: Colors.white10, height: 25),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStat("DISTANCE", "${_lastRun!['distance']}km"),
              _buildStat("PACE", _lastRun!['pace'].toString()),
              _buildStat(
                "TIME",
                "${(_lastRun!['duration'] / 60).toStringAsFixed(0)}m",
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 10)),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFFC0FF00),
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _buildTipCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFC0FF00).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFC0FF00).withValues(alpha: 0.2),
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.lightbulb_outline, color: Color(0xFFC0FF00)),
          SizedBox(width: 15),
          Expanded(
            child: Text(
              "꾸준함이 실력을 만듭니다. 오늘 하루도 고생 많으셨어요!",
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
