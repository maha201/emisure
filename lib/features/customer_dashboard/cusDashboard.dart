import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:googleapis_auth/auth.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'dart:ui';
import 'dart:isolate';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter/services.dart';

import 'package:security_app/core/constants/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/lock.dart';
import '../../main.dart';
import 'lock.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> _initLocalNotifications() async {
  const AndroidInitializationSettings androidInit =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initSettings = InitializationSettings(
    android: androidInit,
  );

  await flutterLocalNotificationsPlugin.initialize(initSettings);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await _initLocalNotifications();

  // Load stored product key
  final prefs = await SharedPreferences.getInstance();
  final storedKey = prefs.getString("product_key");

  runApp(MyApp(storedKey: storedKey));
}

class MyApp extends StatelessWidget {
  final String? storedKey;

  const MyApp({super.key, this.storedKey});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Customer App",
      theme: ThemeData(primarySwatch: Colors.blue),
      home:
          storedKey == null
              ? const ProductKeyScreen()
              : FutureBuilder<Map<String, dynamic>>(
                future: _fetchProfile(storedKey!),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Scaffold(
                      body: Container(
                        width: double.infinity,
                        height: double.infinity,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF0D47A1), Color(0xFF1976D2)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            'Please Wait....',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                    );
                  }
                  if (snapshot.hasError || snapshot.data == null) {
                    // fallback if server reject the saved key
                    return const ProductKeyScreen();
                  }
                  return CustomerDashboardScreen(profileData: snapshot.data!);
                },
              ),
    );
  }

  /// Fetch profile again from API to make sure key is still valid
  Future<Map<String, dynamic>> _fetchProfile(String key) async {
    final response = await http.post(
      Uri.parse(ApiConstants.getCustomerProfile),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"product_key": key}),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['status'] == "success") {
        return data['data']['profile_data'];
      }
    }
    throw Exception("Invalid stored key");
  }
}
// Screen 1: Product Key Enter Screen
class ProductKeyScreen extends StatefulWidget {
  static const route = "/product-key";

  const ProductKeyScreen({super.key});

  @override
  State<ProductKeyScreen> createState() => _ProductKeyScreenState();
}

class _ProductKeyScreenState extends State<ProductKeyScreen> {
  final TextEditingController _keyController = TextEditingController();
  bool _loading = false;
  String? _error;


  Future<Map<String, dynamic>> getAllPackageInfo() async {
    final info = await PackageInfo.fromPlatform();

    // Convert to JSON then back to Map so that future fields are automatically included
    final jsonString = jsonEncode(info);
    final Map<String, dynamic> data = jsonDecode(jsonString);

    return data;
  }

  void printAllPackageInfo() async {
    final info = await getAllPackageInfo();
    print("📦 All Package Info:");
    info.forEach((key, value) => print("$key: $value"));
  }


  Future<void> _submitKey() async {
    final productKey = _keyController.text.trim();

    if (productKey.isEmpty) {
      setState(() => _error = "Please enter a product key");
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // 🔹 Get Device Info
      final deviceInfoPlugin = DeviceInfoPlugin();
      String productToken = "unknown";

      if (Platform.isAndroid) {
        final androidInfo = await deviceInfoPlugin.androidInfo;
        productToken = androidInfo.id; // use Android ID as product_token
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfoPlugin.iosInfo;
        productToken = iosInfo.identifierForVendor ?? "unknown";
      }

      // 🔹 Get FCM Token
      final fcmToken = await FirebaseMessaging.instance.getToken();
      print("🔑 FCM Token1: $fcmToken");
      print("📱 Product Token (Device ID): $productToken");

      // 🔹 Send data to server
      final response = await http.post(
        Uri.parse(ApiConstants.getCustomerProfile),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "product_key": productKey,
          "deviceId": fcmToken,
          "product_token": productToken,
        }),
      );

      // 🔹 Handle server response
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('📦 Server Response: $data');

