import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import 'map_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<User> _availableFriends = [];

  @override
  void initState() {
    super.initState();
    _loadFriends();
  }

  Future<void> _loadFriends() async {
    final api = Provider.of<ApiService>(context, listen: false);
    final friends = await api.fetchAvailableUsers();
    setState(() {
      _availableFriends = friends;
    });
  }

  void _showRequestDialog(User friend) {
    int selectedMinutes = 60; // 1 Hour default
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              backgroundColor: const Color(0xFFFAF9F6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20.0),
                side: const BorderSide(color: Color(0xFFEADBC8), width: 1.5),
              ),
              title: const Row(
                children: [
                  Icon(Icons.share_location_rounded, color: Color(0xFFC5A880)),
                  SizedBox(width: 10),
                  Text('Start Location Sharing', style: TextStyle(color: Color(0xFF2C2A29), fontSize: 18, fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Invite ${friend.name} to start a two-way live location sharing session.',
                    style: const TextStyle(color: Color(0xFF7C7A79), fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Select Session Duration:',
                    style: TextStyle(color: Color(0xFF2C2A29), fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildDurationChip(15, '15 min', selectedMinutes, (val) {
                        setModalState(() => selectedMinutes = val);
                      }),
                      _buildDurationChip(60, '1 hour', selectedMinutes, (val) {
                        setModalState(() => selectedMinutes = val);
                      }),
                      _buildDurationChip(180, '3 hours', selectedMinutes, (val) {
                        setModalState(() => selectedMinutes = val);
                      }),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Slider(
                          value: selectedMinutes.toDouble(),
                          min: 15,
                          max: 720,
                          divisions: 47, // 15 min intervals
                          activeColor: const Color(0xFFC5A880),
                          inactiveColor: const Color(0xFFEADBC8).withOpacity(0.5),
                          onChanged: (double value) {
                            setModalState(() {
                              selectedMinutes = value.toInt();
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Custom Duration: ${selectedMinutes >= 60 ? "${(selectedMinutes / 60).toStringAsFixed(1)} hours" : "$selectedMinutes mins"}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFB0926A), fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel', style: TextStyle(color: Color(0xFF7C7A79))),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    try {
                      final api = Provider.of<ApiService>(context, listen: false);
                      await api.requestSession(friend.phone, selectedMinutes);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Sharing invitation sent to ${friend.name}!')),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: ${e.toString()}')),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC5A880),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Send Invitation', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildDurationChip(int minutes, String label, int current, Function(int) onTap) {
    final active = current == minutes;
    return ChoiceChip(
      label: Text(label, style: TextStyle(color: active ? Colors.white : const Color(0xFF2C2A29), fontSize: 12)),
      selected: active,
      selectedColor: const Color(0xFFC5A880),
      backgroundColor: Colors.white.withOpacity(0.4),
      onSelected: (bool selected) {
        if (selected) onTap(minutes);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final api = Provider.of<ApiService>(context);
    final user = api.currentUser;
    if (user == null) return const Scaffold();

    final incomingRequests = api.activeSessions.where((s) => s.receiverId == user.uid && s.active && api.currentSession == null).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6), // Warm Ivory White
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F1EA), // Elegant Cream
        title: const Text('PairPath Dashboard', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700, color: Color(0xFF2C2A29))),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_rounded, color: Color(0xFF7C7A79)),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626)),
            onPressed: () {
              api.logout();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Current Active Session Display Indicator HUD
          if (api.currentSession != null && api.partnerUser != null)
            _buildActiveSessionIndicator(api),

          // 2. Incoming Sharing Requests Banner
          if (incomingRequests.isNotEmpty)
            ...incomingRequests.map((req) => _buildIncomingRequestCard(req, api)),

          // 3. User Quick Profile Profile Card
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              padding: const EdgeInsets.all(20.0),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Colors.white, Color(0xFFF5F2EB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20.0),
                border: Border.all(color: const Color(0xFFEADBC8)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF8C7E6C).withOpacity(0.04),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundImage: NetworkImage(user.profilePic),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name, style: const TextStyle(color: Color(0xFF2C2A29), fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Outfit')),
                        const SizedBox(height: 4),
                        Text(user.phone, style: const TextStyle(color: Color(0xFF7C7A79), fontSize: 13)),
                      ],
                    ),
                  ),
                  // Battery Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8FA79B).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10.0),
                      border: Border.all(color: const Color(0xFF8FA79B).withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.battery_std_rounded, color: Color(0xFF738E80), size: 16),
                        const SizedBox(width: 4),
                        Text('${api.batteryLevel}%', style: const TextStyle(color: Color(0xFF738E80), fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18.0, vertical: 4.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'START LOCATION SHARING WITH:',
                style: TextStyle(color: Color(0xFF7C7A79), fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 0.8),
              ),
            ),
          ),

          // 4. Friends List
          Expanded(
            child: _availableFriends.isEmpty
                ? const Center(
                    child: Text('No other active seed users online.', style: TextStyle(color: Color(0xFF7C7A79))),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _availableFriends.length,
                    itemBuilder: (context, index) {
                      final friend = _availableFriends[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16.0),
                          border: Border.all(color: const Color(0xFFEADBC8).withOpacity(0.5)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF8C7E6C).withOpacity(0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            )
                          ],
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: CircleAvatar(
                            radius: 24,
                            backgroundImage: NetworkImage(friend.profilePic),
                          ),
                          title: Text(friend.name, style: const TextStyle(color: Color(0xFF2C2A29), fontWeight: FontWeight.bold, fontFamily: 'Outfit')),
                          subtitle: Text(friend.phone, style: const TextStyle(color: Color(0xFF7C7A79), fontSize: 12)),
                          trailing: ElevatedButton(
                            onPressed: () => _showRequestDialog(friend),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFC5A880),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.share_location_rounded, size: 16),
                                SizedBox(width: 6),
                                Text('Share', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSessionIndicator(ApiService api) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFC5A880), Color(0xFFB0926A)],
        ),
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFC5A880).withOpacity(0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.radar_rounded, color: Colors.white, size: 24),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'MUTUAL TRACKING ACTIVE',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.8),
                ),
              ),
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF9F6),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'You and ${api.partnerUser!.name} are mutually sharing location.',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              OutlinedButton(
                onPressed: () => api.revokeSession(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                ),
                child: const Text('Stop Sharing', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const MapScreen()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFAF9F6),
                  foregroundColor: const Color(0xFFB0926A),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.map_rounded, size: 16),
                    SizedBox(width: 6),
                    Text('Open Live Map', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildIncomingRequestCard(SharingSession req, ApiService api) {
    final sender = _availableFriends.firstWhere(
      (f) => f.uid == req.senderId,
      orElse: () => User(uid: req.senderId, name: 'Unknown User', phone: '', battery: '', profilePic: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150'),
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC5A880), width: 1.5),
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8C7E6C).withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: NetworkImage(sender.profilePic),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${sender.name} invites you!',
                      style: const TextStyle(color: Color(0xFF2C2A29), fontWeight: FontWeight.bold, fontSize: 14, fontFamily: 'Outfit'),
                    ),
                    const Text(
                      'Wants to start mutual location sharing.',
                      style: TextStyle(color: Color(0xFF7C7A79), fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.hourglass_empty_rounded, color: Color(0xFFC5A880), size: 20),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => api.respondSession(req.sessionId, false),
                child: const Text('Reject', style: TextStyle(color: Color(0xFFDC2626))),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  api.respondSession(req.sessionId, true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Mutual sharing started!')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8FA79B), // Soft Sage Green
                  foregroundColor: Colors.white,
                ),
                child: const Text('Accept & Share', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          )
        ],
      ),
    );
  }
}
