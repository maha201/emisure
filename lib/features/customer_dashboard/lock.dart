import 'dart:async';
import 'dart:convert';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/constants.dart';
import '../../core/services/lock.dart';
import '../../main.dart';
import 'cusDashboard.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({Key? key}) : super(key: key);

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  bool _isLocked = true;
  late final prefs;
  bool _navigated = false;
  Timer? _pollingTimer;


  @override
  void initState() {
    super.initState();
    _initLockStatus();
    _configureFCM();
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   _checkAuth();
    // });
  }


  /// Initialize lock status and start auto-check
  Future<void> _initLockStatus() async {
    // prefs = await SharedPreferences.getInstance();
    // _isLocked = prefs.getBool('isLocked') ?? true;

    // Periodically check lock status (like StreamBuilder)
    // _pollingTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
    //   await _checkAuth();
    // });

    // Run once at start
    _checkAuth();
  }
  Future<void> _checkAuth() async {
    if (!mounted) return;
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

      if (deviceId == null) {
        _navigateSafely(const ProductKeyScreen());
        return;
      }

      final response = await http.post(
        Uri.parse(ApiConstants.getCustomerProfilebyToken),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"product_token": deviceId}),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'success') {
          final profile = data['data']['profile_data'];

          if (profile['app_is_lock'] == 1) {
            await LockService.enableLock();
            if (mounted) {
              _navigateSafely(const LockScreen());
            }
          } else {
            await LockService.disableLock();
            if (mounted) {
              _navigateSafely(CustomerDashboardScreen(profileData: profile));
            }
          }
        }
      } else {
        debugPrint('❗ Auth fallback triggered');
      }
    } catch (e) {
      debugPrint("Auth error1: $e");
    }
  }

  void _navigateSafely(Widget page) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => page),
            (route) => false,
      );
    });
  }
  //
  // Future<void> _checkAuth() async {
  //   if (!mounted) return; // Prevent call after dispose
  //   try {
  //     final deviceInfo = DeviceInfoPlugin();
  //     String? deviceId;
  //
  //     if (Theme.of(context).platform == TargetPlatform.android) {
  //       final androidInfo = await deviceInfo.androidInfo;
  //       deviceId = androidInfo.id;
  //     } else {
  //       final iosInfo = await deviceInfo.iosInfo;
  //       deviceId = iosInfo.identifierForVendor;
  //     }
  //
  //     print('deviceId');
  //     print(deviceId);
  //     if (deviceId == null) {
  //       _navigateSafely(const ProductKeyScreen());
  //       return;
  //     }
  //
  //     final response = await http.post(
  //       Uri.parse(ApiConstants.getCustomerProfilebyToken),
  //       headers: {"Content-Type": "application/json"},
  //       body: jsonEncode({"product_token": deviceId}),
  //     );
  //
  //     if (!mounted) return;
  //
  //     if (response.statusCode == 200) {
  //       final data = jsonDecode(response.body);
  //
  //       if (data['status'] == 'success') {
  //         final profile = data['data']['profile_data'];
  //
  //         if (profile['app_is_lock'] == 1) {
  //           await LockService.enableLock();
  //           _navigateSafely(const LockScreen());
  //         } else {
  //           await LockService.disableLock();
  //           _navigateSafely(CustomerDashboardScreen(profileData: profile));
  //         }
  //       }
  //     } else {
  //       debugPrint('❗ Auth fallback triggered');
  //     }
  //   } catch (e) {
  //     debugPrint("Auth error1: $e");
  //  //   if (mounted) _navigateSafely(const ProductKeyScreen());
  //   }
  // }
  //
  // void _navigateSafely(Widget page) {
  //   if (!mounted) return;
  //   Future.microtask(() {
  //     if (!mounted) return;
  //     Navigator.of(context).pushReplacement(
  //       MaterialPageRoute(builder: (_) => page),
  //     );
  //   });
  // }

  void _configureFCM() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    // Background / terminated handling
    FirebaseMessaging.onMessage.listen((message) {
      _handleLockAction(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleLockAction(message);
    });
  }


  Future<void> _handleLockAction(RemoteMessage message) async {
    print("📩 FCM received: ${message.data}");

    if (message.data.containsKey("body")) {
      if (message.data["body"] == "Device Locked for unpaid due amount") {
        _safeNavigate(const LockScreen());
        await LockService.enableLock();
        print("🔒 Kiosk LOCK enabled via notification");
      } else if (message.data["body"] == "Device Unlocked") {
        _checkAuth();
        print("🔓 Kiosk LOCK disabled via notification");
      }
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
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.lock_outline, size: 100, color: Colors.white70),
              SizedBox(height: 24),
              Text(
                "Device Locked for unpaid due amount contact admin",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
