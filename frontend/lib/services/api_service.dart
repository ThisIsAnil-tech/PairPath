import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:latlong2/latlong.dart';

import '../models/models.dart';

class ApiService with ChangeNotifier {
  // Configurable base URL for testing
  String _baseUrl = 'http://localhost:8000';
  String get baseUrl => _baseUrl;
  set baseUrl(String url) {
    _baseUrl = url;
    notifyListeners();
  }

  User? _currentUser;
  User? get currentUser => _currentUser;

  List<SharingSession> _activeSessions = [];
  List<SharingSession> get activeSessions => _activeSessions;

  SharingSession? _currentSession;
  SharingSession? get currentSession => _currentSession;

  User? _partnerUser;
  User? get partnerUser => _partnerUser;

  LiveLocation? _partnerLocation;
  LiveLocation? get partnerLocation => _partnerLocation;

  LiveLocation? _myLocation;
  LiveLocation? get myLocation => _myLocation;

  bool _isSosAlertActive = false;
  bool get isSosAlertActive => _isSosAlertActive;

  bool _mySosActive = false;
  bool get mySosActive => _mySosActive;

  bool _approximateMode = false;
  bool get approximateMode => _approximateMode;

  double _speed = 0.0;
  double get speed => _speed;

  String _status = 'Idle';
  String get status => _status;

  int _batteryLevel = 94;
  int get batteryLevel => _batteryLevel;

  // Real-time states
  WebSocketChannel? _wsChannel;
  Timer? _mockGpsTimer;
  Timer? _pollingTimer;

  // Active path coordinates for live tracking simulation
  final List<LatLng> _mockRoutePoints = [
    const LatLng(37.7749, -122.4194), // Start (San Francisco)
    const LatLng(37.7765, -122.4210),
    const LatLng(37.7780, -122.4230),
    const LatLng(37.7800, -122.4215),
    const LatLng(37.7820, -122.4200),
    const LatLng(37.7845, -122.4180), // End (Coffee Shop)
  ];
  int _currentRouteIndex = 0;
  bool _isGpsSimulating = false;
  bool get isGpsSimulating => _isGpsSimulating;

  ApiService() {
    // Initial user location setup
    _myLocation = LiveLocation(
      uid: '',
      latitude: 37.7749,
      longitude: -122.4194,
      speed: 0.0,
      status: 'Idle',
      battery: '94',
      approximateMode: false,
    );
  }

  void logout() {
    _currentUser = null;
    _currentSession = null;
    _partnerUser = null;
    _partnerLocation = null;
    _activeSessions = [];
    _isSosAlertActive = false;
    _mySosActive = false;
    _stopWebSocket();
    _stopMockGps();
    _stopPolling();
    notifyListeners();
  }

  // --- REST CLIENTS ---

