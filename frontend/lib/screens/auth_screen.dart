import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  
  bool _otpSent = false;
  bool _isLoading = false;
  String _simulatedOtp = '';
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    // Default pre-fill for super fast testing
    _phoneController.text = '+1111111111';
  }

  Future<void> _handleSendOtp() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      setState(() => _errorMessage = 'Please enter your phone number');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final api = Provider.of<ApiService>(context, listen: false);
      final otp = await api.login(phone);
      setState(() {
        _otpSent = true;
        _simulatedOtp = otp;
      });
    } catch (e) {
      setState(() => _errorMessage = e.toString().replaceAll('Exception:', ''));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleVerifyOtp() async {
    final phone = _phoneController.text.trim();
    final code = _otpController.text.trim();

    if (code.isEmpty) {
      setState(() => _errorMessage = 'Please enter the verification code');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final api = Provider.of<ApiService>(context, listen: false);
      await api.verifyOtp(phone, code);
    } catch (e) {
      setState(() => _errorMessage = e.toString().replaceAll('Exception:', ''));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Color(0xFFFAF9F6), // Warm Ivory White
              Color(0xFFF5F2EB), // Elegant Soft Cream
              Color(0xFFEFECE4), // Warm Alabaster
            ],
            stops: [0.1, 0.6, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // App Branding Logo
                  Icon(
                    Icons.share_location_rounded,
                    size: 80.0,
                    color: const Color(0xFFC5A880), // Champagne Gold
                  ),
                  const SizedBox(height: 16.0),
                  const Text(
                    'PairPath',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 38.0,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2C2A29), // Luxury Charcoal
                      letterSpacing: -0.5,
                    ),
                  ),
                  const Text(
                    'Mutual Live Location Sharing',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14.0,
                      color: Color(0xFF7C7A79), // Subtle Slate grey
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 48.0),

                  // Cards Shell with Glassmorphism Mock
                  Container(
                    padding: const EdgeInsets.all(28.0),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(24.0),
                      border: Border.all(
                        color: const Color(0xFFEADBC8).withOpacity(0.5),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF8C7E6C).withOpacity(0.08),
                          blurRadius: 30.0,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: AnimatedCrossFade(
                      firstChild: _buildPhoneRequestSection(),
                      secondChild: _buildOtpVerificationSection(),
                      crossFadeState: _otpSent 
                          ? CrossFadeState.showSecond 
                          : CrossFadeState.showFirst,
                      duration: const Duration(milliseconds: 300),
                    ),
                  ),
                  const SizedBox(height: 24.0),
                  
                  // Helper Seeding Notice
                  Container(
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC5A880).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: const Color(0xFFC5A880).withOpacity(0.2),
                        width: 1.0,
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: Color(0xFFB0926A), size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'TIP: Seeded users are: Alice (+1111111111) and Bob (+2222222222). Verify code is always 123456.',
                            style: TextStyle(fontSize: 11, color: Color(0xFF8C7355), fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneRequestSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Get Started',
          style: TextStyle(
            fontSize: 20.0,
            fontFamily: 'Outfit',
            fontWeight: FontWeight.bold,
            color: Color(0xFF2C2A29),
          ),
        ),
        const SizedBox(height: 8.0),
        const Text(
          'Enter your mobile number to log in or create an account instantly.',
          style: TextStyle(fontSize: 13.0, color: Color(0xFF7C7A79)),
        ),
        const SizedBox(height: 24.0),
        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          style: const TextStyle(color: Color(0xFF2C2A29)),
          decoration: InputDecoration(
            hintText: '+1111111111',
            hintStyle: const TextStyle(color: Color(0xFFAEA7A0)),
            prefixIcon: const Icon(Icons.phone_rounded, color: Color(0xFFB5A99B)),
            filled: true,
            fillColor: Colors.white,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.0),
              borderSide: const BorderSide(color: Color(0xFFEADBC8)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.0),
              borderSide: const BorderSide(color: Color(0xFFC5A880), width: 1.5),
            ),
          ),
        ),
        if (_errorMessage.isNotEmpty) ...[
          const SizedBox(height: 12.0),
          Text(
            _errorMessage,
            style: const TextStyle(color: Colors.redAccent, fontSize: 13.0),
          ),
        ],
        const SizedBox(height: 24.0),
        ElevatedButton(
          onPressed: _isLoading ? null : _handleSendOtp,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFC5A880),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 15.0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14.0),
            ),
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 20.0,
                  width: 20.0,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Send Verification OTP', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _buildOtpVerificationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF2C2A29), size: 18),
              onPressed: () => setState(() => _otpSent = false),
            ),
            const Text(
              'Verify Code',
              style: TextStyle(
                fontSize: 20.0,
                fontFamily: 'Outfit',
                fontWeight: FontWeight.bold,
                color: Color(0xFF2C2A29),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8.0),
        Text(
          'We sent a simulated OTP code: $_simulatedOtp to ${_phoneController.text}',
          style: const TextStyle(fontSize: 13.0, color: Color(0xFF7C7A79)),
        ),
        const SizedBox(height: 24.0),
        TextField(
          controller: _otpController,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Color(0xFF2C2A29), letterSpacing: 8.0, fontSize: 20.0, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
          decoration: InputDecoration(
            hintText: '000000',
            hintStyle: TextStyle(color: const Color(0xFF2C2A29).withOpacity(0.2), letterSpacing: 8.0),
            filled: true,
            fillColor: Colors.white,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.0),
              borderSide: const BorderSide(color: Color(0xFFEADBC8)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.0),
              borderSide: const BorderSide(color: Color(0xFFC5A880), width: 1.5),
            ),
          ),
        ),
        if (_errorMessage.isNotEmpty) ...[
          const SizedBox(height: 12.0),
          Text(
            _errorMessage,
            style: const TextStyle(color: Colors.redAccent, fontSize: 13.0),
          ),
        ],
        const SizedBox(height: 24.0),
        ElevatedButton(
          onPressed: _isLoading ? null : _handleVerifyOtp,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFC5A880),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 15.0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14.0),
            ),
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 20.0,
                  width: 20.0,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Verify & Connect', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
