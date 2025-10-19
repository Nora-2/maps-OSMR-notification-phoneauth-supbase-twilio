import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:maps/core/Routing/router_name.dart';
import 'package:maps/core/constants.dart';
import 'package:maps/features/home/home_secreen.dart';
import 'package:maps/features/phone_authusingsubbase/phoneinput.dart';
import 'package:maps/notification/api/notification_api.dart';
import 'package:maps/notification/notification_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// void main() async {
//   WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
//   await Firebase.initializeApp();
//   FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
//   await FirebaseApi().initNotifications();
//   FirebaseAuth.instance.authStateChanges().listen((user) {
//     if (user == null) {
//       initialRoute = loginScreen;
//     } else {
//       initialRoute = home;
//     }
//     FlutterNativeSplash.remove();
//   });
//   runApp(
//     MyApp(
//       appRouter: AppRouter(),
//     ),
//   );
// }

// class MyApp extends StatelessWidget {
//   final AppRouter appRouter;

//   const MyApp({
//     super.key,
//     required this.appRouter,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return ScreenUtilInit(
//         designSize: const Size(375, 812), // Use your design's reference size
//         minTextAdapt: true,
//         splitScreenMode: true,
//         builder: (context, child) {
//           // If auth state is still loading, show a loading spinner

//           return MaterialApp(
//             title: 'Flutter Demo',
//             debugShowCheckedModeBanner: false,
//             theme: ThemeData(
//               primarySwatch: Colors.purple,
//             ),
//             navigatorKey: navigatorKey,
//             onGenerateRoute: appRouter.generateRoute,
//             initialRoute: initialRoute,
//           );
//         });
//   }
// }
import 'package:flutter_screenutil/flutter_screenutil.dart'; // Don't forget this import if you're using it

late String initialRoute; // This might not be strictly needed with the new approach
final navigatorKey = GlobalKey<NavigatorState>();

RemoteMessage? initialNotificationMessage; // Store the initial message if any

Future<void> main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // Initialize Firebase Notifications API
  final firebaseApi = FirebaseApi();
  await firebaseApi.initNotifications();

  // Get initial message after initNotifications is done
  initialNotificationMessage = await FirebaseMessaging.instance.getInitialMessage();

  await Supabase.initialize(
    url: SUPABASE_URL,
    anonKey: SUPABASE_ANON_KEY,
  );
  FlutterNativeSplash.remove();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _supabase.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      if (event == AuthChangeEvent.signedIn || event == AuthChangeEvent.signedOut) {
        setState(() {}); // Force a rebuild to navigate to the correct screen
      }
    });

  }

  @override
  Widget build(BuildContext context) {
    Widget homeWidget;

    // Handle initial notification message as the very first screen
    if (initialNotificationMessage != null) {
      homeWidget = NotificationScreen(message: initialNotificationMessage);
      // Clear initialNotificationMessage after it's used to prevent showing it again
      // if the user navigates back and forth or the app rebuilds.
      initialNotificationMessage = null;
    } else if (_supabase.auth.currentUser == null) {
      homeWidget = const PhoneInputScreen();
    } else {
      homeWidget = const HomeScreen();
    }

    return ScreenUtilInit( // Assuming you are using ScreenUtil
        designSize: const Size(375, 812),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Supabase Phone Auth',
            theme: ThemeData(
              primarySwatch: Colors.indigo,
              visualDensity: VisualDensity.adaptivePlatformDensity,
            ),
            navigatorKey: navigatorKey, // Crucial for global navigation
            // Define your routes for named navigation
            routes: {
              home: (context) => const HomeScreen(),
              notificationScreen: (context) => const NotificationScreen(),
              loginScreen: (context) => const PhoneInputScreen(), // Assuming loginScreen is PhoneInputScreen
              // Add other routes as needed
            },
            home: homeWidget, // Assign the dynamically chosen widget
          );
        });
  }
}