  Future<String> login(String phone) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': phone}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.statusCode == 200 ? response.body : '');
      return data['code'] ?? '123456';
    } else {
      throw Exception(jsonDecode(response.body)['detail'] ?? 'Login failed');
    }
  }

  Future<void> verifyOtp(String phone, String code) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/api/auth/verify'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': phone, 'code': code}),
    );

    if (response.statusCode == 200) {
      _currentUser = User.fromJson(jsonDecode(response.body));
      _myLocation = LiveLocation(
        uid: _currentUser!.uid,
        latitude: 37.7749,
        longitude: -122.4194,
        speed: 0.0,
        status: 'Idle',
        battery: _currentUser!.battery,
        approximateMode: _approximateMode,
      );
      
      // Pull sessions & start background pulling
      await fetchActiveSessions();
      _startPolling();
      notifyListeners();
    } else {
      throw Exception(jsonDecode(response.body)['detail'] ?? 'OTP verification failed');
    }
  }

  Future<List<User>> fetchAvailableUsers() async {
    if (_currentUser == null) return [];
    final response = await http.get(
      Uri.parse('$_baseUrl/api/users/list?exclude_uid=${_currentUser!.uid}'),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((x) => User.fromJson(x)).toList();
    } else {
      return [];
    }
  }

  Future<void> requestSession(String receiverPhone, int durationMinutes) async {
    if (_currentUser == null) return;
    
    final response = await http.post(
      Uri.parse('$_baseUrl/api/sessions/request'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'senderId': _currentUser!.uid,
        'receiverPhone': receiverPhone,
        'durationMinutes': durationMinutes,
      }),
    );

    if (response.statusCode == 200) {
      await fetchActiveSessions();
    } else {
      throw Exception(jsonDecode(response.body)['detail'] ?? 'Failed to send sharing request');
    }
  }

  Future<void> fetchActiveSessions() async {
    if (_currentUser == null) return;

    final response = await http.get(
      Uri.parse('$_baseUrl/api/sessions/active?uid=${_currentUser!.uid}'),
    );

    if (response.statusCode == 200) {
      final List<dynamic> list = jsonDecode(response.body);
      _activeSessions = list.map((x) => SharingSession.fromJson(x)).toList();
      
      // Determine if there is a fully accepted, ongoing active session
      // (a session where both are registered, active=True)
      final acceptedSessions = _activeSessions.where((s) => s.active).toList();
      
      if (acceptedSessions.isNotEmpty) {
        final session = acceptedSessions.first;
        // Check if session changed or was newly established
        if (_currentSession?.sessionId != session.sessionId) {
          _currentSession = session;
          await _loadSessionPartner(session.sessionId);
          _connectWebSocket(session.sessionId);
        }
      } else {
        if (_currentSession != null) {
          _currentSession = null;
          _partnerUser = null;
          _partnerLocation = null;
          _isSosAlertActive = false;
          _stopWebSocket();
          _stopMockGps();
        }
      }
      notifyListeners();
    }
  }

  Future<void> respondSession(String sessionId, bool accept) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/api/sessions/$sessionId/respond'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'accept': accept}),
    );

    if (response.statusCode == 200) {
      await fetchActiveSessions();
    } else {
      throw Exception(jsonDecode(response.body)['detail'] ?? 'Failed to respond to request');
    }
  }

  Future<void> revokeSession() async {
    if (_currentSession == null) return;
    final sessionId = _currentSession!.sessionId;

    // Send HTTP Revoke
    await http.post(Uri.parse('$_baseUrl/api/sessions/$sessionId/revoke'));
    
    // Broadcast websocket revoke
    _sendWebSocketMessage({'type': 'revoke'});

    // Clean states locally
    _currentSession = null;
    _partnerUser = null;
    _partnerLocation = null;
    _isSosAlertActive = false;
    _mySosActive = false;
    _stopWebSocket();
    _stopMockGps();
    await fetchActiveSessions();
  }

  Future<void> _loadSessionPartner(String sessionId) async {
    if (_currentUser == null) return;
    final response = await http.get(
      Uri.parse('$_baseUrl/api/sessions/$sessionId/partner?uid=${_currentUser!.uid}'),
    );

    if (response.statusCode == 200) {
      _partnerUser = User.fromJson(jsonDecode(response.body));
      
      // Load last cached location of partner
      final locRes = await http.get(
        Uri.parse('$_baseUrl/api/sessions/$sessionId/location/${_partnerUser!.uid}'),
      );
      if (locRes.statusCode == 200) {
        _partnerLocation = LiveLocation.fromJson(jsonDecode(locRes.body));
      }
    }
  }

  // --- WEBSOCKET SERVICES ---

  void _connectWebSocket(String sessionId) {
    if (_currentUser == null) return;
    _stopWebSocket();

    final wsUrl = _baseUrl.replaceFirst('http', 'ws');
    final socketUri = Uri.parse('$wsUrl/ws/session/$sessionId/${_currentUser!.uid}');
    
    try {
      _wsChannel = WebSocketChannel.connect(socketUri);
      _wsChannel!.stream.listen(
        (message) {
          _handleWebSocketMessage(message);
        },
        onError: (err) {
          print("WebSocket connection error: $err");
        },
        onDone: () {
          print("WebSocket channel closed.");
        }
      );

      // Trigger initial location transmit
      _sendLocationUpdate();
    } catch (e) {
      print("Error connecting to WebSocket: $e");
    }
  }

  void _stopWebSocket() {
    _wsChannel?.sink.close();
    _wsChannel = null;
  }

  void _sendWebSocketMessage(Map<String, dynamic> msg) {
    if (_wsChannel != null) {
      _wsChannel!.sink.add(jsonEncode(msg));
    }
  }

  void _handleWebSocketMessage(String message) {
    final Map<String, dynamic> data = jsonDecode(message);
    final msgType = data['type'];

    if (msgType == 'location_update') {
      _partnerLocation = LiveLocation.fromJson(data);
      notifyListeners();
    } else if (msgType == 'sos_alert') {
      _isSosAlertActive = data['active'] ?? false;
      notifyListeners();
    } else if (msgType == 'reached_safely' || msgType == 'revoke') {
      _currentSession = null;
      _partnerUser = null;
      _partnerLocation = null;
      _isSosAlertActive = false;
      _mySosActive = false;
      _stopWebSocket();
      _stopMockGps();
      fetchActiveSessions();
    }
  }

  void _sendLocationUpdate() {
    if (_currentUser == null || _currentSession == null) return;
    
    // Apply privacy blurring if approximate mode is active
    double sharedLat = _myLocation!.latitude;
    double sharedLng = _myLocation!.longitude;

    if (_approximateMode) {
      // Add standard offset within ~500 meters (~0.004 degrees)
      final random = Random();
      final offsetLat = (random.nextDouble() - 0.5) * 0.005;
      final offsetLng = (random.nextDouble() - 0.5) * 0.005;
      sharedLat += offsetLat;
      sharedLng += offsetLng;
    }

    _sendWebSocketMessage({
      'type': 'location_update',
      'latitude': sharedLat,
      'longitude': sharedLng,
      'speed': _speed,
      'status': _status,
      'battery': _batteryLevel.toString(),
      'approximateMode': _approximateMode
    });
  }

  // --- SIMULATED GPS & BATTERY ENGINE ---

  void startMockGps() {
    if (_isGpsSimulating) return;
    _isGpsSimulating = true;
    _currentRouteIndex = 0;
    _status = 'Driving';
    _speed = 35.0; // km/h
    
    _mockGpsTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_currentSession == null || !_isGpsSimulating) {
        _stopMockGps();
        return;
      }

      // Advance along path
      _currentRouteIndex = (_currentRouteIndex + 1) % _mockRoutePoints.length;
      final point = _mockRoutePoints[_currentRouteIndex];

      // Update local telemetry
      _batteryLevel = max(5, _batteryLevel - 1); // Slowly drain battery
      if (_currentRouteIndex == 0) {
        _status = 'Idle';
        _speed = 0.0;
      } else if (_currentRouteIndex == _mockRoutePoints.length - 1) {
        _status = 'Walking';
        _speed = 4.5;
      } else {
        _status = 'Driving';
        _speed = 42.0;
      }

      _myLocation = LiveLocation(
        uid: _currentUser!.uid,
        latitude: point.latitude,
        longitude: point.longitude,
        speed: _speed,
        status: _status,
        battery: _batteryLevel.toString(),
        approximateMode: _approximateMode,
      );

      _sendLocationUpdate();
      notifyListeners();
    });
    notifyListeners();
  }

  void _stopMockGps() {
    _mockGpsTimer?.cancel();
    _mockGpsTimer = null;
    _isGpsSimulating = false;
    _speed = 0.0;
    _status = 'Idle';
    notifyListeners();
  }

  void toggleApproximateMode(bool value) {
    _approximateMode = value;
    _sendLocationUpdate();
    notifyListeners();
  }

  void toggleMySos() {
    _mySosActive = !_mySosActive;
    _sendWebSocketMessage({
      'type': 'sos_alert',
      'active': _mySosActive
    });
    notifyListeners();
  }

  void clickReachedSafely() {
    _sendWebSocketMessage({'type': 'reached_safely'});
    _currentSession = null;
    _partnerUser = null;
    _partnerLocation = null;
    _isSosAlertActive = false;
    _mySosActive = false;
    _stopWebSocket();
    _stopMockGps();
    fetchActiveSessions();
  }

  // --- BACKGROUND POLLING FOR INCOMING REQUESTS ---

  void _startPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_currentUser != null) {
        fetchActiveSessions();
      }
    });
  }

  void _stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  // --- UTILITIES (DISTANCE & ETA) ---

  double getDistanceBetweenUsers() {
    if (_myLocation == null || _partnerLocation == null) return 0.0;
    
    // Haversine formula
    const double r = 6371; // Earth's radius in km
    final double dLat = _toRadians(_partnerLocation!.latitude - _myLocation!.latitude);
    final double dLng = _toRadians(_partnerLocation!.longitude - _myLocation!.longitude);
    
    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(_myLocation!.latitude)) * cos(_toRadians(_partnerLocation!.latitude)) *
        sin(dLng / 2) * sin(dLng / 2);
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return r * c; // Distance in kilometers
  }

  String getEtaString() {
    final double distance = getDistanceBetweenUsers();
    if (distance == 0.0) return '0 mins';
    
    // Assume average speed of 25 km/h for mock calculation
    final double speedKmh = _speed > 0 ? _speed : 25.0;
    final double hours = distance / speedKmh;
    final int minutes = (hours * 60).round();
    
    if (minutes < 1) return 'Under a min';
    return '$minutes mins';
  }

  double _toRadians(double degree) {
    return degree * pi / 180;
  }
}
