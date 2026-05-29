import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/models.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    // Periodically re-center map if users are active
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fitMapToUsers();
    });
  }

  void _fitMapToUsers() {
    final api = Provider.of<ApiService>(context, listen: false);
    if (api.myLocation != null && api.partnerLocation != null) {
      final myLatLng = LatLng(api.myLocation!.latitude, api.myLocation!.longitude);
      final partnerLatLng = LatLng(api.partnerLocation!.latitude, api.partnerLocation!.longitude);
      
      // Calculate center point
      final double centerLat = (myLatLng.latitude + partnerLatLng.latitude) / 2;
      final double centerLng = (myLatLng.longitude + partnerLatLng.longitude) / 2;
      
      _mapController.move(LatLng(centerLat, centerLng), 14.5);
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = Provider.of<ApiService>(context);
    final myLoc = api.myLocation;
    final partnerLoc = api.partnerLocation;
    final partnerUser = api.partnerUser;

    if (myLoc == null || partnerLoc == null || partnerUser == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFFAF9F6),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFC5A880)),
        ),
      );
    }

    final myLatLng = LatLng(myLoc.latitude, myLoc.longitude);
    final partnerLatLng = LatLng(partnerLoc.latitude, partnerLoc.longitude);

    // Dynamic computations
    final distance = api.getDistanceBetweenUsers();
    final eta = api.getEtaString();

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      body: Stack(
        children: [
          // 1. INTERACTIVE LIGHT WARM MAP LAYER (CartoDB Voyager)
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: myLatLng,
              initialZoom: 14.5,
              maxZoom: 18.0,
              minZoom: 10.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'com.pairpath.app',
              ),
              
              // Privacy circle around approximate location
              CircleLayer(
                circles: [
                  if (myLoc.approximateMode)
                    CircleMarker(
                      point: myLatLng,
                      radius: 350.0, // in meters
                      useRadiusInMeter: true,
                      color: const Color(0xFFC5A880).withOpacity(0.15),
                      borderColor: const Color(0xFFC5A880).withOpacity(0.4),
                      borderStrokeWidth: 2,
                    ),
                  if (partnerLoc.approximateMode)
                    CircleMarker(
                      point: partnerLatLng,
                      radius: 350.0,
                      useRadiusInMeter: true,
                      color: const Color(0xFF8FA79B).withOpacity(0.15),
                      borderColor: const Color(0xFF8FA79B).withOpacity(0.4),
                      borderStrokeWidth: 2,
                    ),
                ],
              ),

              // Route Line connecting users
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: [myLatLng, partnerLatLng],
                    color: const Color(0xFFC5A880).withOpacity(0.6),
                    strokeWidth: 4.0,
                    isDotted: true,
                  ),
                ],
              ),

              // Custom avatar pins representing the users
              MarkerLayer(
                markers: [
                  // Current User (Alice) Marker
                  Marker(
                    point: myLatLng,
                    width: 70,
                    height: 70,
                    child: _buildAvatarMarker(api.currentUser!.profilePic, const Color(0xFFC5A880), myLoc.approximateMode),
                  ),
                  // Partner (Bob) Marker
                  Marker(
                    point: partnerLatLng,
                    width: 70,
                    height: 70,
                    child: _buildAvatarMarker(partnerUser.profilePic, const Color(0xFF8FA79B), partnerLoc.approximateMode),
                  ),
                ],
              ),
            ],
          ),

          // 2. TOP FLOATING TELEMETRY PANEL HUD
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  // Back button
                  CircleAvatar(
                    backgroundColor: Colors.white,
                    radius: 22,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFEADBC8)),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF2C2A29), size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Telemetry detail card
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.95),
                        borderRadius: BorderRadius.circular(20.0),
                        border: Border.all(color: const Color(0xFFEADBC8)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF8C7E6C).withOpacity(0.08),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          )
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildTelemetryItem(Icons.location_on_rounded, 'Distance', '${distance.toStringAsFixed(2)} km'),
                          Container(width: 1, height: 30, color: const Color(0xFFEADBC8)),
                          _buildTelemetryItem(Icons.alarm_rounded, 'ETA', eta),
                          Container(width: 1, height: 30, color: const Color(0xFFEADBC8)),
                          _buildTelemetryItem(
                            myLoc.status == 'Walking' 
                                ? Icons.directions_walk_rounded 
                                : myLoc.status == 'Driving' 
                                    ? Icons.directions_car_rounded 
                                    : Icons.stop_circle_rounded, 
                            'Status', 
                            myLoc.status
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. BOTTOM FLOATING CONTROLLER / UTILITY SHEET
          Align(
            alignment: Alignment.bottomCenter,
            child: _buildBottomControlSheet(context, api, myLoc, partnerLoc, partnerUser),
          ),

          // 4. CRITICAL EMERGENCY SOS WARNING SYSTEM OVERLAY
          if (api.isSosAlertActive)
            _buildIncomingSosAlertOverlay(context, api, partnerUser),
        ],
      ),
    );
  }

  Widget _buildAvatarMarker(String imageUri, Color glowColor, bool isApprox) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            // Pulse Glow Ring
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: glowColor.withOpacity(0.4),
                    blurRadius: 10,
                    spreadRadius: 2,
                  )
                ],
              ),
            ),
            // Avatar frame
            CircleAvatar(
              radius: 22,
              backgroundColor: glowColor,
              child: CircleAvatar(
                radius: 19.5,
                backgroundImage: NetworkImage(imageUri),
              ),
            ),
            // Tiny privacy indicator icon on avatar if approximate
            if (isApprox)
              const Positioned(
                bottom: 0,
                right: 0,
                child: CircleAvatar(
                  radius: 8,
                  backgroundColor: Colors.amber,
                  child: Icon(Icons.visibility_off_rounded, size: 10, color: Colors.black),
                ),
              )
          ],
        ),
        // Tiny down caret pointing
        Icon(Icons.arrow_drop_down_rounded, color: glowColor, size: 24),
      ],
    );
  }

  Widget _buildTelemetryItem(IconData icon, String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: const Color(0xFFC5A880)),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Color(0xFF7C7A79), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
          ],
        ),
        const SizedBox(height: 3),
        Text(value, style: const TextStyle(color: Color(0xFF2C2A29), fontSize: 13, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildBottomControlSheet(BuildContext context, ApiService api, LiveLocation myLoc, LiveLocation partnerLoc, User partnerUser) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF9F6), // Warm Ivory White
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(30.0),
          topRight: Radius.circular(30.0),
        ),
        border: Border.all(color: const Color(0xFFEADBC8), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8C7E6C).withOpacity(0.08),
            blurRadius: 25,
            offset: const Offset(0, -10),
          )
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag Notch Indicator
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFEADBC8),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // User Info & Status Badges
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('SHARING WITH', style: TextStyle(color: Color(0xFF7C7A79), fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 0.8)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundImage: NetworkImage(partnerUser.profilePic),
                      ),
                      const SizedBox(width: 8),
                      Text(partnerUser.name, style: const TextStyle(color: Color(0xFF2C2A29), fontWeight: FontWeight.bold, fontSize: 15, fontFamily: 'Outfit')),
                    ],
                  ),
                ],
              ),
              // Battery Status displays
              Row(
                children: [
                  _buildBatteryPill('Me', api.batteryLevel),
                  const SizedBox(width: 8),
                  _buildBatteryPill(partnerUser.name.split(' ')[0], int.parse(partnerLoc.battery)),
                ],
              ),
            ],
          ),
          const Divider(color: Color(0xFFEADBC8), height: 28),

          // Privacy Settings & GPS Simulation Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 1. Approximate Mode Toggle
              Row(
                children: [
                  Icon(
                    myLoc.approximateMode ? Icons.visibility_off_rounded : Icons.visibility_rounded, 
                    color: myLoc.approximateMode ? Colors.amber : const Color(0xFFC5A880)
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Approximate Mode', style: TextStyle(color: Color(0xFF2C2A29), fontWeight: FontWeight.bold, fontSize: 12)),
                      Text(
                        myLoc.approximateMode ? 'Blurring actual path (~500m)' : 'Sharing precise location',
                        style: TextStyle(color: myLoc.approximateMode ? Colors.amber : const Color(0xFF7C7A79), fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),
              Switch(
                value: myLoc.approximateMode,
                activeColor: Colors.amber,
                inactiveThumbColor: const Color(0xFFC5A880),
                inactiveTrackColor: const Color(0xFFEADBC8).withOpacity(0.5),
                onChanged: (val) {
                  api.toggleApproximateMode(val);
                },
              ),
            ],
          ),
          const SizedBox(height: 12),

          // GPS Simulation control bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F1EA), // Cream White
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFEADBC8)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      api.isGpsSimulating ? Icons.directions_car_rounded : Icons.pause_circle_filled_rounded,
                      color: api.isGpsSimulating ? const Color(0xFF8FA79B) : const Color(0xFFC5A880),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('GPS Route Simulation', style: TextStyle(color: Color(0xFF2C2A29), fontWeight: FontWeight.bold, fontSize: 11)),
                        Text(
                          api.isGpsSimulating ? 'Simulating journey (moving)...' : 'Simulation paused',
                          style: const TextStyle(color: Color(0xFF7C7A79), fontSize: 10),
                        ),
                      ],
                    ),
                  ],
                ),
                ElevatedButton(
                  onPressed: () {
                    if (api.isGpsSimulating) {
                      api.logout(); 
                    } else {
                      api.startMockGps();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: api.isGpsSimulating ? Colors.redAccent.withOpacity(0.15) : const Color(0xFF8FA79B).withOpacity(0.15),
                    foregroundColor: api.isGpsSimulating ? Colors.redAccent : const Color(0xFF738E80),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  child: Text(api.isGpsSimulating ? 'Stop Route' : 'Start Route', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Bottom Action row: Reached Safely, SOS, Stop Sharing
          Row(
            children: [
              // SOS Button
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    api.toggleMySos();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: api.mySosActive ? Colors.red : const Color(0xFFDC2626).withOpacity(0.1),
                    foregroundColor: api.mySosActive ? Colors.white : const Color(0xFFDC2626),
                    side: BorderSide(color: Colors.red.withOpacity(0.3)),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.sos_rounded, size: 20),
                      const SizedBox(width: 4),
                      Text(api.mySosActive ? 'Cancel SOS' : 'TRIGGER SOS', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Reached Safely
              Expanded(
                flex: 3,
                child: ElevatedButton(
                  onPressed: () {
                    api.clickReachedSafely();
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Notified partner you reached safely! Sharing terminated.')),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8FA79B), // Soft Sage Green
                    foregroundColor: Colors.white,
                    elevation: 1,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_outline_rounded, size: 18),
                      SizedBox(width: 6),
                      Text('Reached Safely', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Instant Revoke Trash bin
              CircleAvatar(
                backgroundColor: const Color(0xFFFAF9F6),
                radius: 24,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFEADBC8), width: 1.5),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.cancel_outlined, color: Colors.redAccent, size: 22),
                    onPressed: () {
                      api.revokeSession();
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Mutual sharing revoked instantly!')),
                      );
                    },
                  ),
                ),
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildBatteryPill(String name, int level) {
    final low = level < 15;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: low ? Colors.redAccent.withOpacity(0.1) : const Color(0xFFF4F1EA),
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: low ? Colors.redAccent.withOpacity(0.3) : const Color(0xFFEADBC8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            low ? Icons.battery_alert_rounded : Icons.battery_std_rounded, 
            color: low ? Colors.redAccent : const Color(0xFF738E80), 
            size: 13
          ),
          const SizedBox(width: 4),
          Text('$name: $level%', style: TextStyle(color: low ? Colors.redAccent : const Color(0xFF2C2A29), fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildIncomingSosAlertOverlay(BuildContext context, ApiService api, User partnerUser) {
    return Container(
      color: const Color(0xFFFAF9F6).withOpacity(0.98), // High contrast premium light warm emergency sheet
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Pulsing Alarm indicator
              const Icon(Icons.warning_amber_rounded, size: 100.0, color: Colors.redAccent),
              const SizedBox(height: 24),
              const Text(
                'EMERGENCY SOS ALERT',
                style: TextStyle(fontFamily: 'Outfit', color: Colors.redAccent, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 1.0),
              ),
              const SizedBox(height: 16),
              CircleAvatar(
                radius: 40,
                backgroundImage: NetworkImage(partnerUser.profilePic),
              ),
              const SizedBox(height: 12),
              Text(
                '${partnerUser.name} has triggered an SOS alert!',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF2C2A29), fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Outfit'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please contact emergency services or check on their location immediately.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF7C7A79), fontSize: 13),
              ),
              const SizedBox(height: 48),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        // In real app, launch native dialer
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('CALL EMERGENCY SERVICES', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () {
                  api.toggleMySos(); // Simple toggle resets
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF7C7A79),
                  side: const BorderSide(color: Color(0xFFEADBC8)),
                ),
                child: const Text('Dismiss Alert', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
