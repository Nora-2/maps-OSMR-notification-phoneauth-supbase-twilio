import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maps/core/Routing/router_name.dart';
import 'package:maps/core/utils/app_colors.dart';

import 'package:maps/features/phone_auth/presentation/cubit/phone_auth_cubit.dart'; // Ensure this is correctly defined

// Renamed from LoginScreen to PhoneInputPage for clarity with the design flow
// ignore: must_be_immutable
class PhoneInputPage extends StatelessWidget {
  PhoneInputPage({super.key});

  final GlobalKey<FormState> _phoneFormKey = GlobalKey();
  late String
      phoneNumber; // This will hold the phone number entered by the user
  final TextEditingController _phoneController =
      TextEditingController(); // Controller for the text field

  Widget _buildPhoneFormField(BuildContext context) {
    return TextField(
      controller: _phoneController,
      keyboardType: TextInputType.phone,
      style: TextStyle(fontSize: 18.sp, letterSpacing: 1.0),
      decoration: InputDecoration(
        hintText: 'e.g.01234567891', // Updated hint for country code handling
        labelText: 'Mobile number',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.r),
          borderSide:
              BorderSide(color: MyColors.purble), // Using your custom color
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.r),
          borderSide:
              BorderSide(color: MyColors.lightGrey), // Using your custom color
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.r),
          borderSide:
              BorderSide(color: MyColors.purble, width: 2), // Focus border
        ),
        prefixIcon: const Icon(Icons.phone,
            color: MyColors.purble), // Icon with your custom color
        prefixText:
            '+20 ', // Visual cue for Egypt, adjust as needed. Space added for visual separation
        alignLabelWithHint: true,
      ),
      cursorColor: MyColors.purble,
      onChanged: (value) {
        // You can add validation logic here if needed
      },
      onSubmitted: (value) {
        // Optional: Trigger OTP submission when pressing enter
        if (_phoneFormKey.currentState!.validate()) {
          _register(context);
        }
      },
    );
  }


  Future<void> _register(BuildContext context) async {

    if (_phoneController.text.isEmpty || _phoneController.text.length < 10) {
      // Basic validation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter a valid 10-digit phone number!'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    // Now, save the phone number
    phoneNumber = _phoneController.text.trim();

    // Show progress indicator
    showProgressIndicator(context);

    // Call the Cubit method
    BlocProvider.of<PhoneAuthCubit>(context).submitPhoneNumber(phoneNumber);
  }

  Widget _buildGetOtpButton(BuildContext context, PhoneAuthState state) {
    return ElevatedButton(
      onPressed: state is Loading
          ? null // Disable button when loading
          : () {
              _register(context);
            },
      style: ElevatedButton.styleFrom(
        backgroundColor: MyColors.purble, // Use your custom purble color
        minimumSize:
            Size(double.infinity, 50.h), // Full width, responsive height
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.r), // Responsive border radius
        ),
        elevation: 0, // No shadow for a flatter look
      ),
      child: state is Loading
          ? const CircularProgressIndicator(color: Colors.white)
          : Text(
              'Get OTP',
              style: Theme.of(context)
                  .textTheme
                  .labelLarge!
                  .copyWith(color: Colors.white),
            ),
    );
  }

 

  void showProgressIndicator(BuildContext context) {
    AlertDialog alertDialog = AlertDialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      content: Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(
              MyColors.purble), // Use your custom color
        ),
      ),
    );

    showDialog(
      barrierColor: Colors.black.withOpacity(0.5), // Semi-transparent overlay
      barrierDismissible: false,
      context: context,
      builder: (context) {
        return alertDialog;
      },
    );
  }

  Widget _buildPhoneNumberSubmitedBloc() {
    return BlocListener<PhoneAuthCubit, PhoneAuthState>(
      listenWhen: (previous, current) {
        return previous != current;
      },
      listener: (context, state) {
        if (state is Loading) {
          // Progress indicator already shown by _register, just ensure it's not dismissed too early
        }

        if (state is PhoneNumberSubmited) {
          Navigator.pop(context); // Dismiss the progress indicator
          Navigator.of(context).pushNamed(otpScreen,
              arguments: _phoneController.text.trim()); // Pass phone number
        }

        if (state is ErrorOccurred) {
          Navigator.pop(context); // Dismiss the progress indicator
          String errorMsg = (state).errorMsg;
          print(errorMsg);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMsg),
              backgroundColor: Colors.red, // Use red for errors
              duration: Duration(seconds: 3),
            ),
          );
        }
      },
      child: Container(),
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
         
        ),
        body: BlocBuilder<PhoneAuthCubit, PhoneAuthState>(
          // Use BlocBuilder to update UI based on state
          builder: (context, state) {
            return Form(
              key:
                  _phoneFormKey, // Keep the form key if you add a FormField later
              child: Container(
                margin: EdgeInsets.symmetric(
                    horizontal: 24.w), // Responsive horizontal margin
                child: SingleChildScrollView(
                  // Allow scrolling if content overflows
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center, // Center content vertically
                    crossAxisAlignment: CrossAxisAlignment
                        .center, // Center content horizontally
                    children: [
                      SizedBox(height: 50.h), // Top spacing
                      Image.asset(
                        'assets/Mobile login-amico.png', // Your illustration asset
                        height: 200.h, // Responsive height
                      ),
                      SizedBox(height: 32.h),
                      loginIntroTexts(context: context),
                      SizedBox(height: 24.h),
                      _buildPhoneFormField(context),
                      SizedBox(height: 24.h),
                      _buildGetOtpButton(context,
                          state), // Pass state to enable/disable button
                      SizedBox(height: 16.h),
                    
                      _buildPhoneNumberSubmitedBloc(), // Keep the listener for navigation
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class loginIntroTexts extends StatelessWidget {
  const loginIntroTexts({
    super.key,
    required this.context,
  });

  final BuildContext context;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.center, // Center text for the design
      children: [
        Text(
          'OTP Verification',
          style: Theme.of(context)
              .textTheme
              .headlineLarge, // Using theme for responsive text
        ),
        SizedBox(height: 8.h),
        Text(
          'We will send you a One Time Password on this mobile number',
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .bodyLarge, // Using theme for responsive text
        ),
      ],
    );
  }
}
