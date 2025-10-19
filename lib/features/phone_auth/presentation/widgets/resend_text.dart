
import 'package:flutter/material.dart';
import 'package:maps/core/utils/app_colors.dart';
import 'package:maps/features/phone_auth/presentation/cubit/phone_auth_cubit.dart';

class resendText extends StatelessWidget {
  const resendText({
    super.key,
    required this.context,
    required this.state,
  });

  final BuildContext context;
  final PhoneAuthState state;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: state is Loading
          ? null
          : () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Resending OTP...')),
              );
             
            },
      child: RichText(
        text: TextSpan(
          text: "Didn't receive the OTP? ",
          style: Theme.of(context).textTheme.bodyLarge,
          children: <TextSpan>[
            TextSpan(
              text: 'Resend',
              style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                    color: MyColors.purble, // Use your custom blue color
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

