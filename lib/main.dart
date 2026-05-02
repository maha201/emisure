import 'dart:convert';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:jwt_decoder/jwt_decoder.dart';
import 'features/customer_dashboard/lock.dart';
import 'features/customer_dashboard/cusDashboard.dart';
import 'core/constants/constants.dart';
import 'core/services/lock.dart';
import 'features/auth/login_screen.dart';
import 'features/dealer_dashboard/dashboard_screen.dart';
import 'main1.dart';

// 🔔 Local notifications instance
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

const platform = MethodChannel('device.lock');

/// --------------------------------------------------------------
/// BACKGROUND FCM HANDLER
/// --------------------------------------------------------------
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Save lock state
  final prefs = await SharedPreferences.getInstance();
  final body = message.notification?.body ?? message.data['body'] ?? '';
  if (body.contains("Device Locked for unpaid due amount")) {
    await prefs.setBool('isLocked', true);
  } else if (body.contains("Device Unlocked")) {
    await prefs.setBool('isLocked', false);
  }

  // Launch MainActivity via MethodChannel
  const channel = MethodChannel('device.lock');
  try {
    await channel.invokeMethod('startLockTask');
  } catch (e) {
    print("Error launching MainActivity: $e");
  }
}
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

/// Raw notification display for background isolate
Future<void> _showRawNotification(String body) async {
  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'high_importance_channel',
    'High Importance Notifications',
    importance: Importance.max,
    priority: Priority.high,
    showWhen: true,
    playSound: true,
  );

  const NotificationDetails platformDetails = NotificationDetails(
    android: androidDetails,
  );

  await flutterLocalNotificationsPlugin.show(
    DateTime.now().millisecondsSinceEpoch ~/ 1000,
    "Security Alert",
    body,
    platformDetails,
  );
}

/// --------------------------------------------------------------
/// FOREGROUND SERVICE HANDLER
/// --------------------------------------------------------------
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(_BackgroundHandler());
}

class _BackgroundHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    debugPrint('Foreground service started at $timestamp');
  }

  @override
  void onRepeatEvent(DateTime timestamp) async {
    final isLocked =
        await FlutterForegroundTask.getData(key: 'isLocked') ?? false;
    if (isLocked == true || isLocked == 'true') {
      FlutterForegroundTask.launchApp('/');
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    debugPrint('Foreground service destroyed at $timestamp');
  }

  @override
  void onNotificationPressed() {
    FlutterForegroundTask.launchApp('/');
  }
}

/// --------------------------------------------------------------
/// INITIALIZATION HELPERS
/// --------------------------------------------------------------
Future<void> _initLocalNotifications() async {
  const AndroidInitializationSettings androidInit =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initSettings = InitializationSettings(
    android: androidInit,
  );

  await flutterLocalNotificationsPlugin.initialize(initSettings);
}

Future<void> _requestNotificationPermission() async {
  FirebaseMessaging messaging = FirebaseMessaging.instance;

  NotificationSettings settings = await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  if (settings.authorizationStatus == AuthorizationStatus.authorized) {
    print('✅ User granted permission');
  } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
    print('✅ User granted provisional permission');
  } else {
    print('❌ User declined permission');
  }
}

/// --------------------------------------------------------------
/// APP ENTRY POINT
/// --------------------------------------------------------------
/// for dealerShop App
///
Future<bool> isTokenValid() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');
  if (token == null) return false;

  final bool isExpired = JwtDecoder.isExpired(token);
  if (isExpired) {
    await prefs.remove('token');
    return false;
  }

  return true;
}

// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//   await Firebase.initializeApp();
//   await _requestNotificationPermission();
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
//       initialRoute: loggedIn ? DashboardScreen.route : LoginScreen.route,
//       routes: {
//         LoginScreen.route: (context) => const LoginScreen(),
//         DashboardScreen.route: (context) => const DashboardScreen(),
//       },
//     ),
//   );
// }

/// for customer App
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await _initLocalNotifications();
  await _requestNotificationPermission();

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );

  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

 // final bool loggedIn = await isTokenValid();

  runApp(MaterialApp(debugShowCheckedModeBanner: false, home: const MyApp()));
}

/// --------------------------------------------------------------
/// MAIN APP STATEFUL WIDGET
/// --------------------------------------------------------------
class MyApp extends StatefulWidget {
  final String? initialRole;

  const MyApp({super.key, this.initialRole});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _isLocked = false;
  late Map<String, dynamic> _profileData;

  @override
  void initState() {
    super.initState();
    _configureFCM();
    _applyPendingLockState(); // ✅ restore lock state saved in background
    _loadProfileData();
    _initForegroundService();
  }

