import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maps/core/utils/app_colors.dart';
import 'package:maps/features/phone_authusingsubbase/otp_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PhoneInputScreen extends StatefulWidget {
  const PhoneInputScreen({super.key});

  @override
  State<PhoneInputScreen> createState() => _PhoneInputScreenState();
}

class _PhoneInputScreenState extends State<PhoneInputScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;

  Future<void> _sendOtp() async {
    setState(() {
      _isLoading = true;
    });

    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a phone number.')),
      );
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      // Supabase's signInWithOtp function sends the SMS via your configured Twilio
      await _supabase.auth.signInWithOtp(
        phone: phone,
        shouldCreateUser: true,
      );

      // Navigate to OTP verification screen
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => OtpVerificationScreen(phoneNumber: phone),
        ),
      );
    } on AuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sending OTP: ${e.message}')),
      );
      print('Error sending OTP: ${e.message}');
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        body: Container(
      margin: EdgeInsets.symmetric(
          horizontal: 24.w), // Responsive horizontal margin
      child: SingleChildScrollView(
        // Allow scrolling if content overflows
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center, // Center content vertically
          crossAxisAlignment:
              CrossAxisAlignment.center, // Center content horizontally
          children: [
            SizedBox(height: 50.h), // Top spacing
            Image.asset(
              'assets/Mobile login-amico.png', // Your illustration asset
              height: 250.h, // Responsive height
            ),
            SizedBox(height: 32.h),
            const Text(
              'Enter your phone number to receive an OTP',
              style: TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            TextField(
              keyboardType: TextInputType.phone,
              style: TextStyle(fontSize: 18.sp, letterSpacing: 1.0),
              controller: _phoneController,
              decoration: InputDecoration(
                hintText:
                    'e.g.+201234567891', // Updated hint for country code handling
                labelText: 'Mobile number',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.r),
                  borderSide: BorderSide(
                      color: MyColors.purble), // Using your custom color
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.r),
                  borderSide: BorderSide(
                      color: MyColors.lightGrey), // Using your custom color
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.r),
                  borderSide: BorderSide(
                      color: MyColors.purble, width: 2), // Focus border
                ),
                prefixIcon: const Icon(Icons.phone,
                    color: MyColors.purble), // Icon with your custom color
                // Visual cue for Egypt, adjust as needed. Space added for visual separation
                alignLabelWithHint: true,
              ),
              cursorColor: MyColors.purble,
            ),
            const SizedBox(height: 20),
            _isLoading
                ? const CircularProgressIndicator()
                : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _sendOtp,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            Colors.purple, // Use your custom purble color
                        minimumSize: Size(double.infinity,
                            50.h), // Full width, responsive height
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                              8.r), // Responsive border radius
                        ),
                        elevation: 0, // No shadow for a flatter look
                      ),
                      child: const Text(
                        'Send OTP',
                        style: TextStyle(fontSize: 18, color: Colors.white),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    ));
  }
}
