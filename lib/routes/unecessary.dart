// import 'package:flutter/material.dart';
// // void main() async {
// //   WidgetsFlutterBinding.ensureInitialized();
// //   await Firebase.initializeApp();
// //  await LockService.disableLock();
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
// //       home: _isLocked ? const LockScreen() : ProductKeyScreen(),
// //     );
// //   }
// //
// // }
//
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
// //   late Widget _homeWidget;
// //
// //   @override
// //   void initState() {
// //     super.initState();
// //     _configureFCM();
// //     _decideInitialWidget();
// //
// //   }
// //   //
// //   //
// //   // Future<void> _checkLockOnStart() async {
// //   //   final prefs = await SharedPreferences.getInstance();
// //   //   final isLocked = prefs.getBool('isLocked') ?? false;
// //   //   if (isLocked) {
// //   //     Navigator.pushReplacement(
// //   //       context,
// //   //       MaterialPageRoute(builder: (_) => LockScreen()),
// //   //     );
// //   //   }
// //   // }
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
// //   /// Show local notification when app is in foreground
// //   Future<void> _showNotification(RemoteMessage message) async {
// //     final notification = message.notification;
// //     if (notification == null) return;
// //
// //     const AndroidNotificationDetails androidDetails =
// //         AndroidNotificationDetails(
// //           'high_importance_channel', // channel id
// //           'High Importance Notifications', // channel name
// //           importance: Importance.max,
// //           priority: Priority.high,
// //           playSound: true,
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
// //   bool _isLocked = false;
// //
// //   void _handleLockAction(RemoteMessage message) {
// //     final body = message.notification?.body ?? "";
// //     if (body == "Device Locked for unpaid due amount") {
// //       print("🔒 Locking device...");
// //       // TODO: implement lock screen or restrictions
// //       // DeviceLockHelper.lock();
// //       _enableLock();
// //      // _checkLockOnStart();
// //     } else if (body == "Device Unlocked") {
// //       print("🔓 Unlocking device...");
// //       // TODO: implement unlock logic
// //       //DeviceLockHelper.unlock();
// //       _disableLock();
// //     }
// //   }
// //
// //   Future<void> sendPushNotification(
// //       String deviceToken, String title, String body, String screen) async
// //   {
// //     try {
// //       final serviceAccountKey = await rootBundle.loadString('images/service-account.json');
// //       final credentials = ServiceAccountCredentials.fromJson(serviceAccountKey);
// //       final authClient = await clientViaServiceAccount(
// //           credentials, ['https://www.googleapis.com/auth/firebase.messaging']);
// //
// //       final message = {
// //         "message": {
// //           "notification": {"title": title, "body": body},
// //           "data": {"action": screen},
// //           "token": deviceToken,
// //           "android": {
// //             "notification": {"click_action": "FLUTTER_NOTIFICATION_CLICK"}
// //           }
// //         }
// //       };
// //
// //       final response = await authClient.post(
// //         Uri.parse('https://fcm.googleapis.com/v1/projects/auditing-52ff0/messages:send'),
// //         headers: {'Content-Type': 'application/json'},
// //         body: jsonEncode(message),
// //       );
// //
// //       print(response.statusCode == 200
// //           ? '✅ Notification Sent: ${response.body}'
// //           : '❌ Notification Failed: ${response.body}');
// //       authClient.close();
// //     } catch (e) {
// //       print('❌ Send error: $e');
// //     }
// //   }
// //
// //   Future<void> _disableLock() async {
// //     final prefs = await SharedPreferences.getInstance();
// //     await prefs.setBool('isLocked', false);
// //     await FlutterForegroundTask.saveData(key: 'isLocked', value: false);
// //     setState(() => _isLocked = false);
// //
// //     try {
// //       await platform.invokeMethod('stopLockTask');
// //     } catch (e) {
// //       debugPrint("stopLockTask error: $e");
// //     }
// //   }
// //
// //
// //   Future<void> _enableLock() async {
// //     final prefs = await SharedPreferences.getInstance();
// //     await prefs.setBool('isLocked', true);
// //     await FlutterForegroundTask.saveData(key: 'isLocked', value: true);
// //     setState(() => _isLocked = true);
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
// //   void _decideInitialWidget() {
// //     if (widget.initialRole == 'admin') {
// //       _homeWidget = const AdminScreen();
// //     } else if (widget.initialRole == 'user') {
// //       _homeWidget = const UserScanScreen();
// //     } else {
// //       _homeWidget = const RoleSelectionScreen();
// //     }
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return MaterialApp(
// //       title: 'Parent Control App',
// //       theme: ThemeData(primarySwatch: Colors.indigo),
// //       home: _isLocked ? const LockScreen() : ProductKeyScreen(),
// //     );
// //   }
// //
// //
// //   late Map<String, dynamic> _profileData;
// //
// //   Future<void> _refreshData() async {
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
// //
// //   Widget _buildDashboard() {
// //     final name = _profileData['name'] ?? "Customer";
// //     final dues = _profileData['installment_dues'] ?? [];
// //
// //     return Container(
// //       width: double.infinity,
// //       height: double.infinity,
// //       decoration: const BoxDecoration(
// //         gradient: LinearGradient(
// //           colors: [Color(0xFF0D47A1), Color(0xFF1976D2)],
// //           begin: Alignment.topLeft,
// //           end: Alignment.bottomRight,
// //         ),
// //       ),
// //       child: SafeArea(
// //         child: Padding(
// //           padding: const EdgeInsets.all(20),
// //           child: Column(
// //             crossAxisAlignment: CrossAxisAlignment.start,
// //             children: [
// //               Row(
// //                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //                 children: [
// //                   Column(
// //                     crossAxisAlignment: CrossAxisAlignment.start,
// //                     children: [
// //                       const Text(
// //                         "Welcome,",
// //                         style: TextStyle(
// //                           fontSize: 16,
// //                           color: Colors.white70,
// //                           fontWeight: FontWeight.w500,
// //                         ),
// //                       ),
// //                       IconButton(onPressed: (){
// //                         sendPushNotification
// //                           ('fsaSGL6zTaigbrqs4BCdtC:APA91bGlsr_WmLHbebrb6dfelvJsl_A6ajZP2RLHT3LP49792_5e0Y_LGLdOHRoomqmTKtHxAhN_N9Cp0Lv7cnLJI4T0B2bJS2TXlaatbI1Ljx2aj09DTgE','Retail Shop Application','Device Locked for unpaid due amount','/');
// //                       }, icon: Icon(Icons.abc,color: Colors.white,)),
// //
// //                       const SizedBox(height: 4),
// //                       Row(
// //                         children: [
// //                           Text(
// //                             name,
// //                             style: const TextStyle(
// //                               fontSize: 20,
// //                               color: Colors.white,
// //                               fontWeight: FontWeight.bold,
// //                             ),
// //                           ),
// //                           IconButton(
// //                             onPressed: _enableLock,
// //                             icon: const Icon(Icons.lock, color: Colors.white),
// //                           ),
// //                           IconButton(
// //                             onPressed: _disableLock,
// //                             icon: const Icon(Icons.lock_open_outlined, color: Colors.white),
// //                           ),
// //                         ],
// //                       ),
// //                     ],
// //                   ),
// //                   const CircleAvatar(
// //                     radius: 24,
// //                     backgroundColor: Colors.white,
// //                     child: Icon(Icons.person, color: Colors.blue),
// //                   ),
// //                 ],
// //               ),
// //               const SizedBox(height: 24),
// //               Row(
// //                 children: [
// //                   _buildHighlightCard(
// //                     Icons.attach_money,
// //                     "EMI Amount",
// //                     "₹ ${_profileData['emi_amount'] ?? '0'}",
// //                   ),
// //                   const SizedBox(width: 16),
// //                   _buildHighlightCard(
// //                     Icons.calendar_month,
// //                     "Months",
// //                     "${_profileData['emi_months'] ?? 0}",
// //                   ),
// //                 ],
// //               ),
// //               const SizedBox(height: 20),
// //               Expanded(
// //                 child: ClipRRect(
// //                   borderRadius: BorderRadius.circular(18),
// //                   child: Container(
// //                     color: Colors.white.withOpacity(0.95),
// //                     padding: const EdgeInsets.all(16),
// //                     child: Column(
// //                       crossAxisAlignment: CrossAxisAlignment.start,
// //                       children: [
// //                         const Text(
// //                           "Installments",
// //                           style: TextStyle(
// //                             fontSize: 18,
// //                             fontWeight: FontWeight.bold,
// //                           ),
// //                         ),
// //                         const Divider(height: 24),
// //                         Expanded(
// //                           child: RefreshIndicator(
// //                             onRefresh: _refreshData,
// //                             child: ListView.separated(
// //                               itemCount: dues.length,
// //                               separatorBuilder: (_, __) => const Divider(),
// //                               itemBuilder: (context, index) {
// //                                 final installment = dues[index];
// //                                 final isPaid = installment['status'] == 1;
// //                                 return ListTile(
// //                                   leading: CircleAvatar(
// //                                     backgroundColor: isPaid
// //                                         ? Colors.green.shade50
// //                                         : Colors.red.shade50,
// //                                     child: Icon(
// //                                       isPaid ? Icons.check_circle : Icons.schedule,
// //                                       color: isPaid ? Colors.green : Colors.redAccent,
// //                                     ),
// //                                   ),
// //                                   title: Text("EMI #${index + 1}"),
// //                                   subtitle: Text(
// //                                     "Due: ${installment['payment_date'] ?? ''}",
// //                                     style: TextStyle(
// //                                       color: isPaid ? Colors.green : Colors.black54,
// //                                     ),
// //                                   ),
// //                                   trailing: Text(
// //                                     isPaid
// //                                         ? "Paid"
// //                                         : "₹ ${installment['emi_amount'] ?? 0}",
// //                                     style: TextStyle(
// //                                       fontSize: 14,
// //                                       fontWeight: FontWeight.bold,
// //                                       color: isPaid ? Colors.green : Colors.red,
// //                                     ),
// //                                   ),
// //                                 );
// //                               },
// //                             ),
// //                           ),
// //                         ),
// //                       ],
// //                     ),
// //                   ),
// //                 ),
// //               ),
// //             ],
// //           ),
// //         ),
// //       ),
// //     );
// //   }
// //
// //   Widget _buildHighlightCard(IconData icon, String title, String value) {
// //     return Expanded(
// //       child: ClipRRect(
// //         borderRadius: BorderRadius.circular(20),
// //         child: Container(
// //           padding: const EdgeInsets.all(18),
// //           decoration: BoxDecoration(
// //             color: Colors.white.withOpacity(0.95),
// //             borderRadius: BorderRadius.circular(20),
// //             boxShadow: const [
// //               BoxShadow(
// //                 color: Colors.black26,
// //                 blurRadius: 12,
// //                 offset: Offset(0, 6),
// //               ),
// //             ],
// //           ),
// //           child: Column(
// //             crossAxisAlignment: CrossAxisAlignment.start,
// //             children: [
// //               CircleAvatar(
// //                 radius: 24,
// //                 backgroundColor: Colors.blue.withOpacity(0.1),
// //                 child: Icon(icon, color: Colors.blue, size: 28),
// //               ),
// //               const SizedBox(height: 12),
// //               Text(
// //                 title,
// //                 style: const TextStyle(
// //                   fontSize: 14,
// //                   color: Colors.black54,
// //                   fontWeight: FontWeight.w500,
// //                 ),
// //               ),
// //               const SizedBox(height: 6),
// //               Text(
// //                 value,
// //                 style: const TextStyle(
// //                   fontSize: 18,
// //                   color: Colors.black,
// //                   fontWeight: FontWeight.bold,
// //                 ),
// //               ),
// //             ],
// //           ),
// //         ),
// //       ),
// //     );
// //   }
// //
// //   Widget _buildLockScreen() {
// //     return Container(
// //       width: double.infinity,
// //       height: double.infinity,
// //       color: Colors.black,
// //       child: SafeArea(
// //         child: Column(
// //           crossAxisAlignment: CrossAxisAlignment.start,
// //           children: [
// //             Row(
// //               children: [
// //                 IconButton(
// //                   onPressed: _enableLock,
// //                   icon: const Icon(Icons.lock, color: Colors.white),
// //                 ),
// //                 IconButton(
// //                   onPressed: _disableLock,
// //                   icon: const Icon(Icons.lock_open, color: Colors.white),
// //                 ),
// //               ],
// //             ),
// //             const Spacer(),
// //             Center(
// //               child: Column(
// //                 mainAxisSize: MainAxisSize.min,
// //                 children: const [
// //                   Icon(Icons.lock, size: 80, color: Colors.white70),
// //                   SizedBox(height: 20),
// //                   Text(
// //                     "Your device has been locked by the admin",
// //                     textAlign: TextAlign.center,
// //                     style: TextStyle(
// //                       color: Colors.white,
// //                       fontSize: 20,
// //                       fontWeight: FontWeight.bold,
// //                     ),
// //                   ),
// //                 ],
// //               ),
// //             ),
// //             const Spacer(),
// //           ],
// //         ),
// //       ),
// //     );
// //   }
// //
// // }
//
// //
// // void main() async {
// //   WidgetsFlutterBinding.ensureInitialized();
// //   await Firebase.initializeApp();
// //   await _initLocalNotifications();// 🔐 REQUIRED for FirebaseMessaging
// //   runApp(MyApp());
// // }
// /// Local notifications instance (global)
// // final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
// // FlutterLocalNotificationsPlugin();
// //
// // Future<void> _initLocalNotifications() async {
// //   const AndroidInitializationSettings androidInit =
// //   AndroidInitializationSettings('@mipmap/ic_launcher');
// //
// //   const InitializationSettings initSettings =
// //   InitializationSettings(android: androidInit);
// //
// //   await flutterLocalNotificationsPlugin.initialize(initSettings);
// // }
// // // void main()=> runApp(MaterialApp(home: MyApp(),));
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
// //   late Widget _homeWidget;
// //
// //   @override
// //   void initState() {
// //     super.initState();
// //
// //     _configureFCM();
// //     _decideInitialWidget();
// //   }
// //
// //   void _configureFCM() async {
// //     FirebaseMessaging messaging = FirebaseMessaging.instance;
// //     final token = await messaging.getToken();
// //     print("🔑 FCM Token: $token");
// //
// //     FirebaseMessaging.onMessage.listen((message) {
// //       _showNotification(message);
// //       _handleLockAction(message);
// //     });
// //
// //     FirebaseMessaging.onMessageOpenedApp.listen((message) {
// //       _showNotification(message);
// //       _handleLockAction(message);
// //     });
// //   }
// //
// //   void _decideInitialWidget() {
// //     if (widget.initialRole == 'admin') {
// //       _homeWidget = const AdminScreen();
// //     } else if (widget.initialRole == 'user') {
// //       _homeWidget = const UserScanScreen();
// //     } else {
// //       _homeWidget = const RoleSelectionScreen();
// //     }
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return MaterialApp(
// //       title: 'Parent Control App',
// //       theme: ThemeData(primarySwatch: Colors.indigo),
// //       home: _homeWidget,
// //     );
// //   }
// // }
//
// class RoleSelectionScreen extends StatelessWidget {
//   const RoleSelectionScreen({super.key});
//
//   Future<void> _selectRole(BuildContext context, String role) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setString('user_role', role);
//
//     if (role == 'admin') {
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(builder: (_) => const AdminScreen()),
//       );
//     } else {
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(builder: (_) => const UserScanScreen()),
//       );
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("Select Role")),
//       body: Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             ElevatedButton(
//               onPressed: () => _selectRole(context, 'admin'),
//               child: const Text("I'm Admin"),
//             ),
//             const SizedBox(height: 20),
//             ElevatedButton(
//               onPressed: () => _selectRole(context, 'user'),
//               child: const Text("I'm User"),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class UserScanScreen extends StatefulWidget {
//   const UserScanScreen({super.key});
//
//   @override
//   State<UserScanScreen> createState() => _UserScanScreenState();
// }
//
// class _UserScanScreenState extends State<UserScanScreen> {
//   final _deviceCodeController = TextEditingController();
//   final _db = FirebaseDatabase.instance.ref();
//   String _lockStatus = 'Unknown';
//   String? _connectedCode;
//   String? _fcmToken;
//
//   @override
//   void initState() {
//     super.initState();
//     _initFCM();
//     _loadConnectedCode();
//   }
//
//   Future<void> _initFCM() async {
//     FirebaseMessaging messaging = FirebaseMessaging.instance;
//     _fcmToken = await messaging.getToken();
//     print("📲 FCM Token: $_fcmToken");
//   }
//
//   Future<void> _loadConnectedCode() async {
//     final prefs = await SharedPreferences.getInstance();
//     final savedCode = prefs.getString('connected_code');
//     if (savedCode != null) {
//       setState(() => _connectedCode = savedCode);
//       _listenToLockStatus(savedCode);
//     }
//   }
//
//   Future<void> sendPushNotification(
//       String deviceToken,
//       String title,
//       String body,
//       String screen,
//       ) async {
//     try {
//       final serviceAccountKey = await rootBundle.loadString(
//         'images/service-account.json',
//       );
//       final credentials = ServiceAccountCredentials.fromJson(serviceAccountKey);
//       final authClient = await clientViaServiceAccount(credentials, [
//         'https://www.googleapis.com/auth/firebase.messaging',
//       ]);
//
//       final message = {
//         "message": {
//           "notification": {"title": title, "body": body},
//           "token": deviceToken,
//           "android": {
//             "notification": {"click_action": "FLUTTER_NOTIFICATION_CLICK"},
//           },
//         },
//       };
//
//       final response = await authClient.post(
//         Uri.parse(
//           'https://fcm.googleapis.com/v1/projects/auditing-52ff0/messages:send',
//         ),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode(message),
//       );
//
//       print(
//         response.statusCode == 200
//             ? '✅ Notification Sent: ${response.body}'
//             : '❌ Notification Failed: ${response.body}',
//       );
//       authClient.close();
//     } catch (e) {
//       print('❌ Send error: $e');
//     }
//   }
//
//   Future<void> _connectToDevice() async {
//     final code = _deviceCodeController.text.trim().toUpperCase();
//
//     if (_connectedCode != null) {
//       _showMsg('This device is already connected to $_connectedCode');
//       return;
//     }
//
//     final deviceRef = _db.child('devices/$code');
//     final snapshot = await deviceRef.get();
//
//     if (snapshot.exists) {
//       final deviceData = snapshot.value as Map;
//
//       if (deviceData['user_connected'] == true) {
//         _showMsg('This code is already used on another device.');
//         return;
//       }
//
//       // Update user info along with FCM token
//       await deviceRef.update({
//         'user_connected': true,
//         'role': 'user',
//         'fcm_token': _fcmToken ?? '',
//       });
//
//       // Save locally
//       final prefs = await SharedPreferences.getInstance();
//       await prefs.setString('connected_code', code);
//       await prefs.setString('user_role', 'user');
//
//       setState(() => _connectedCode = code);
//       _listenToLockStatus(code);
//
//       _showMsg('Connected to device $code');
//     } else {
//       _showMsg('Invalid device code');
//     }
//   }
//
//   void _listenToLockStatus(String code) {
//     _db.child('devices/$code/status').onValue.listen((event) {
//       final status = event.snapshot.value.toString();
//       setState(() {
//         _lockStatus = status;
//       });
//     });
//   }
//
//   void _showMsg(String msg) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final isLocked = _lockStatus.toLowerCase() == 'locked';
//
//     return Scaffold(
//       body:
//       isLocked
//           ? Container(
//         color: Colors.black,
//         width: double.infinity,
//         height: double.infinity,
//         child: const Center(
//           child: Padding(
//             padding: EdgeInsets.all(24),
//             child: Text(
//               '🔒 Your device is locked by the admin.\n\n'
//                   'Please contact the phone owner.\n\n'
//                   'Switching off or resetting is disabled.\n\n'
//                   'You must continue EMI payments.',
//               style: TextStyle(
//                 color: Colors.white,
//                 fontSize: 20,
//                 fontWeight: FontWeight.bold,
//               ),
//               textAlign: TextAlign.center,
//             ),
//           ),
//         ),
//       )
//           : Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           children: [
//             if (_connectedCode == null) ...[
//               TextField(
//                 controller: _deviceCodeController,
//                 decoration: const InputDecoration(
//                   labelText: 'Enter Device Code',
//                 ),
//               ),
//               const SizedBox(height: 20),
//               ElevatedButton(
//                 onPressed: _connectToDevice,
//                 child: const Text('Connect'),
//               ),
//             ] else ...[
//               Text(
//                 'Already connected to: $_connectedCode',
//                 style: const TextStyle(fontSize: 18),
//               ),
//               const SizedBox(height: 30),
//               Text(
//                 'Lock Status: $_lockStatus',
//                 style: const TextStyle(fontSize: 24),
//               ),
//               IconButton(
//                 onPressed: () async {
//                   String status = 'locked';
//                   await sendPushNotification(
//                     'dli5qJjTSHSxvp4lU2Poz_:APA91bF9UcQlUYw82nRR4OPj0Yw8J5nvdfhnKjb76B-DExGlI4Te2lo4yDVQ0jdWLtyyqIiXO-RXl1YpsQWx50Y2Jg1ei70TLy6ku-zNrgROJGF6JfpZXu0',
//                     status == 'locked'
//                         ? 'Retail Shop Application'
//                         : 'Retail Shop Application',
//                     status == 'locked'
//                         ? 'Device Locked for unpaid due amount'
//                         : 'Device Locked for unpaid due amount',
//                     status == 'locked' ? 'lock' : 'unlock',
//                   );
//                 },
//                 icon: Icon(Icons.abc),
//               ),
//             ],
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// ///uninstalling by notification check possibility
// ///
// // import 'package:firebase_core/firebase_core.dart';
// // import 'package:firebase_messaging/firebase_messaging.dart';
// // import 'package:flutter/material.dart';
// // import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// // import 'package:security_app/features/auth/login_screen.dart';
// // import 'package:shared_preferences/shared_preferences.dart';
// // import 'core/services/lock.dart';
// // import 'features/dealer_dashboard/dashboard_screen.dart';
// // import 'package:shared_preferences/shared_preferences.dart';
// // import 'package:jwt_decoder/jwt_decoder.dart';
// //
// // final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
// //     FlutterLocalNotificationsPlugin();
// //
// // /// Background FCM handler
//
// //
// // ///  Show local notification
// // Future<void> _showNotification(RemoteMessage message) async {
// //   const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
// //     'lock_channel_id',
// //     'Device Lock Notifications',
// //     channelDescription: 'Shows lock/unlock events from admin',
// //     importance: Importance.max,
// //     priority: Priority.high,
// //     ticker: 'ticker',
// //   );
// //
// //   const NotificationDetails platformDetails = NotificationDetails(
// //     android: androidDetails,
// //   );
// //
// //   await flutterLocalNotificationsPlugin.show(
// //     0,
// //     'Device Management',
// //     'Admin requested: ${message.data['action']}',
// //     platformDetails,
// //   );
// // }