// import 'dart:convert';
//
// import 'package:device_info_plus/device_info_plus.dart';
// import 'package:firebase_core/firebase_core.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:http/http.dart' as http;
// import 'package:flutter_foreground_task/flutter_foreground_task.dart';
// import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// import 'package:jwt_decoder/jwt_decoder.dart';
// import 'package:security_app/features/auth/login_screen.dart';
// import 'package:security_app/features/customer_dashboard/cusDashboard.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'core/constants/constants.dart';
// import 'core/services/lock.dart';
// import 'features/customer_dashboard/lock.dart';
// import 'features/dealer_dashboard/admin_screen.dart';
// import 'package:firebase_database/firebase_database.dart';
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'features/dealer_dashboard/dashboard_screen.dart';
//
//
// // 🔔 Local notifications instance
// final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
// FlutterLocalNotificationsPlugin();
//
// const platform = MethodChannel('device.lock');
//
// /// --------------------------------------------------------------
// /// BACKGROUND FCM HANDLER
// /// --------------------------------------------------------------
// @pragma('vm:entry-point')
// Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
//   await Firebase.initializeApp();
//
//   // Initialize notifications for background isolate
//   const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
//   const initSettings = InitializationSettings(android: androidInit);
//   await flutterLocalNotificationsPlugin.initialize(initSettings);
//
//   final body = message.notification?.body ?? message.data['body'] ?? '';
//   print("📩 FCM (background): $body");
//
//   // ✅ Only save lock state, do NOT call platform channels here
//   final prefs = await SharedPreferences.getInstance();
//   if (body.contains("Device Locked for unpaid due amount")) {
//     await prefs.setBool('isLocked', true);
//     print("Saved isLocked=true in background");
//     //here call lockactivity
//   } else if (body.contains("Device Unlocked")) {
//     await prefs.setBool('isLocked', false);
//     print("Saved isLocked=false in background");
//   }
//
//   // Show a local notification to wake the device
//   await _showRawNotification(body);
// }
//
// /// Raw notification display for background isolate
// Future<void> _showRawNotification(String body) async {
//   const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
//     'high_importance_channel',
//     'High Importance Notifications',
//     importance: Importance.max,
//     priority: Priority.high,
//     showWhen: true,
//     playSound: true,
//   );
//
//   const NotificationDetails platformDetails = NotificationDetails(
//     android: androidDetails,
//   );
//
//   await flutterLocalNotificationsPlugin.show(
//     DateTime.now().millisecondsSinceEpoch ~/ 1000,
//     "Security Alert",
//     body,
//     platformDetails,
//   );
// }
//
// /// --------------------------------------------------------------
// /// FOREGROUND SERVICE HANDLER
// /// --------------------------------------------------------------
// @pragma('vm:entry-point')
// void startCallback() {
//   FlutterForegroundTask.setTaskHandler(_BackgroundHandler());
// }
//
// class _BackgroundHandler extends TaskHandler {
//   @override
//   Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
//     debugPrint('Foreground service started at $timestamp');
//   }
//
//   @override
//   void onRepeatEvent(DateTime timestamp) async {
//     final isLocked = await FlutterForegroundTask.getData(key: 'isLocked') ?? false;
//     if (isLocked == true || isLocked == 'true') {
//       FlutterForegroundTask.launchApp('/');
//     }
//   }
//
//   @override
//   Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
//     debugPrint('Foreground service destroyed at $timestamp');
//   }
//
//   @override
//   void onNotificationPressed() {
//     FlutterForegroundTask.launchApp('/');
//   }
// }
//
// /// --------------------------------------------------------------
// /// INITIALIZATION HELPERS
// /// --------------------------------------------------------------
// Future<void> _initLocalNotifications() async {
//   const AndroidInitializationSettings androidInit =
//   AndroidInitializationSettings('@mipmap/ic_launcher');
//
//   const InitializationSettings initSettings = InitializationSettings(
//     android: androidInit,
//   );
//
//   await flutterLocalNotificationsPlugin.initialize(initSettings);
// }
//
// Future<void> _requestNotificationPermission() async {
//   FirebaseMessaging messaging = FirebaseMessaging.instance;
//
//   NotificationSettings settings = await messaging.requestPermission(
//     alert: true,
//     badge: true,
//     sound: true,
//   );
//
//   if (settings.authorizationStatus == AuthorizationStatus.authorized) {
//     print('✅ User granted permission');
//   } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
//     print('✅ User granted provisional permission');
//   } else {
//     print('❌ User declined permission');
//   }
// }
//
// /// --------------------------------------------------------------
// /// APP ENTRY POINT
// /// --------------------------------------------------------------
// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//   await Firebase.initializeApp();
//   await _initLocalNotifications();
//   await _requestNotificationPermission();
//
//   FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
//
//   const AndroidInitializationSettings initializationSettingsAndroid =
//   AndroidInitializationSettings('@mipmap/ic_launcher');
//
//   const InitializationSettings initializationSettings = InitializationSettings(
//     android: initializationSettingsAndroid,
//   );
//
//   await flutterLocalNotificationsPlugin.initialize(initializationSettings);
//
//   final bool loggedIn = await isTokenValid();
//
//   runApp(
//     MaterialApp(
//       debugShowCheckedModeBanner: false,
//       home: const MyApp(),
//     ),
//   );
// }
//
// /// --------------------------------------------------------------
// /// MAIN APP STATEFUL WIDGET
// /// --------------------------------------------------------------
// class MyApp extends StatefulWidget {
//   final String? initialRole;
//   const MyApp({super.key, this.initialRole});
//
//   @override
//   State<MyApp> createState() => _MyAppState();
// }
//
// class _MyAppState extends State<MyApp> {
//   bool _isLocked = false;
//   late Map<String, dynamic> _profileData;
//
//   @override
//   void initState() {
//     super.initState();
//     _configureFCM();
//     _applyPendingLockState(); // ✅ restore lock state saved in background
//     _loadProfileData();
//     _initForegroundService();
//   }
//
//   Future<void> _initForegroundService() async {
//     FlutterForegroundTask.init(
//       androidNotificationOptions: AndroidNotificationOptions(
//         channelId: 'customer_lock_channel',
//         channelName: 'Customer Lock Service',
//         channelDescription: 'Monitors lock state for kiosk mode',
//         channelImportance: NotificationChannelImportance.LOW,
//         priority: NotificationPriority.LOW,
//       ),
//       iosNotificationOptions: const IOSNotificationOptions(showNotification: false),
//       foregroundTaskOptions: ForegroundTaskOptions(
//         eventAction: ForegroundTaskEventAction.repeat(5000),
//         autoRunOnBoot: true,
//         allowWakeLock: true,
//         allowWifiLock: true,
//       ),
//     );
//   }
//
//   Future<void> _applyPendingLockState() async {
//     final prefs = await SharedPreferences.getInstance();
//     final isLocked = prefs.getBool('isLocked') ?? false;
//     if (isLocked) {
//       debugPrint("Applying pending lock state...");
//       _enableLock();
//     } else {
//       debugPrint("Applying pending unlock state...");
//       _disableLock();
//     }
//   }
//
//   void _configureFCM() async {
//     FirebaseMessaging messaging = FirebaseMessaging.instance;
//     final token = await messaging.getToken();
//   //  print("🔑 FCM Token: $token");
//
//     FirebaseMessaging.onMessage.listen((message) {
//       print("📩 Foreground FCM: $message");
//       _showNotification(message);
//       _handleLockAction(message);
//     });
//
//     FirebaseMessaging.onMessageOpenedApp.listen((message) {
//       print("📩 FCM opened: $message");
//       _showNotification(message);
//       _handleLockAction(message);
//     });
//   }
//
//   Future<void> _showNotification(RemoteMessage message) async {
//     final notification = message.notification;
//     if (notification == null) return;
//
//     const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
//       'high_importance_channel',
//       'High Importance Notifications',
//       importance: Importance.max,
//       priority: Priority.high,
//       playSound: true,
//     );
//
//     const NotificationDetails platformDetails =
//     NotificationDetails(android: androidDetails);
//
//     await flutterLocalNotificationsPlugin.show(
//       notification.hashCode,
//       notification.title ?? "Notification",
//       notification.body ?? "",
//       platformDetails,
//     );
//   }
//
//   void _handleLockAction(RemoteMessage message) {
//     final body = message.notification?.body ?? "";
//     if (body == "Device Locked for unpaid due amount") {
//       _enableLock();
//     } else if (body == "Device Unlocked") {
//       _disableLock();
//     }
//   }
//
//   Future<void> _enableLock() async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setBool('isLocked', true);
//
//     setState(() => _isLocked = true);
//
//     Navigator.of(context).pushReplacement(
//       MaterialPageRoute(builder: (_) => const LockScreen()),
//     );
//
//     if (!await FlutterForegroundTask.isRunningService) {
//       await FlutterForegroundTask.startService(
//         notificationTitle: 'Device Locked',
//         notificationText: 'Kiosk Lock active',
//         callback: startCallback,
//       );
//     }
//
//     try {
//       await platform.invokeMethod('startLockTask');
//     } catch (e) {
//       debugPrint("startLockTask error: $e");
//     }
//   }
//
//   Future<void> _disableLock() async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setBool('isLocked', false);
//
//     try {
//       await platform.invokeMethod('stopLockTask');
//     } catch (e) {
//       debugPrint("stopLockTask error: $e");
//     }
//   }
//
//   Future<void> _loadProfileData() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final savedKey = prefs.getString("product_key") ?? "";
//
//       if (savedKey.isNotEmpty) {
//         final response = await http.post(
//           Uri.parse(ApiConstants.getCustomerProfile),
//           headers: {"Content-Type": "application/json"},
//           body: jsonEncode({"product_key": savedKey}),
//         );
//
//         if (response.statusCode == 200) {
//           final data = jsonDecode(response.body);
//           if (data['status'] == "success") {
//             setState(() => _profileData = data['data']['profile_data']);
//           }
//         }
//       }
//     } catch (e) {
//       print("Profile load error: $e");
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       debugShowCheckedModeBanner: false,
//       title: 'Parent Control App',
//       theme: ThemeData(primarySwatch: Colors.indigo),
//       home: const AuthScreen(),
//     );
//   }
// }
//
// /// --------------------------------------------------------------
// /// AUTH SCREEN
// /// --------------------------------------------------------------
// class AuthScreen extends StatefulWidget {
//   const AuthScreen({super.key});
//
//   @override
//   State<AuthScreen> createState() => _AuthScreenState();
// }
//
// class _AuthScreenState extends State<AuthScreen> {
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       _checkAuth();
//     });
//   }
//
//   Future<void> _checkAuth() async {
//     try {
//       final deviceInfo = DeviceInfoPlugin();
//       String? deviceId;
//
//       if (Theme.of(context).platform == TargetPlatform.android) {
//         final androidInfo = await deviceInfo.androidInfo;
//         deviceId = androidInfo.id;
//       } else {
//         final iosInfo = await deviceInfo.iosInfo;
//         deviceId = iosInfo.identifierForVendor;
//       }
//
//       if (deviceId == null) {
//         _safeNavigate(const ProductKeyScreen());
//         return;
//       }
//
//       final response = await http.post(
//         Uri.parse(ApiConstants.getCustomerProfilebyToken),
//         headers: {"Content-Type": "application/json"},
//         body: jsonEncode({"product_token": deviceId}),
//       );
//
//       if (response.statusCode == 200) {
//         final data = jsonDecode(response.body);
//         debugPrint("Auth Response: $data");
//
//         if (data['status'] == 'success') {
//           final profile = data['data']['profile_data'];
//
//           if (profile == null) {
//             // Handle null profile first to avoid NoSuchMethodError
//             await LockService.disableLock();
//             _safeNavigate(const ProductKeyScreen());
//           } else if (profile['app_is_lock'] == 1) {
//             // Now it's safe to access fields inside profile
//             _safeNavigate(const LockScreen());
//             await LockService.enableLock();
//           } else {
//             await LockService.disableLock();
//             _safeNavigate(CustomerDashboardScreen(profileData: profile));
//           }
//
//           return;
//         }
//       } else {
//         print('❗ Auth fallback triggered');
//       }
//
//       // if (response.statusCode == 200) {
//       //   final data = jsonDecode(response.body);
//       //   debugPrint("Auth Response: $data");
//       //
//       //   if (data['status'] == 'success') {
//       //     final profile = data['data']['profile_data'];
//       //
//       //     if (profile['app_is_lock'] == 1) {
//       //       _safeNavigate(const LockScreen()
//       //       );
//       //       await LockService.enableLock();
//       //     } else if (profile == null){
//       //       await LockService.disableLock();
//       //       _safeNavigate(const ProductKeyScreen()
//       //       );
//       //     }else {
//       //       await LockService.disableLock();
//       //       _safeNavigate(CustomerDashboardScreen(profileData: profile));
//       //     }
//       //     return;
//       //   }
//       // } else {
//       //   print('❗ Auth fallback triggered');
//       // }
//     } catch (e) {
//       debugPrint("Auth error: $e");
//       _safeNavigate(const ProductKeyScreen());
//     }
//   }
//
//   void _safeNavigate(Widget page) {
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       if (!mounted) return;
//       Navigator.of(context).pushReplacement(
//         MaterialPageRoute(builder: (_) => page),
//       );
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return const Scaffold(
//       body: Center(child: CircularProgressIndicator()),
//     );
//   }
// }
//
// /// --------------------------------------------------------------
// /// TOKEN VALIDATION
// /// --------------------------------------------------------------
// Future<bool> isTokenValid() async {
//   final prefs = await SharedPreferences.getInstance();
//   final token = prefs.getString('token');
//   if (token == null) return false;
//
//   final bool isExpired = JwtDecoder.isExpired(token);
//   if (isExpired) {
//     await prefs.remove('token');
//     return false;
//   }
//
//   return true;
// }
//
// // import 'dart:convert';
// //
// // import 'package:device_info_plus/device_info_plus.dart';
// // import 'package:firebase_core/firebase_core.dart';
// // import 'package:flutter/material.dart';
// // import 'package:flutter/services.dart';
// // import 'package:http/http.dart' as http;
// // import 'package:flutter_foreground_task/flutter_foreground_task.dart';
// // import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// // import 'package:googleapis_auth/auth.dart';
// // import 'package:googleapis_auth/auth_io.dart';
// // import 'package:jwt_decoder/jwt_decoder.dart';
// // import 'package:security_app/features/auth/login_screen.dart';
// // import 'package:security_app/features/customer_dashboard/cusDashboard.dart';
// // import 'package:shared_preferences/shared_preferences.dart';
// // import 'core/constants/constants.dart';
// // import 'core/services/lock.dart';
// // import 'features/customer_dashboard/lock.dart';
// // import 'features/dealer_dashboard/admin_screen.dart';
// // import 'package:flutter/material.dart';
// // import 'package:firebase_database/firebase_database.dart';
// // import 'package:shared_preferences/shared_preferences.dart';
// // import 'package:firebase_messaging/firebase_messaging.dart';
// //
// // import 'features/dealer_dashboard/dashboard_screen.dart';
// //
// //
// // @pragma('vm:entry-point')
// // Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
// //   await Firebase.initializeApp();
// //
// //   // Initialize notifications for this isolate
// //   const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
// //   const initSettings = InitializationSettings(android: androidInit);
// //   await flutterLocalNotificationsPlugin.initialize(initSettings);
// //
// //   final body = message.notification?.body ?? message.data['body'] ?? '';
// //   print("FCM BG: $body");
// //
// //   // Save lock state
// //   final prefs = await SharedPreferences.getInstance();
// //   if (body.contains("Device Locked for unpaid due amount")) {
// //     await prefs.setBool('isLocked', true);
// //     _enableLock();
// //   } else if (body.contains("Device Unlocked")) {
// //     await prefs.setBool('isLocked', false);
// //     _disableLock();
// //   }
// //
// //   // Show a local notification to wake device
// //   await _showNotification(body);
// // }
// //
// //
// // @pragma('vm:entry-point')
// // void startCallback() {
// //   FlutterForegroundTask.setTaskHandler(_BackgroundHandler());
// // }
// // const platform = MethodChannel('device.lock');
// //
// //
// // class _BackgroundHandler extends TaskHandler {
// //   @override
// //   Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
// //     // Initialization logic when the service starts
// //     debugPrint('Foreground service started at $timestamp');
// //   }
// //
// //   @override
// //   void onRepeatEvent(DateTime timestamp) async {
// //     // Runs repeatedly in the background
// //     final isLocked = await FlutterForegroundTask.getData(key: 'isLocked') ?? false;
// //     if (isLocked == true || isLocked == 'true') {
// //       FlutterForegroundTask.launchApp('/');
// //     }
// //   }
// //
// //   @override
// //   Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
// //     debugPrint('Foreground service destroyed at $timestamp');
// //   }
// //
// //   @override
// //   void onNotificationPressed() {
// //     FlutterForegroundTask.launchApp('/');
// //   }
// // }
// //
// // // Local notifications instance
// // final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
// //     FlutterLocalNotificationsPlugin();
// //
// // Future<void> _initLocalNotifications() async {
// //   const AndroidInitializationSettings androidInit =
// //       AndroidInitializationSettings('@mipmap/ic_launcher');
// //
// //   const InitializationSettings initSettings = InitializationSettings(
// //     android: androidInit,
// //   );
// //
// //   await flutterLocalNotificationsPlugin.initialize(initSettings);
// // }
// //
// // // // for admin
// // void main() async {
// //   WidgetsFlutterBinding.ensureInitialized();
// //   await Firebase.initializeApp();
// //   await _requestNotificationPermission();
// //   FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
// //
// //   const AndroidInitializationSettings initializationSettingsAndroid =
// //   AndroidInitializationSettings('@mipmap/ic_launcher');
// //
// //   const InitializationSettings initializationSettings = InitializationSettings(
// //     android: initializationSettingsAndroid,
// //   );
// //
// //   await flutterLocalNotificationsPlugin.initialize(initializationSettings);
// //
// //   final bool loggedIn = await isTokenValid();
// //
// //   runApp(
// //     MaterialApp(
// //       debugShowCheckedModeBanner: false,
// //       initialRoute: loggedIn ? DashboardScreen.route : LoginScreen.route,
// //       routes: {
// //         LoginScreen.route: (context) => const LoginScreen(),
// //         DashboardScreen.route: (context) => const DashboardScreen(),
// //       },
// //     ),
// //   );
// // }
// // //new for users
// //
// //
// // Future<void> _enableLock() async {
// //   final prefs = await SharedPreferences.getInstance();
// //   await prefs.setBool('isLocked', true);
// //
// //   // setState(() => _isLocked = true);
// //
// //   // Navigate to a new route instead of using Stack overlay
// //   // Navigator.of(context).pushReplacement(
// //   //   MaterialPageRoute(builder: (_) => const LockScreen()),
// //   // );
// //
// //   if (!await FlutterForegroundTask.isRunningService) {
// //     await FlutterForegroundTask.startService(
// //       notificationTitle: 'Device Locked',
// //       notificationText: 'Kiosk Lock active',
// //       callback: startCallback,
// //     );
// //   }
// //
// //   try {
// //     await platform.invokeMethod('startLockTask');
// //   } catch (e) {
// //     debugPrint("startLockTask error: $e");
// //   }
// // }
// //
// // Future<void> _disableLock() async {
// //   final prefs = await SharedPreferences.getInstance();
// //   await prefs.setBool('isLocked', false);
// //
// //   // Don't call setState() here
// //   try {
// //     await platform.invokeMethod('stopLockTask');
// //   } catch (e) {
// //     debugPrint("stopLockTask error: $e");
// //   }
// // }
// //
// //
// // void _handleLockAction(RemoteMessage message) {
// //   final body = message.notification?.body ?? "";
// //   if (body == "Device Locked for unpaid due amount") {
// //     _enableLock();
// //   } else if (body == "Device Unlocked") {
// //     _disableLock();
// //   }
// // }
// //
// //
// // void main() async {
// //   WidgetsFlutterBinding.ensureInitialized();
// //   await Firebase.initializeApp();
// //   // await LockService.disableLock();
// //   await _initLocalNotifications();
// //   await _requestNotificationPermission();
// //   FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
// //
// //   const AndroidInitializationSettings initializationSettingsAndroid =
// //   AndroidInitializationSettings('@mipmap/ic_launcher');
// //
// //   const InitializationSettings initializationSettings = InitializationSettings(
// //     android: initializationSettingsAndroid,
// //   );
// //
// //   await flutterLocalNotificationsPlugin.initialize(initializationSettings);
// //
// //   final bool loggedIn = await isTokenValid();
// //
// //
// //   runApp(
// //     MaterialApp(
// //       debugShowCheckedModeBanner: false,
// //       home: const MyApp(),
// //     ),
// //   );
// // }
// //
// // class MyApp extends StatefulWidget {
// //   final String? initialRole;
// //
// //   const MyApp({super.key, this.initialRole});
// //
// //   @override
// //   State<MyApp> createState() => _MyAppState();
// // }
// //
// // class _MyAppState extends State<MyApp> {
// //   bool _isLocked = false;
// //   late Map<String, dynamic> _profileData;
// //
// //   @override
// //   void initState() {
// //     super.initState();
// //     _configureFCM();
// //     _loadProfileData();
// //     _initForegroundService();
// //   }
// //
// //   Future<void> _initForegroundService() async {
// //     FlutterForegroundTask.init(
// //       androidNotificationOptions: AndroidNotificationOptions(
// //         channelId: 'customer_lock_channel',
// //         channelName: 'Customer Lock Service',
// //         channelDescription: 'Monitors lock state for kiosk mode',
// //         channelImportance: NotificationChannelImportance.LOW,
// //         priority: NotificationPriority.LOW,
// //       ),
// //       iosNotificationOptions: const IOSNotificationOptions(showNotification: false),
// //       foregroundTaskOptions: ForegroundTaskOptions(
// //         eventAction: ForegroundTaskEventAction.repeat(5000),
// //         autoRunOnBoot: true,
// //         allowWakeLock: true,
// //         allowWifiLock: true,
// //       ),
// //     );
// //   }
// //
// //   void _configureFCM() async {
// //     FirebaseMessaging messaging = FirebaseMessaging.instance;
// //     final token = await messaging.getToken();
// //     print("🔑 FCM Token: $token");
// //
// //     FirebaseMessaging.onMessage.listen((message) {
// //       print("📩 Foreground message: $message");
// //       _showNotification(message);
// //       _handleLockAction(message);
// //     });
// //
// //     FirebaseMessaging.onMessageOpenedApp.listen((message) {
// //       print("📩 onMessageOpenedApp: $message");
// //       _showNotification(message);
// //       _handleLockAction(message);
// //     });
// //   }
// //
// //   Future<void> _showNotification(RemoteMessage message) async {
// //     final notification = message.notification;
// //     if (notification == null) return;
// //
// //     const AndroidNotificationDetails androidDetails =
// //     AndroidNotificationDetails(
// //       'high_importance_channel',
// //       'High Importance Notifications',
// //       importance: Importance.max,
// //       priority: Priority.high,
// //       playSound: true,
// //     );
// //
// //     const NotificationDetails platformDetails =
// //     NotificationDetails(android: androidDetails);
// //
// //     await flutterLocalNotificationsPlugin.show(
// //       notification.hashCode,
// //       notification.title ?? "Notification",
// //       notification.body ?? "",
// //       platformDetails,
// //     );
// //   }
// //
// //   void _handleLockAction(RemoteMessage message) {
// //     final body = message.notification?.body ?? "";
// //     print("message.notification");
// //     print(message.notification?.android);
// //     if (body == "Device Locked for unpaid due amount") {
// //       _enableLock();
// //     } else if (body == "Device Unlocked") {
// //       _disableLock();
// //     }
// //   }
// //
// //   Future<void> _enableLock() async {
// //     final prefs = await SharedPreferences.getInstance();
// //     await prefs.setBool('isLocked', true);
// //
// //     setState(() => _isLocked = true);
// //
// //     // Navigate to a new route instead of using Stack overlay
// //     Navigator.of(context).pushReplacement(
// //       MaterialPageRoute(builder: (_) => const LockScreen()),
// //     );
// //
// //     if (!await FlutterForegroundTask.isRunningService) {
// //       await FlutterForegroundTask.startService(
// //         notificationTitle: 'Device Locked',
// //         notificationText: 'Kiosk Lock active',
// //         callback: startCallback,
// //       );
// //     }
// //
// //     try {
// //       await platform.invokeMethod('startLockTask');
// //     } catch (e) {
// //       debugPrint("startLockTask error: $e");
// //     }
// //   }
// //
// //   Future<void> _disableLock() async {
// //     final prefs = await SharedPreferences.getInstance();
// //     await prefs.setBool('isLocked', false);
// //
// //     // Don't call setState() here
// //     try {
// //       await platform.invokeMethod('stopLockTask');
// //     } catch (e) {
// //       debugPrint("stopLockTask error: $e");
// //     }
// //   }
// //
// //
// //   Future<void> _loadProfileData() async {
// //     try {
// //       final prefs = await SharedPreferences.getInstance();
// //       final savedKey = prefs.getString("product_key") ?? "";
// //
// //       if (savedKey.isNotEmpty) {
// //         final response = await http.post(
// //           Uri.parse(ApiConstants.getCustomerProfile),
// //           headers: {"Content-Type": "application/json"},
// //           body: jsonEncode({"product_key": savedKey}),
// //         );
// //
// //         if (response.statusCode == 200) {
// //           final data = jsonDecode(response.body);
// //           if (data['status'] == "success") {
// //             setState(() => _profileData = data['data']['profile_data']);
// //           }
// //         }
// //       }
// //     } catch (e) {
// //       print("Refresh error: $e");
// //     }
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return MaterialApp(
// //       debugShowCheckedModeBanner: false,
// //       title: 'Parent Control App',
// //       theme: ThemeData(primarySwatch: Colors.indigo),
// //       home: AuthScreen(),
// //     );
// //   }
// // }
// //
// //
// //
// // class AuthScreen extends StatefulWidget {
// //   const AuthScreen({super.key});
// //
// //   @override
// //   State<AuthScreen> createState() => _AuthScreenState();
// // }
// //
// // class _AuthScreenState extends State<AuthScreen> {
// //   @override
// //   void initState() {
// //     super.initState();
// //     // Run after build to avoid context issues
// //     WidgetsBinding.instance.addPostFrameCallback((_) {
// //       _checkAuth();
// //     });
// //   }
// //
// //   Future<void> _checkAuth() async {
// //     try {
// //       final deviceInfo = DeviceInfoPlugin();
// //       String? deviceId;
// //
// //       print('deviceId: $deviceId');
// //       // ✅ Don't use Theme.of(context) here — use Platform
// //       if (Theme.of(context).platform == TargetPlatform.android) {
// //         final androidInfo = await deviceInfo.androidInfo;
// //         deviceId = androidInfo.id;
// //       } else {
// //         final iosInfo = await deviceInfo.iosInfo;
// //         deviceId = iosInfo.identifierForVendor;
// //       }
// //
// //       print('deviceId: $deviceId');
// //
// //       if (deviceId == null) {
// //         _safeNavigate(const ProductKeyScreen());
// //         return;
// //       }
// //
// //       final response = await http.post(
// //         Uri.parse(ApiConstants.getCustomerProfilebyToken),
// //         headers: {"Content-Type": "application/json"},
// //         body: jsonEncode({"product_token": deviceId}),
// //       );
// //
// //       if (response.statusCode == 200) {
// //         final data = jsonDecode(response.body);
// //         debugPrint("Auth Response: $data");
// //
// //         if (data['status'] == 'success') {
// //           final profile = data['data']['profile_data'];
// //
// //           // final prefs = await SharedPreferences.getInstance();
// //           // await prefs.setString('product_token', deviceId);
// //           // await prefs.setString('profile_data', jsonEncode(profile));
// //
// //           if (profile['app_is_lock'] == 1) {
// //             _safeNavigate(const LockScreen());
// //             await LockService.enableLock();
// //           } else {
// //             await LockService.disableLock();
// //             _safeNavigate(
// //               CustomerDashboardScreen(profileData: profile),
// //             );
// //           }
// //           return;
// //         }
// //       }else{
// //         print('else is working');
// //       }
// //
// //       // _safeNavigate(const ProductKeyScreen());
// //     } catch (e) {
// //       debugPrint("Auth error: $e");
// //       _safeNavigate(const ProductKeyScreen());
// //     }
// //   }
// //
// //   // ✅ Safe wrapper for navigation to avoid build-time exceptions
// //   void _safeNavigate(Widget page) {
// //     WidgetsBinding.instance.addPostFrameCallback((_) {
// //       if (!mounted) return;
// //       Navigator.of(context).pushReplacement(
// //         MaterialPageRoute(builder: (_) => page),
// //       );
// //     });
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return const Scaffold(
// //       body: Center(
// //         child: CircularProgressIndicator(),
// //       ),
// //     );
// //   }
// // }
// //
// // Future<void> _showNotification(RemoteMessage message) async {
// //   final notification = message.notification;
// //
// //   if (notification != null) {
// //     const AndroidNotificationDetails androidDetails =
// //         AndroidNotificationDetails(
// //           'high_importance_channel', // channel id
// //           'High Importance Notifications', // channel name
// //           importance: Importance.max,
// //           priority: Priority.high,
// //           showWhen: true,
// //         );
// //
// //     const NotificationDetails platformDetails = NotificationDetails(
// //       android: androidDetails,
// //     );
// //
// //     await flutterLocalNotificationsPlugin.show(
// //       notification.hashCode,
// //       notification.title ?? "Notification",
// //       notification.body ?? "",
// //       platformDetails,
// //     );
// //   }
// // }
// //
// //
// //
// // // ///  Lock/Unlock action
// //
// //
// // Future<void> _requestNotificationPermission() async {
// //   FirebaseMessaging messaging = FirebaseMessaging.instance;
// //
// //   NotificationSettings settings = await messaging.requestPermission(
// //     alert: true,
// //     badge: true,
// //     sound: true,
// //   );
// //
// //   if (settings.authorizationStatus == AuthorizationStatus.authorized) {
// //     print('User granted permission');
// //   } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
// //     print('User granted provisional permission');
// //   } else {
// //     print('User declined permission');
// //   }
// // }
// //
// // Future<bool> isTokenValid() async {
// //   final prefs = await SharedPreferences.getInstance();
// //   final token = prefs.getString('token');
// //
// //   if (token == null) return false;
// //
// //   // Check if expired using JWT claims
// //   final bool isExpired = JwtDecoder.isExpired(token);
// //
// //   if (isExpired) {
// //     await prefs.remove('token');
// //     return false;
// //   }
// //
// //   return true;
// // }
// //
// // //for admin purpose
// //
// // //
