import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';

class RunningScreen extends StatefulWidget {
  final String? userEmail;
  const RunningScreen({super.key, this.userEmail});

  @override
  State<RunningScreen> createState() => _RunningScreenState();
}

class _RunningScreenState extends State<RunningScreen> {
  final MapController _mapController = MapController();
  List<LatLng> _routePoints = [];
  LatLng _currentLatLng = const LatLng(37.5665, 126.9780);

  Position? _lastPosition;
  double _totalDistance = 0.0;
  bool _isTracking = false;
  StreamSubscription<Position>? _positionStream;
  Timer? _timer;
  int _secondsElapsed = 0;

  @override
  void initState() {
    super.initState();
    _setInitialLocation();
  }

  Future<void> _setInitialLocation() async {
    try {
      Position position = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _currentLatLng = LatLng(position.latitude, position.longitude);
        });
        _mapController.move(_currentLatLng, 15.0);
      }
    } catch (e) {
      debugPrint("초기 위치 로드 실패: $e");
    }
  }

  void _startRunning() {
    setState(() {
      _isTracking = true;
      _totalDistance = 0.0;
      _secondsElapsed = 0;
      _routePoints = [];
      _lastPosition = null;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() => _secondsElapsed++);
    });

    _positionStream =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 2,
          ),
        ).listen((Position position) {
          LatLng newLatLng = LatLng(position.latitude, position.longitude);

          if (mounted) {
            setState(() {
              _currentLatLng = newLatLng;
              _routePoints.add(newLatLng);

              if (_lastPosition != null) {
                double distance = Geolocator.distanceBetween(
                  _lastPosition!.latitude,
                  _lastPosition!.longitude,
                  position.latitude,
                  position.longitude,
                );
                _totalDistance += distance;
              }
            });
            _mapController.move(newLatLng, 17.0);
          }
          _lastPosition = position;
        });
  }

  void _stopRunning() async {
    _timer?.cancel();
    _positionStream?.cancel();
    setState(() => _isTracking = false);

    if (widget.userEmail == null || _totalDistance < 1) {
      _showSnackBar("기록이 너무 짧거나 로그인이 필요합니다.");
      return;
    }

    try {
      await Supabase.instance.client.from('runs').insert({
        'user_email': widget.userEmail,
        'distance': double.parse((_totalDistance / 1000).toStringAsFixed(2)),
        'duration': _secondsElapsed,
        'pace': _calculatePace(),
      });
      _showSnackBar("기록 저장 완료! 🏆");
    } catch (e) {
      _showSnackBar("저장 실패: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLatLng,
              initialZoom: 15.0,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.my_pb',
              ),
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      color: const Color(0xFFC0FF00),
                      strokeWidth: 5.0,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _currentLatLng,
                    width: 20,
                    height: 20,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // 상단 통계 패널
          SafeArea(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                // ✅ withOpacity 대신 withValues(alpha: 0.9) 사용
                color: const Color(0xFF1C1C1C).withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem("TIME", _formatTime(_secondsElapsed)),
                  _buildStatItem(
                    "KM",
                    (_totalDistance / 1000).toStringAsFixed(2),
                  ),
                  _buildStatItem("PACE", _calculatePace()),
                ],
              ),
            ),
          ),

          // 하단 컨트롤 버튼
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 40),
              child: _buildStartStopButton(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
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

  Widget _buildStartStopButton() {
    return GestureDetector(
      onTap: () => _isTracking ? _stopRunning() : _startRunning(),
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: _isTracking ? Colors.red : const Color(0xFFC0FF00),
          shape: BoxShape.circle,
          boxShadow: [
            // ✅ withOpacity 대신 withValues(alpha: 0.3) 사용
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: Text(
            _isTracking ? "STOP" : "GO",
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: Colors.black,
              fontSize: 18,
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(int sec) {
    int m = sec ~/ 60;
    int s = sec % 60;
    return "${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
  }

  String _calculatePace() {
    if (_totalDistance < 1) return "0'00''";
    double km = _totalDistance / 1000;
    double minPerKm = (_secondsElapsed / 60) / km;
    int m = minPerKm.toInt();
    int s = ((minPerKm - m) * 60).toInt();
    return "$m'${s.toString().padLeft(2, '0')}''";
  }

  void _showSnackBar(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _positionStream?.cancel();
    super.dispose();
  }
}