        if (data['status'] == "success") {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString("product_key", productKey);

          // Navigate to dashboard
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => CustomerDashboardScreen(
                profileData: data['data']['profile_data'],
              ),
            ),
          );
        } else {
          setState(() => _error = "Invalid product key");
        }
      } else {
        setState(() => _error = "Server error: ${response.statusCode}");
      }
    } catch (e) {
      print("❌ Error: $e");
      setState(() => _error = "Something went wrong: $e");
    } finally {
      setState(() => _loading = false);
    }
  }

  // Future<void> _submitKey() async {
  //   final productKey = _keyController.text.trim();
  //   if (productKey.isEmpty) {
  //     setState(() => _error = "Please enter a product key");
  //     return;
  //   }
  //
  //   final deviceInfoPlugin = DeviceInfoPlugin();
  //
  //   if (Platform.isAndroid) {
  //     final androidInfo = await deviceInfoPlugin.androidInfo;
  //     return {
  //       'brand': androidInfo.brand,
  //       'device': androidInfo.device,
  //       'model': androidInfo.model,
  //       'manufacturer': androidInfo.manufacturer,
  //       'androidVersion': androidInfo.version.release,
  //       'sdkInt': androidInfo.version.sdkInt,
  //       'id': androidInfo.id, //this as consider as product_token
  //       'isPhysicalDevice': androidInfo.isPhysicalDevice,
  //     };
  //   }
  //
  //   setState(() {
  //     _loading = true;
  //     _error = null;
  //   });
  //
  //   String? token = await FirebaseMessaging.instance.getToken();
  //   print("🔑 FCM Token: $token");
  //
  //   try {
  //     final response = await http.post(
  //       Uri.parse(ApiConstants.getCustomerProfile),
  //       headers: {"Content-Type": "application/json"},
  //       body: jsonEncode({
  //         "product_key": productKey,
  //         "deviceId": token,
  //         "product_token": 'key',
  //       }),
  //     );
  //
  //     if (response.statusCode == 200) {
  //       final data = jsonDecode(response.body);
  //       print('data');
  //       print(data);
  //       final prefs = await SharedPreferences.getInstance();
  //       await prefs.setString("product_key", productKey);
  //
  //       if (data['status'] == "success") {
  //         Navigator.pushReplacement(
  //           context,
  //           MaterialPageRoute(
  //             builder: (_) => CustomerDashboardScreen(
  //               profileData: data['data']['profile_data'],
  //             ),
  //           ),
  //         );
  //       } else {
  //         setState(() => _error = "Invalid product key");
  //       }
  //     } else {
  //       setState(() => _error = "Server error: ${response.statusCode}");
  //     }
  //   } catch (e) {
  //     print("❌ Error $e");
  //     setState(() => _error = "Error: $e");
  //   }
  //
  //   setState(() => _loading = false);
  // }

  @override
  void initState() {
    super.initState();
    _configureFCM();
  }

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
    print("📩 FCM received1: ${message.data}");

    if (message.data.containsKey("body")) {
      if (message.data["body"] == "Device Locked for unpaid due amount") {
        _safeNavigate(const LockScreen());
        await LockService.enableLock();
        print("🔒 Kiosk LOCK enabled via notification");
      } else if (message.data["body"] == "Device Unlocked") {
        await LockService.disableLock();
        _safeNavigate(const AuthScreen());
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
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D47A1), Color(0xFF1976D2)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [Color(0xFF42A5F5), Color(0xFF0D47A1)],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.blue.withOpacity(0.5),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.vpn_key,
                            size: 50,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 25),
                        const Text(
                          "Enter Product Key",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 25),
                        TextField(
                          controller: _keyController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: "Enter your product key",
                            hintStyle: TextStyle(color: Colors.white70),
                            errorText: _error,
                            filled: true,
                            fillColor: Colors.white.withOpacity(0.1),
                            prefixIcon: const Icon(
                              Icons.key,
                              color: Colors.white70,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 25),
                        GestureDetector(
                          onTap: _loading ? null : _submitKey,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF42A5F5), Color(0xFF0D47A1)],
                              ),
                              borderRadius: BorderRadius.circular(15),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 10,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: _loading
                                  ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                                  : const Text(
                                "Continue",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // IconButton(onPressed: (){
                        //   printAllPackageInfo();
                        // }, icon: Icon(Icons.abc)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}



/// ----------------------
/// Customer Dashboard
/// ----------------------
/// //08-10-25



/// 🔒 CUSTOMER DASHBOARD
class CustomerDashboardScreen extends StatefulWidget {
  final Map<String, dynamic> profileData;
  const CustomerDashboardScreen({super.key, required this.profileData});

  @override
  State<CustomerDashboardScreen> createState() =>
      _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  late Map<String, dynamic> _profileData;
  bool _isLocked = false;

  @override
  void initState() {
    super.initState();
    _profileData = widget.profileData;
    _initForegroundService();
    //_loadLockState();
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
      iosNotificationOptions: const IOSNotificationOptions(showNotification: false),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(5000),
        autoRunOnBoot: true,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  // Future<void> _loadLockState() async {
  //   final prefs = await SharedPreferences.getInstance();
  //   final locked = prefs.getBool('isLocked') ?? false;
  //   setState(() => _isLocked = locked);
  //   await FlutterForegroundTask.saveData(key: 'isLocked', value: locked);
  //
  //   if (locked) {
  //     try {
  //       await platform.invokeMethod('startLockTask');
  //     } catch (e) {
  //       debugPrint("startLockTask failed: $e");
  //     }
  //   }
  // }

  Future<void> _refreshData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedKey = prefs.getString("product_key") ?? "";

      final deviceInfo = DeviceInfoPlugin();
      String? deviceId;

      if (Theme.of(context).platform == TargetPlatform.android) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id;
      } else {
        final iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor;
      }
      if (savedKey.isNotEmpty) {
        final response = await http.post(
          Uri.parse(ApiConstants.getCustomerProfilebyToken),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({"product_token": deviceId}),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['status'] == "success") {
            setState(() => _profileData = data['data']['profile_data']);
          }else{
            print('else is working');
          }
        }
      }
    } catch (e) {
      print("Refresh error: $e");
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildDashboard(),
    );
  }


  Future<void> sendPushNotification(
      String deviceToken, String title, String body, String screen) async
  {
    try {
      final serviceAccountKey = await rootBundle.loadString('images/service-account.json');
      final credentials = ServiceAccountCredentials.fromJson(serviceAccountKey);
      final authClient = await clientViaServiceAccount(
          credentials, ['https://www.googleapis.com/auth/firebase.messaging']);

      final message = {
        "message": {
          "notification": {"title": title, "body": body},
          "data": {"action": screen},
          "token": deviceToken,
          "android": {
            "priority": "high",
            "notification": {"click_action": "FLUTTER_NOTIFICATION_CLICK"}
          }
        }
      };

      final response = await authClient.post(
        Uri.parse('https://fcm.googleapis.com/v1/projects/auditing-52ff0/messages:send'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(message),
      );

      print(response.statusCode == 200
          ? '✅ Notification Sent: ${response.body}'
          : '❌ Notification Failed: ${response.body}');
      authClient.close();
    } catch (e) {
      print('❌ Send error: $e');
    }
  }

  /// 🏠 DASHBOARD UI (unchanged)
  Widget _buildDashboard() {
    final name = _profileData['name'] ?? "Customer";
    final dues = _profileData['installment_dues'] ?? [];

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0D47A1), Color(0xFF1976D2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Welcome to Dashboard",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white70,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      // IconButton(onPressed: (){
                      //   sendPushNotification
                      //     ('fsaSGL6zTaigbrqs4BCdtC:APA91bGlsr_WmLHbebrb6dfelvJsl_A6ajZP2RLHT3LP49792_5e0Y_LGLdOHRoomqmTKtHxAhN_N9Cp0Lv7cnLJI4T0B2bJS2TXlaatbI1Ljx2aj09DTgE','Retail Shop Application','Device Locked for unpaid due amount','/');
                      // }, icon: Icon(Icons.abc,color: Colors.white,)),

                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 20,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, color: Colors.blue),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  _buildHighlightCard(
                    Icons.attach_money,
                    "EMI Amount",
                    "₹ ${_profileData['emi_amount'] ?? '0'}",
                  ),
                  const SizedBox(width: 16),
                  _buildHighlightCard(
                    Icons.calendar_month,
                    "Months",
                    "${_profileData['emi_months'] ?? 0}",
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    color: Colors.white.withOpacity(0.95),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Installments",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Divider(height: 24),
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: _refreshData,
                            child: ListView.separated(
                              itemCount: dues.length,
                              separatorBuilder: (_, __) => const Divider(),
                              itemBuilder: (context, index) {
                                final installment = dues[index];
                                final isPaid = installment['status'] == 1;
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: isPaid
                                        ? Colors.green.shade50
                                        : Colors.red.shade50,
                                    child: Icon(
                                      isPaid ? Icons.check_circle : Icons.schedule,
                                      color: isPaid ? Colors.green : Colors.redAccent,
                                    ),
                                  ),
                                  title: Text("EMI #${index + 1}"),
                                  subtitle: Text(
                                    "Due: ${installment['payment_date'] ?? ''}",
                                    style: TextStyle(
                                      color: isPaid ? Colors.green : Colors.black54,
                                    ),
                                  ),
                                  trailing: Text(
                                    isPaid
                                        ? "Paid"
                                        : "₹ ${installment['emi_amount'] ?? 0}",
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: isPaid ? Colors.green : Colors.red,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHighlightCard(IconData icon, String title, String value) {
    return Expanded(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.blue.withOpacity(0.1),
                child: Icon(icon, color: Colors.blue, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black54,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// class CustomerDashboardScreen extends StatefulWidget {
//   final Map<String, dynamic> profileData;
//
//   const CustomerDashboardScreen({super.key, required this.profileData});
//
//   @override
//   State<CustomerDashboardScreen> createState() =>
//       _CustomerDashboardScreenState();
// }
//
// class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
//   late Map<String, dynamic> _profileData;
//   bool _isLocked = false; // 🔒 Lock state
//
//   @override
//   void initState() {
//     super.initState();
//     _profileData = widget.profileData;
//   }
//
//   Future<void> _refreshData() async {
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
//             setState(() {
//               _profileData = data['data']['profile_data'];
//             });
//           }
//         }
//       }
//     } catch (e) {
//       print("Refresh error: $e");
//     }
//   }
//
//   void _enableLock() {
//     setState(() => _isLocked = true);
//     LockService.enableLock(); // optional if you still want kiosk-level lock
//   }
//
//   void _disableLock() {
//     setState(() => _isLocked = false);
//     LockService.disableLock();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: _isLocked ? _buildLockScreen() : _buildDashboard(),
//     );
//   }
//
//   /// 🔒 LOCK SCREEN UI
//   Widget _buildLockScreen() {
//     return Container(
//       width: double.infinity,
//       height: double.infinity,
//       color: Colors.black,
//       child: SafeArea(
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             /// Top Lock/Unlock buttons
//             Row(
//               children: [
//                 IconButton(
//                   onPressed: _enableLock,
//                   icon: const Icon(Icons.lock, color: Colors.white),
//                 ),
//                 IconButton(
//                   onPressed: _disableLock,
//                   icon: const Icon(Icons.lock_open, color: Colors.white),
//                 ),
//               ],
//             ),
//
//             const Spacer(),
//
//             /// Center message
//             Center(
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: const [
//                   Icon(Icons.lock, size: 80, color: Colors.white70),
//                   SizedBox(height: 20),
//                   Text(
//                     "Your device has been locked by the admin",
//                     textAlign: TextAlign.center,
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 20,
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//
//             const Spacer(),
//           ],
//         ),
//       ),
//     );
//   }
//
//   /// DASHBOARD UI
//   Widget _buildDashboard() {
//     final name = _profileData['name'] ?? "Customer";
//     final dues = _profileData['installment_dues'] ?? [];
//
//     return Container(
//       width: double.infinity,
//       height: double.infinity,
//       decoration: const BoxDecoration(
//         gradient: LinearGradient(
//           colors: [Color(0xFF0D47A1), Color(0xFF1976D2)],
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//         ),
//       ),
//       child: SafeArea(
//         child: Padding(
//           padding: const EdgeInsets.all(20),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               /// Header with Lock/Unlock buttons
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       const Text(
//                         "Welcome,",
//                         style: TextStyle(
//                           fontSize: 16,
//                           color: Colors.white70,
//                           fontWeight: FontWeight.w500,
//                         ),
//                       ),
//                       const SizedBox(height: 4),
//                       Row(
//                         children: [
//                           Text(
//                             name,
//                             style: const TextStyle(
//                               fontSize: 20,
//                               color: Colors.white,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                           IconButton(
//                             onPressed: _enableLock,
//                             icon: const Icon(Icons.lock, color: Colors.white),
//                           ),
//                           IconButton(
//                             onPressed: _disableLock,
//                             icon: const Icon(
//                               Icons.lock_open_outlined,
//                               color: Colors.white,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
//                   const CircleAvatar(
//                     radius: 24,
//                     backgroundColor: Colors.white,
//                     child: Icon(Icons.person, color: Colors.blue),
//                   ),
//                 ],
//               ),
//
//               const SizedBox(height: 24),
//
//               /// Highlight Cards
//               Row(
//                 children: [
//                   _buildHighlightCard(
//                     Icons.attach_money,
//                     "EMI Amount",
//                     "₹ ${_profileData['emi_amount'] ?? '0'}",
//                   ),
//                   const SizedBox(width: 16),
//                   _buildHighlightCard(
//                     Icons.calendar_month,
//                     "Months",
//                     "${_profileData['emi_months'] ?? 0}",
//                   ),
//                 ],
//               ),
//
//               const SizedBox(height: 20),
//
//               /// Installments Section
//               Expanded(
//                 child: ClipRRect(
//                   borderRadius: BorderRadius.circular(18),
//                   child: Container(
//                     color: Colors.white.withOpacity(0.95),
//                     padding: const EdgeInsets.all(16),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         const Text(
//                           "Installments",
//                           style: TextStyle(
//                             fontSize: 18,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                         const Divider(height: 24),
//                         Expanded(
//                           child: RefreshIndicator(
//                             onRefresh: _refreshData,
//                             child: ListView.separated(
//                               itemCount: dues.length,
//                               separatorBuilder: (_, __) => const Divider(),
//                               itemBuilder: (context, index) {
//                                 final installment = dues[index];
//                                 final isPaid =
//                                 installment['status'] == 1 ? true : false;
//
//                                 return ListTile(
//                                   leading: CircleAvatar(
//                                     backgroundColor: isPaid
//                                         ? Colors.green.shade50
//                                         : Colors.red.shade50,
//                                     child: Icon(
//                                       isPaid
//                                           ? Icons.check_circle
//                                           : Icons.schedule,
//                                       color: isPaid
//                                           ? Colors.green
//                                           : Colors.redAccent,
//                                     ),
//                                   ),
//                                   title: Text("EMI #${index + 1}"),
//                                   subtitle: Text(
//                                     "Due: ${installment['payment_date'] ?? ''}",
//                                     style: TextStyle(
//                                       color: isPaid
//                                           ? Colors.green
//                                           : Colors.black54,
//                                     ),
//                                   ),
//                                   trailing: Text(
//                                     isPaid
//                                         ? "Paid"
//                                         : "₹ ${installment['emi_amount'] ?? 0}",
//                                     style: TextStyle(
//                                       fontSize: 14,
//                                       fontWeight: FontWeight.bold,
//                                       color: isPaid
//                                           ? Colors.green
//                                           : Colors.red,
//                                     ),
//                                   ),
//                                 );
//                               },
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   /// Highlight Card Widget
//   Widget _buildHighlightCard(IconData icon, String title, String value) {
//     return Expanded(
//       child: ClipRRect(
//         borderRadius: BorderRadius.circular(20),
//         child: Container(
//           padding: const EdgeInsets.all(18),
//           decoration: BoxDecoration(
//             color: Colors.white.withOpacity(0.95),
//             borderRadius: BorderRadius.circular(20),
//             boxShadow: const [
//               BoxShadow(
//                 color: Colors.black26,
//                 blurRadius: 12,
//                 offset: Offset(0, 6),
//               ),
//             ],
//           ),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               CircleAvatar(
//                 radius: 24,
//                 backgroundColor: Colors.blue.withOpacity(0.1),
//                 child: Icon(icon, color: Colors.blue, size: 28),
//               ),
//               const SizedBox(height: 12),
//               Text(
//                 title,
//                 style: const TextStyle(
//                   fontSize: 14,
//                   color: Colors.black54,
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),
//               const SizedBox(height: 6),
//               Text(
//                 value,
//                 style: const TextStyle(
//                   fontSize: 18,
//                   color: Colors.black,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//

///old
// class CustomerDashboardScreen extends StatefulWidget {
//   final Map<String, dynamic> profileData;
//
//   const CustomerDashboardScreen({super.key, required this.profileData});
//
//   @override
//   State<CustomerDashboardScreen> createState() =>
//       _CustomerDashboardScreenState();
// }
//
// class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
//   late Map<String, dynamic> _profileData;
//
//   @override
//   void initState() {
//     super.initState();
//     _profileData = widget.profileData;
//   }
//
//   Future<void> _refreshData() async {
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
//             setState(() {
//               _profileData = data['data']['profile_data'];
//             });
//           }
//         }
//       }
//     } catch (e) {
//       print("Refresh error: $e");
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final name = _profileData['name'] ?? "Customer";
//     final dues = _profileData['installment_dues'] ?? [];
//
//     return Scaffold(
//       body: Container(
//         width: double.infinity,
//         height: double.infinity,
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             colors: [Color(0xFF0D47A1), Color(0xFF1976D2)],
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//           ),
//         ),
//         child: SafeArea(
//           child: Padding(
//             padding: const EdgeInsets.all(20),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 /// Header
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         const Text(
//                           "Welcome,",
//                           style: TextStyle(
//                             fontSize: 16,
//                             color: Colors.white70,
//                             fontWeight: FontWeight.w500,
//                           ),
//                         ),
//                         const SizedBox(height: 4),
//                         Row(
//                           children: [
//                             Text(
//                               name,
//                               style: const TextStyle(
//                                 fontSize: 20,
//                                 color: Colors.white,
//                                 fontWeight: FontWeight.bold,
//                               ),
//                             ),
//                             IconButton(
//                               onPressed: () async {
//                                 await LockService.enableLock();
//                               },
//                               icon: Icon(Icons.lock, color: Colors.white),
//                             ),
//                             IconButton(
//                               onPressed: () async {
//                                 await LockService.disableLock();
//                               },
//                               icon: Icon(
//                                 Icons.lock_open_outlined,
//                                 color: Colors.white,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                     const CircleAvatar(
//                       radius: 24,
//                       backgroundColor: Colors.white,
//                       child: Icon(Icons.person, color: Colors.blue),
//                     ),
//                   ],
//                 ),
//
//                 const SizedBox(height: 24),
//
//                 /// Highlight Cards
//                 Row(
//                   children: [
//                     _buildHighlightCard(
//                       Icons.attach_money,
//                       "EMI Amount",
//                       "₹ ${_profileData['emi_amount'] ?? '0'}",
//                     ),
//                     const SizedBox(width: 16),
//                     _buildHighlightCard(
//                       Icons.calendar_month,
//                       "Months",
//                       "${_profileData['emi_months'] ?? 0}",
//                     ),
//                   ],
//                 ),
//
//                 const SizedBox(height: 20),
//
//                 /// Installments Section
//                 Expanded(
//                   child: ClipRRect(
//                     borderRadius: BorderRadius.circular(18),
//                     child: Container(
//                       color: Colors.white.withOpacity(0.95),
//                       padding: const EdgeInsets.all(16),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           const Text(
//                             "Installments",
//                             style: TextStyle(
//                               fontSize: 18,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                           const Divider(height: 24),
//                           Expanded(
//                             child: RefreshIndicator(
//                               onRefresh: _refreshData,
//                               child: ListView.separated(
//                                 itemCount: dues.length,
//                                 separatorBuilder: (_, __) => const Divider(),
//                                 itemBuilder: (context, index) {
//                                   final installment = dues[index];
//                                   final isPaid =
//                                       installment['status'] == 1 ? true : false;
//
//                                   return ListTile(
//                                     leading: CircleAvatar(
//                                       backgroundColor:
//                                           isPaid
//                                               ? Colors.green.shade50
//                                               : Colors.red.shade50,
//                                       child: Icon(
//                                         isPaid
//                                             ? Icons.check_circle
//                                             : Icons.schedule,
//                                         color:
//                                             isPaid
//                                                 ? Colors.green
//                                                 : Colors.redAccent,
//                                       ),
//                                     ),
//                                     title: Text("EMI #${index + 1}"),
//                                     subtitle: Text(
//                                       "Due: ${installment['payment_date'] ?? ''}",
//                                       style: TextStyle(
//                                         color:
//                                             isPaid
//                                                 ? Colors.green
//                                                 : Colors.black54,
//                                       ),
//                                     ),
//                                     trailing: Text(
//                                       isPaid
//                                           ? "Paid"
//                                           : "₹ ${installment['emi_amount'] ?? 0}",
//                                       style: TextStyle(
//                                         fontSize: 14,
//                                         fontWeight: FontWeight.bold,
//                                         color:
//                                             isPaid ? Colors.green : Colors.red,
//                                       ),
//                                     ),
//                                   );
//                                 },
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   /// Highlight Card Widget
//   Widget _buildHighlightCard(IconData icon, String title, String value) {
//     return Expanded(
//       child: ClipRRect(
//         borderRadius: BorderRadius.circular(20),
//         child: Container(
//           padding: const EdgeInsets.all(18),
//           decoration: BoxDecoration(
//             color: Colors.white.withOpacity(0.95),
//             borderRadius: BorderRadius.circular(20),
//             boxShadow: const [
//               BoxShadow(
//                 color: Colors.black26,
//                 blurRadius: 12,
//                 offset: Offset(0, 6),
//               ),
//             ],
//           ),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               CircleAvatar(
//                 radius: 24,
//                 backgroundColor: Colors.blue.withOpacity(0.1),
//                 child: Icon(icon, color: Colors.blue, size: 28),
//               ),
//               const SizedBox(height: 12),
//               Text(
//                 title,
//                 style: const TextStyle(
//                   fontSize: 14,
//                   color: Colors.black54,
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),
//               const SizedBox(height: 6),
//               Text(
//                 value,
//                 style: const TextStyle(
//                   fontSize: 18,
//                   color: Colors.black,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }


//
// /// ----------------------
// /// Product Key Screen
// /// ----------------------
//
// class ProductKeyScreen extends StatefulWidget {
//   static const route = "/product-key";
//
//   const ProductKeyScreen({super.key});
//
//   @override
//   State<ProductKeyScreen> createState() => _ProductKeyScreenState();
// }
//
// class _ProductKeyScreenState extends State<ProductKeyScreen> {
//   final TextEditingController _keyController = TextEditingController();
//   bool _loading = false;
//   String? _error;
//
//   Future<void> _submitKey() async {
//     final productKey = _keyController.text.trim();
//     if (productKey.isEmpty) {
//       setState(() => _error = "Please enter a product key");
//       return;
//     }
//
//     setState(() {
//       _loading = true;
//       _error = null;
//     });
//
//     String? token =
//     await FirebaseMessaging.instance.getToken();
//     print('fcmtoken');
//     print(token);
//
//     try {
//       final response = await http.post(
//         Uri.parse(ApiConstants.getCustomerProfile),
//         headers: {"Content-Type": "application/json"},
//         body: jsonEncode({
//           "product_key": productKey,
//           "deviceId": token,
//         }),
//       );
//
//       if (response.statusCode == 200) {
//         final data = jsonDecode(response.body);
//         final prefs = await SharedPreferences.getInstance();
//         await prefs.setString("product_key", productKey); // store locally ✅
//
//         if (data['status'] == "success") {
//           await LockService.disableLock();
//           Navigator.pushReplacement(
//             context,
//             MaterialPageRoute(
//               builder:
//                   (_) => CustomerDashboardScreen(
//                     profileData: data['data']['profile_data'],
//                   ),
//             ),
//           );
//         } else {
//           setState(() => _error = "Invalid product key");
//         }
//       } else {
//         setState(() => _error = "Server error: ${response.statusCode}");
//       }
//     } catch (e) {
//       print('Error $e');
//       setState(() => _error = "Error: $e");
//     }
//
//     setState(() => _loading = false);
//   }
//
//
//
//   @override
//   void initState() {
//     super.initState();
//     _configureFCM();
//     // _decideInitialWidget();
//   }
//
//   void _configureFCM() async {
//     FirebaseMessaging messaging = FirebaseMessaging.instance;
//     final token = await messaging.getToken();
//     print("🔑 FCM Token: $token");
//
//     // FirebaseMessaging.onMessage.listen((message) {
//     //   print("📩 Foreground message: $message");
//     //   _showNotification(message);
//     //   _handleLockAction(message);
//     // });
//
//     // FirebaseMessaging.onMessageOpenedApp.listen((message) {
//     //   print("📩 onMessageOpenedApp: $message");
//     //   _showNotification(message);
//     //   _handleLockAction(message);
//     // });
//   }
//   // @override
//   // void initState() {
//   //   super.initState();
//   //   Future.delayed(Duration(milliseconds: 100), () async {
//   //     await LockService.enableLock();
//   //   });
//   // }
//
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Container(
//         width: double.infinity,
//         height: double.infinity,
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             colors: [Color(0xFF0D47A1), Color(0xFF1976D2)],
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//           ),
//         ),
//         child: SafeArea(
//           child: Center(
//             child: SingleChildScrollView(
//               padding: const EdgeInsets.all(24),
//               child: ClipRRect(
//                 borderRadius: BorderRadius.circular(25),
//                 child: BackdropFilter(
//                   filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
//                   child: Container(
//                     padding: const EdgeInsets.all(28),
//                     decoration: BoxDecoration(
//                       color: Colors.white.withOpacity(0.15),
//                       borderRadius: BorderRadius.circular(25),
//                       border: Border.all(
//                         color: Colors.white.withOpacity(0.3),
//                         width: 1.5,
//                       ),
//                     ),
//                     child: Column(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Container(
//                           padding: const EdgeInsets.all(20),
//                           decoration: BoxDecoration(
//                             shape: BoxShape.circle,
//                             gradient: const LinearGradient(
//                               colors: [Color(0xFF42A5F5), Color(0xFF0D47A1)],
//                             ),
//                             boxShadow: [
//                               BoxShadow(
//                                 color: Colors.blue.withOpacity(0.5),
//                                 blurRadius: 20,
//                                 spreadRadius: 2,
//                               ),
//                             ],
//                           ),
//                           child: const Icon(
//                             Icons.vpn_key,
//                             size: 50,
//                             color: Colors.white,
//                           ),
//                         ),
//                         const SizedBox(height: 25),
//                         const Text(
//                           "Enter Product Key",
//                           style: TextStyle(
//                             fontSize: 24,
//                             fontWeight: FontWeight.bold,
//                             color: Colors.white,
//                           ),
//                         ),
//                         const SizedBox(height: 25),
//                         TextField(
//                           controller: _keyController,
//                           style: const TextStyle(color: Colors.white),
//                           decoration: InputDecoration(
//                             hintText: "Enter your product key",
//                             hintStyle: TextStyle(color: Colors.white70),
//                             errorText: _error,
//                             filled: true,
//                             fillColor: Colors.white.withOpacity(0.1),
//                             prefixIcon: const Icon(
//                               Icons.key,
//                               color: Colors.white70,
//                             ),
//                             border: OutlineInputBorder(
//                               borderRadius: BorderRadius.circular(15),
//                               borderSide: BorderSide.none,
//                             ),
//                           ),
//                         ),
//                         const SizedBox(height: 25),
//                         GestureDetector(
//                           onTap: _loading ? null : _submitKey,
//                           child: AnimatedContainer(
//                             duration: const Duration(milliseconds: 300),
//                             width: double.infinity,
//                             padding: const EdgeInsets.symmetric(vertical: 16),
//                             decoration: BoxDecoration(
//                               gradient: const LinearGradient(
//                                 colors: [Color(0xFF42A5F5), Color(0xFF0D47A1)],
//                               ),
//                               borderRadius: BorderRadius.circular(15),
//                               boxShadow: [
//                                 BoxShadow(
//                                   color: Colors.black26,
//                                   blurRadius: 10,
//                                   offset: Offset(0, 4),
//                                 ),
//                               ],
//                             ),
//                             child: Center(
//                               child:
//                                   _loading
//                                       ? const SizedBox(
//                                         height: 22,
//                                         width: 22,
//                                         child: CircularProgressIndicator(
//                                           color: Colors.white,
//                                           strokeWidth: 2.5,
//                                         ),
//                                       )
//                                       : const Text(
//                                         "Continue",
//                                         style: TextStyle(
//                                           color: Colors.white,
//                                           fontSize: 18,
//                                           fontWeight: FontWeight.bold,
//                                         ),
//                                       ),
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }