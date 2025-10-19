import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maps/features/home/home_secreen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:sms_autofill/sms_autofill.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String phoneNumber;
  const OtpVerificationScreen({super.key, required this.phoneNumber});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final TextEditingController _otpController = TextEditingController();
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;

// For sms_autofill

  @override
  void initState() {
    super.initState();
    _listenForSmsCode();
  }

  Future<void> _listenForSmsCode() async {
    await SmsAutoFill().listenForCode();
  }

  Future<void> _verifyOtp(String otp) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final AuthResponse res = await _supabase.auth.verifyOTP(
        phone: widget.phoneNumber,
        token: otp,
        type: OtpType.sms,
      );

      if (res.session != null) {
        // User is successfully signed in
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Verification successful!')),
        );
        // Navigate to your main app screen and remove previous routes
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const HomeScreen()),
          (route) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('OTP verification failed. Please try again.')),
        );
      }
    } on AuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error verifying OTP: ${e.message}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('An unexpected error occurred: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _resendOtp() async {
    setState(() {
      _isLoading = true;
    });
    try {
      await _supabase.auth.signInWithOtp(
        phone: widget.phoneNumber,
        shouldCreateUser: true,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('New OTP sent!')),
      );
    } on AuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error resending OTP: ${e.message}')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    SmsAutoFill().unregisterListener();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Container(
           margin: EdgeInsets.symmetric(horizontal: 24.w), 
          child: SingleChildScrollView(
            child: Column(
             mainAxisAlignment: MainAxisAlignment.center, // Center content vertically
                      crossAxisAlignment: CrossAxisAlignment.center, // Center content horizontally
                      children: [
                        SizedBox(height: 30.h), // Top spacing
                        Image.asset(
                          'assets/Enter OTP-pana.png', // Your illustration asset
                          height: 200.h, // Responsive height
                        ),
                Text(
                  'Enter the 6-digit code sent to ${widget.phoneNumber}',
                  style: const TextStyle(fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 30),
                PinCodeTextField(
                  appContext: context,
                  controller: _otpController, // Use the controller
                  autoFocus: true,
                  cursorColor: Colors.black,
                  keyboardType: TextInputType.number,
                  length: 6,
                  obscureText: false,
                  animationType: AnimationType.scale,
                  pinTheme: PinTheme(
            shape: PinCodeFieldShape.box,
            borderRadius: BorderRadius.circular(8.r), // Responsive border radius
            fieldHeight: 50.h, // Responsive height
            fieldWidth: 40.w, // Responsive width
            borderWidth: 1.w, // Responsive border width
            activeColor: Colors.purple,
            inactiveColor: Colors.grey, // Inactive color from the design
            inactiveFillColor: Colors.white,
            activeFillColor: Colors.white, // Active fill color should be white for this design
            selectedColor: Colors.purple,
            selectedFillColor: Colors.white,
                  ),
                  animationDuration: const Duration(milliseconds: 300),
                  backgroundColor: Colors.transparent, // Transparent to match the overall background
                  enableActiveFill: true,
                  onCompleted: (otp) {
                    if (otp.length == 6) {
                      _verifyOtp(otp);
                    }
                  },
                  onChanged: (value) {
                 
            setState(() {}); // Update button state based on length
                  },
                ),      
               
                const SizedBox(height: 20),
                _isLoading
                    ? const CircularProgressIndicator()
                    : SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                onPressed: _otpController.text.length == 6 ? () => _verifyOtp(_otpController.text) : null,
                  style: ElevatedButton.styleFrom(
            backgroundColor: Colors.purple, // Use your custom blue color
            minimumSize: Size(double.infinity, 50.h), // Full width, responsive height
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r), // Responsive border radius
            ),
            elevation: 0, // No shadow for a flatter look
                  ),
                  child
              : Text(
                  'Submit', // Changed from Verify to Submit as per the design
                  style: Theme.of(context).textTheme.labelLarge!.copyWith(color: Colors.white),
                ),
                )
                      ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _isLoading ? null : _resendOtp,
                  child: const Text('Resend OTP'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}