  Future<void> _initForegroundService() async {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'customer_lock_channel',
        channelName: 'Customer Lock Service',
        channelDescription: 'Monitors lock state for kiosk mode',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(5000),
        autoRunOnBoot: true,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  Future<void> _applyPendingLockState() async {
    final prefs = await SharedPreferences.getInstance();
    final isLocked = prefs.getBool('isLocked') ?? false;
    if (isLocked) {
      debugPrint("Applying pending lock state...");
      _enableLock();
    } else {
      debugPrint("Applying pending unlock state...");
      _disableLock();
    }
  }

  void _configureFCM() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    final token = await messaging.getToken();
    print("🔑 FCM Token: $token");

    FirebaseMessaging.onMessage.listen((message) {
      print("📩 Foreground FCM: $message");
      _showNotification(message);
      _handleLockAction(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      print("📩 FCM opened: $message");
      _showNotification(message);
      _handleLockAction(message);
    });
  }

  Future<void> _showNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'high_importance_channel',
          'High Importance Notifications',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
        );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
    );

    await flutterLocalNotificationsPlugin.show(
      notification.hashCode,
      notification.title ?? "Notification",
      notification.body ?? "",
      platformDetails,
    );
  }

  void _handleLockAction(RemoteMessage message) async{
    final body = message.notification?.body ?? "";
    if (body == "Device Locked for unpaid due amount") {
      _safeNavigate(const LockScreen());
      await LockService.enableLock();
    } else if (body == "Device Unlocked") {
      await LockService.disableLock();
      _safeNavigate(const AuthScreen());
    }
  }

  Future<void> _enableLock() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLocked', true);

    setState(() => _isLocked = true);

    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const LockScreen()));

    if (!await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.startService(
        notificationTitle: 'Device Locked',
        notificationText: 'Kiosk Lock active',
        callback: startCallback,
      );
    }

    try {
      await platform.invokeMethod('startLockTask');
    } catch (e) {
      debugPrint("startLockTask error: $e");
    }
  }

  Future<void> _disableLock() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLocked', false);

    try {
      await platform.invokeMethod('stopLockTask');
    } catch (e) {
      debugPrint("stopLockTask error: $e");
    }
  }

  Future<void> _loadProfileData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedKey = prefs.getString("product_key") ?? "";

      if (savedKey.isNotEmpty) {
        final response = await http.post(
          Uri.parse(ApiConstants.getCustomerProfile),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({"product_key": savedKey}),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['status'] == 'success') {
            final profile = data['data']['profile_data'];

            if (profile == null) {
              // Handle null profile first to avoid NoSuchMethodError
              await LockService.disableLock();
              _safeNavigate(const ProductKeyScreen());
            } else if (profile['app_is_lock'] == 0) {
              // Now it's safe to access fields inside profile
              await LockService.disableLock();
              _safeNavigate(CustomerDashboardScreen(profileData: profile));
            } else if (profile['app_is_lock'] == 1) {
              _safeNavigate(const LockScreen());
              await LockService.enableLock();
            } else {
              print('else is working');
            }

            return;
          } else {
            print('else is working');
          }
        }
      }
    } catch (e) {
      print("Profile load error: $e");
    }
  }

  void _safeNavigate(Widget page) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => page));
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Parent Control App',
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: const AuthScreen(),
    );
  }
}

/// --------------------------------------------------------------
/// AUTH SCREEN
/// --------------------------------------------------------------
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAuth();
    });
  }

  Future<void> _checkAuth() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      String? deviceId;

      if (Theme.of(context).platform == TargetPlatform.android) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id;
      } else {
        final iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor;
      }
      print('deviceId');
      print(deviceId);

      // if (deviceId == null) {
      //   _safeNavigate(const ProductKeyScreen());
      //   return;
      // }

      final response = await http.post(
        Uri.parse(ApiConstants.getCustomerProfilebyToken),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"product_token": deviceId}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint("Auth Response: $data");

        if (data['status'] == 'success') {
          final profile = data['data']['profile_data'];

          print('profile');
          print(profile);
          if (profile == null) {
            // Handle null profile first to avoid NoSuchMethodError
            await LockService.disableLock();
            _safeNavigate(const ProductKeyScreen());
          } else if (profile['app_is_lock'] == 0) {
            // Now it's safe to access fields inside profile
            await LockService.disableLock();
            _safeNavigate(CustomerDashboardScreen(profileData: profile));
          } else if (profile['app_is_lock'] == 1) {
            _safeNavigate(const LockScreen());
            await LockService.enableLock();
          } else {
            print('else is working');
          }

          return;
        } else {
          print('else is working');
        }
      } else {
        print('❗ Auth fallback triggered');
      }
    } catch (e) {
      debugPrint("Auth error: $e");
     // _safeNavigate(const ProductKeyScreen());
    }
  }

  void _safeNavigate(Widget page) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => page));
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
