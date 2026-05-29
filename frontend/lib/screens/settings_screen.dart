import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _urlController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final api = Provider.of<ApiService>(context, listen: false);
    _urlController.text = api.baseUrl;
  }

  @override
  Widget build(BuildContext context) {
    final api = Provider.of<ApiService>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6), // Warm Ivory White
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F1EA), // Elegant soft warm cream
        title: const Text('Privacy & Settings', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, color: Color(0xFF2C2A29))),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'NETWORK CONFIGURATION',
              style: TextStyle(color: Color(0xFF7C7A79), fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 0.8),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: const Color(0xFFEADBC8)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF8C7E6C).withOpacity(0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Backend API Base URL',
                    style: TextStyle(color: Color(0xFF2C2A29), fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'Outfit'),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Configure connection address for emulators (use 10.0.2.2 for Android) or local server.',
                    style: TextStyle(color: Color(0xFF7C7A79), fontSize: 11),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _urlController,
                          style: const TextStyle(color: Color(0xFF2C2A29), fontSize: 13),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xFFF4F1EA),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.0),
                              borderSide: const BorderSide(color: Color(0xFFEADBC8)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.0),
                              borderSide: const BorderSide(color: Color(0xFFC5A880), width: 1.5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          api.baseUrl = _urlController.text.trim();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('API base URL updated successfully!')),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFC5A880),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Apply', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'PRIVACY CHARTER & CONCEPT',
              style: TextStyle(color: Color(0xFF7C7A79), fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 0.8),
            ),
            const SizedBox(height: 12),

            _buildCharterCard(
              Icons.balance_rounded,
              'Equal Mutual Visibility',
              'Both users are fully tracked together. There is no one-way hidden surveillance. Consent is 100% two-way.',
            ),
            _buildCharterCard(
              Icons.timer_rounded,
              'Auto Expiry Sessions',
              'Location sessions terminate automatically after the designated timer expires to prevent accidental persistent tracking.',
            ),
            _buildCharterCard(
              Icons.shield_rounded,
              'Instant Revocation',
              'Either partner can terminate the sharing link immediately with one tap, instantly dropping WebSockets streams on both ends.',
            ),
            _buildCharterCard(
              Icons.visibility_off_rounded,
              'Approximate Location Mode',
              'Enabling approximate sharing shifts exact coordinates within a 500m fuzzy bounds, drawing clear visibility rings to respect boundaries.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCharterCard(IconData icon, String title, String desc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFEADBC8).withOpacity(0.6)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8C7E6C).withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFFC5A880).withOpacity(0.1),
            radius: 18,
            child: Icon(icon, color: const Color(0xFFC5A880), size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Color(0xFF2C2A29), fontWeight: FontWeight.bold, fontSize: 14, fontFamily: 'Outfit')),
                const SizedBox(height: 4),
                Text(desc, style: const TextStyle(color: Color(0xFF7C7A79), fontSize: 12, height: 1.4)),
              ],
            ),
          )
        ],
      ),
    );
  }
}
