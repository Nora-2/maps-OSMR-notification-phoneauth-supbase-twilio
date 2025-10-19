import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart'; // Import for responsiveness Ensure this is correctly defined (for mapScreen)
import 'package:maps/core/utils/app_colors.dart';
import 'package:maps/features/phone_auth/presentation/cubit/phone_auth_cubit.dart';
import 'package:maps/features/phone_auth/presentation/widgets/build_intro_text.dart';
import 'package:maps/features/phone_auth/presentation/widgets/phone_verification_bloc.dart';
import 'package:maps/features/phone_auth/presentation/widgets/resend_text.dart';
import 'package:pin_code_fields/pin_code_fields.dart'; // You explicitly want to keep this

class OtpInputPage extends StatefulWidget { // Changed to StatefulWidget to manage _otp and button state
  final String? phoneNumber; // Made nullable for initial state or if not always passed

  const OtpInputPage({super.key, this.phoneNumber});

  @override
  State<OtpInputPage> createState() => _OtpInputPageState();
}

class _OtpInputPageState extends State<OtpInputPage> {
  late String otpCode;
  TextEditingController textEditingController = TextEditingController(); 

  @override
  void dispose() {
    textEditingController.dispose();
    super.dispose();
  }

  void showProgressIndicator(BuildContext context) {
    AlertDialog alertDialog = AlertDialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      content: Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(MyColors.purble), // Use your custom color
        ),
      ),
    );

    showDialog(
      barrierColor: Colors.black, // Semi-transparent overlay
      barrierDismissible: false,
      context: context,
      builder: (context) {
        return alertDialog;
      },
    );
  }

  Widget _buildPinCodeFields(BuildContext context) {
    return PinCodeTextField(
      appContext: context,
      controller: textEditingController, // Use the controller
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
        fieldWidth: 48.w, // Responsive width
        borderWidth: 1.w, // Responsive border width
        activeColor: MyColors.purble,
        inactiveColor: MyColors.lightGrey, // Inactive color from the design
        inactiveFillColor: Colors.white,
        activeFillColor: Colors.white, // Active fill color should be white for this design
        selectedColor: MyColors.purble,
        selectedFillColor: Colors.white,
      ),
      animationDuration: const Duration(milliseconds: 300),
      backgroundColor: Colors.transparent, // Transparent to match the overall background
      enableActiveFill: true,
      onCompleted: (submitedCode) {
        otpCode = submitedCode;
  
        setState(() {}); // Update button state
      },
      onChanged: (value) {
     
        setState(() {}); // Update button state based on length
      },
    );
  }

  void _login(BuildContext context) {
    
    if (textEditingController.text.length == 6) { // Ensure OTP is 6 digits
      showProgressIndicator(context);
      BlocProvider.of<PhoneAuthCubit>(context).submitOTP(textEditingController.text);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a 6-digit OTP!'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildVerifyButton(BuildContext context, PhoneAuthState state) {
    return ElevatedButton(
      onPressed: state is Loading || textEditingController.text.length != 6
          ? null // Disable button when loading or OTP not complete
          : () {
              _login(context);
            },
      style: ElevatedButton.styleFrom(
        backgroundColor: MyColors.purble, // Use your custom blue color
        minimumSize: Size(double.infinity, 50.h), // Full width, responsive height
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.r), // Responsive border radius
        ),
        elevation: 0, // No shadow for a flatter look
      ),
      child: state is Loading
          ? const CircularProgressIndicator(color: Colors.white)
          : Text(
              'Submit', // Changed from Verify to Submit as per the design
              style: Theme.of(context).textTheme.labelLarge!.copyWith(color: Colors.white),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: BlocBuilder<PhoneAuthCubit, PhoneAuthState>( // Use BlocBuilder to update UI based on state
          builder: (context, state) {
            return Container(
              margin: EdgeInsets.symmetric(horizontal: 24.w), // Responsive horizontal margin
              child: SingleChildScrollView( // Allow scrolling if content overflows
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center, // Center content vertically
                  crossAxisAlignment: CrossAxisAlignment.center, // Center content horizontally
                  children: [
                    SizedBox(height: 30.h), // Top spacing
                    Image.asset(
                      'assets/Enter OTP-pana.png', // Your illustration asset
                      height: 200.h, // Responsive height
                    ),
                    SizedBox(height: 32.h),
                    buildIntroText(widget: widget, context: context),
                    SizedBox(height: 24.h),
                    _buildPinCodeFields(context),
                    SizedBox(height: 24.h),
                    _buildVerifyButton(context, state), // Pass state to enable/disable button
                    SizedBox(height: 16.h),
                    resendText(context: context, state: state),
                    buildPhoneVerificationBloc(mounted: mounted), // Keep the listener for navigation
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
