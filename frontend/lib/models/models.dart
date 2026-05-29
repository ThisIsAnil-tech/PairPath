class User {
  final String uid;
  final String name;
  final String phone;
  final String battery;
  final String profilePic;

  User({
    required this.uid,
    required this.name,
    required this.phone,
    required this.battery,
    required this.profilePic,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      uid: json['uid'] ?? '',
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      battery: json['battery'] ?? '100',
      profilePic: json['profilePic'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'name': name,
      'phone': phone,
      'battery': battery,
      'profilePic': profilePic,
    };
  }
}

class SharingSession {
  final String sessionId;
  final String senderId;
  final String receiverId;
  final DateTime startTime;
  final DateTime endTime;
  final bool active;

  SharingSession({
    required this.sessionId,
    required this.senderId,
    required this.receiverId,
    required this.startTime,
    required this.endTime,
    required this.active,
  });

  factory SharingSession.fromJson(Map<String, dynamic> json) {
    return SharingSession(
      sessionId: json['sessionId'] ?? '',
      senderId: json['senderId'] ?? '',
      receiverId: json['receiverId'] ?? '',
      startTime: json['startTime'] != null 
          ? DateTime.parse(json['startTime']).toLocal() 
          : DateTime.now(),
      endTime: json['endTime'] != null 
          ? DateTime.parse(json['endTime']).toLocal() 
          : DateTime.now(),
      active: json['active'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sessionId': sessionId,
      'senderId': senderId,
      'receiverId': receiverId,
      'startTime': startTime.toUtc().toIso8601String(),
      'endTime': endTime.toUtc().toIso8601String(),
      'active': active,
    };
  }
}

class LiveLocation {
  final String uid;
  final double latitude;
  final double longitude;
  final double speed;
  final String status;
  final String battery;
  final bool approximateMode;

  LiveLocation({
    required this.uid,
    required this.latitude,
    required this.longitude,
    required this.speed,
    required this.status,
    required this.battery,
    required this.approximateMode,
  });

  factory LiveLocation.fromJson(Map<String, dynamic> json) {
    return LiveLocation(
      uid: json['uid'] ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      speed: (json['speed'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] ?? 'Idle',
      battery: json['battery'] ?? '100',
      approximateMode: json['approximateMode'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'latitude': latitude,
      'longitude': longitude,
      'speed': speed,
      'status': status,
      'battery': battery,
      'approximateMode': approximateMode,
    };
  }
}
