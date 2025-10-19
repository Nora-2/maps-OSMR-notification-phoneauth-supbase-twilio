import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maps/features/phone_auth/presentation/pages/otp_input_page.dart';

class buildIntroText extends StatelessWidget {
  const buildIntroText({
    super.key,
    required this.widget,
    required this.context,
  });

  final OtpInputPage widget;
  final BuildContext context;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center, // Center text for the design
      children: [
        Text(
          'OTP Verification',
          style: Theme.of(context).textTheme.headlineLarge, // Using theme for responsive text
        ),
        SizedBox(height: 8.h),
        Text(
          // Use the passed phoneNumber, or a placeholder if null
          'Enter the OTP sent to ${widget.phoneNumber ?? '+00-1234-567-8912'}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge, // Using theme for responsive text
        ),
      ],
    );
  }
}