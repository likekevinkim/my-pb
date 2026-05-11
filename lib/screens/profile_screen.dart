import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'signup_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String? userEmail;
  const ProfileScreen({super.key, this.userEmail});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _userName = "Runner";
  double _totalKm = 0.0;
  List<dynamic> _runHistory = [];
  List<double> _weeklyData = [0, 0, 0, 0, 0, 0, 0];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  // 화면이 다시 보일 때마다 데이터를 새로고침하기 위해 활용 (선택 사항)
  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.userEmail != oldWidget.userEmail) {
      _fetchData();
    }
  }

  Future<void> _fetchData() async {
    if (widget.userEmail == null) return;

    try {
      // 1. 프로필 정보 가져오기
      final profile = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('email', widget.userEmail!)
          .maybeSingle();

      // 2. 러닝 기록 가져오기
      final List<dynamic> runs = await Supabase.instance.client
          .from('runs')
          .select()
          .eq('user_email', widget.userEmail!)
          .order('created_at');

      double total = 0.0;
      List<double> weeklyTemp = [0, 0, 0, 0, 0, 0, 0];
      DateTime now = DateTime.now();

      // 이번 주 월요일 찾기
      DateTime monday = now.subtract(Duration(days: now.weekday - 1));
      monday = DateTime(monday.year, monday.month, monday.day);

      for (var r in runs) {
        // ⭐ 핵심 수정: 데이터를 가져올 때 null 체크 및 double 변환 강제
        final dynamic distanceValue = r['distance'];
        double dist = 0.0;

        if (distanceValue is int) {
          dist = distanceValue.toDouble();
        } else if (distanceValue is double) {
          dist = distanceValue;
        } else if (distanceValue is String) {
          dist = double.tryParse(distanceValue) ?? 0.0;
        }

        total += dist;

        // 주간 데이터 합산
        if (r['created_at'] != null) {
          DateTime runDate = DateTime.parse(r['created_at']);
          if (runDate.isAfter(monday.subtract(const Duration(seconds: 1)))) {
            int dayIndex = runDate.weekday - 1;
            if (dayIndex >= 0 && dayIndex < 7) {
              weeklyTemp[dayIndex] += dist;
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          if (profile != null) _userName = profile['name'] ?? "Runner";
          _runHistory = runs.reversed.toList();
          _totalKm = total;
          _weeklyData = weeklyTemp;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("데이터 로드 에러: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text(
          'MY STATS',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            onPressed: _fetchData,
            icon: const Icon(Icons.refresh, color: Color(0xFFC0FF00)),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFC0FF00)),
            )
          : RefreshIndicator(
              onRefresh: _fetchData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildTotalCard(),
                    const SizedBox(height: 25),
                    _buildWeeklyChart(),
                    const SizedBox(height: 30),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "RECENT ACTIVITY",
                        style: TextStyle(
                          color: Colors.grey,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _runHistory.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.only(top: 40),
                            child: Text(
                              "기록이 없습니다.",
                              style: TextStyle(color: Colors.white54),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _runHistory.length,
                            itemBuilder: (context, i) =>
                                _buildHistoryItem(_runHistory[i]),
                          ),
                    const SizedBox(height: 50),
                    TextButton(
                      onPressed: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SignupScreen(),
                        ),
                      ),
                      child: const Text(
                        "로그아웃",
                        style: TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildTotalCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: const Color(0xFFC0FF00),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$_userName님의 누적 거리",
            style: const TextStyle(
              color: Colors.black,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _totalKm.toStringAsFixed(2),
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 48,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 8, left: 5),
                child: Text(
                  "km",
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart() {
    double maxVal = _weeklyData.reduce((a, b) => a > b ? a : b);
    return Container(
      height: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(20),
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxVal < 1 ? 5 : (maxVal + 2),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                  if (value.toInt() >= 0 && value.toInt() < 7) {
                    return Text(
                      days[value.toInt()],
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    );
                  }
                  return const Text('');
                },
              ),
            ),
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(
            7,
            (i) => BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: _weeklyData[i],
                  color: const Color(0xFFC0FF00),
                  width: 12,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryItem(dynamic run) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          "${run['distance']} km",
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        subtitle: Text(
          "${run['created_at'].toString().substring(0, 10)}  |  ${run['pace']}",
          style: const TextStyle(color: Colors.grey),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          color: Colors.white24,
          size: 14,
        ),
      ),
    );
  }
}
