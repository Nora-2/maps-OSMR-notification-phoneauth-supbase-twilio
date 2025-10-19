import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:maps/core/Routing/router_name.dart';
import 'package:maps/features/phone_auth/presentation/cubit/phone_auth_cubit.dart';
import 'package:maps/features/phone_auth/presentation/pages/otp_input_page.dart';
import 'package:maps/features/phone_auth/presentation/pages/phone_input.dart';
import 'package:maps/notification/notification_screen.dart';

class AppRouter {
  PhoneAuthCubit? phoneAuthCubit;

  AppRouter() {
    phoneAuthCubit = PhoneAuthCubit();
  }

  Route? generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case notificationScreen:
        return MaterialPageRoute(
          builder: (_) =>  NotificationScreen(),
          
        );

      case loginScreen:
        return MaterialPageRoute(
          builder: (_) => BlocProvider<PhoneAuthCubit>.value(
            value: phoneAuthCubit!,
            child:PhoneInputPage(),
          ),
        );

      case otpScreen:
        final phoneNumber = settings.arguments;
        return MaterialPageRoute(
          builder: (_) => BlocProvider<PhoneAuthCubit>.value(
            value: phoneAuthCubit!,
            child: OtpInputPage(phoneNumber: phoneNumber.toString()),
          ),
        );
    }
    return MaterialPageRoute(
          builder: (_) => BlocProvider<PhoneAuthCubit>.value(
            value: phoneAuthCubit!,
            child:Container(),
          ),
        ); 
  }
}
