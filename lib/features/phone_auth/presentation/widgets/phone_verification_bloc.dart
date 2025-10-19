
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:maps/core/Routing/router_name.dart';
import 'package:maps/features/phone_auth/presentation/cubit/phone_auth_cubit.dart';

class buildPhoneVerificationBloc extends StatelessWidget {
  const buildPhoneVerificationBloc({
    super.key,
    required this.mounted,
  });

  final bool mounted;

  @override
  Widget build(BuildContext context) {
    return BlocListener<PhoneAuthCubit, PhoneAuthState>(
      listenWhen: (previous, current) {
        return previous != current;
      },
      listener: (context, state) {
        if (!mounted) return; 
        if (state is Loading) {
          // Progress indicator already shown by _login, just ensure it's not dismissed too early
        }

        if (state is PhoneOTPVerified) {
          Navigator.pop(context); // Dismiss the progress indicator
          Navigator.of(context).pushReplacementNamed(notificationScreen); // Navigate to your map screen
        }

        if (state is ErrorOccurred) {
          Navigator.pop(context); // Dismiss the progress indicator
          String errorMsg = (state).errorMsg;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMsg),
              backgroundColor: Colors.red, // Use red for errors
              duration: Duration(seconds: 3),
            ),
          );
        }
      },
        child: const SizedBox.shrink(), 
    );
  }
}
