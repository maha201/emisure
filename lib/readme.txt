import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'features/dealer_dashboard/admin_screen.dart';
import 'user_scan_screen.dart';


class MyApp extends StatefulWidget {
  final String? initialRole;

  const MyApp({super.key, this.initialRole});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late Widget _homeWidget;

  @override
  void initState() {
    super.initState();
    _configureFCM();
    _decideInitialWidget();
  }

  void _configureFCM() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    final token = await messaging.getToken();
    print("🔑 FCM Token: $token");

    FirebaseMessaging.onMessage.listen((message) {
      _showNotification(message);
      _handleLockAction(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _showNotification(message);
      _handleLockAction(message);
    });
  }

  void _decideInitialWidget() {
    if (widget.initialRole == 'admin') {
      _homeWidget = const AdminScreen();
    } else if (widget.initialRole == 'user') {
      _homeWidget = const UserScanScreen();
    } else {
      _homeWidget = const RoleSelectionScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Parent Control App',
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: _homeWidget,
    );
  }
}

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  Future<void> _selectRole(BuildContext context, String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_role', role);

    if (role == 'admin') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminScreen()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const UserScanScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Select Role")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () => _selectRole(context, 'admin'),
              child: const Text("I'm Admin"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _selectRole(context, 'user'),
              child: const Text("I'm User"),
            ),
          ],
        ),
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class UserScanScreen extends StatefulWidget {
  const UserScanScreen({super.key});

  @override
  State<UserScanScreen> createState() => _UserScanScreenState();
}

class _UserScanScreenState extends State<UserScanScreen> {
  final _deviceCodeController = TextEditingController();
  final _db = FirebaseDatabase.instance.ref();
  String _lockStatus = 'Unknown';
  String? _connectedCode;
  String? _fcmToken;

  @override
  void initState() {
    super.initState();
    _initFCM();
    _loadConnectedCode();
  }

  Future<void> _initFCM() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    _fcmToken = await messaging.getToken();
    print("📲 FCM Token: $_fcmToken");
  }

  Future<void> _loadConnectedCode() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString('connected_code');
    if (savedCode != null) {
      setState(() => _connectedCode = savedCode);
      _listenToLockStatus(savedCode);
    }
  }

  Future<void> _connectToDevice() async {
    final code = _deviceCodeController.text.trim().toUpperCase();

    if (_connectedCode != null) {
      _showMsg('This device is already connected to $_connectedCode');
      return;
    }

    final deviceRef = _db.child('devices/$code');
    final snapshot = await deviceRef.get();

    if (snapshot.exists) {
      final deviceData = snapshot.value as Map;

      if (deviceData['user_connected'] == true) {
        _showMsg('This code is already used on another device.');
        return;
      }

      // Update user info along with FCM token
      await deviceRef.update({
        'user_connected': true,
        'role': 'user',
        'fcm_token': _fcmToken ?? '',
      });

      // Save locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('connected_code', code);
      await prefs.setString('user_role', 'user');

      setState(() => _connectedCode = code);
      _listenToLockStatus(code);

      _showMsg('Connected to device $code');
    } else {
      _showMsg('Invalid device code');
    }
  }

  void _listenToLockStatus(String code) {
    _db.child('devices/$code/status').onValue.listen((event) {
      final status = event.snapshot.value.toString();
      setState(() {
        _lockStatus = status;
      });
    });
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  @override
  Widget build(BuildContext context) {
    final isLocked = _lockStatus.toLowerCase() == 'locked';

    return Scaffold(
      body: isLocked
          ? Container(
        color: Colors.black,
        width: double.infinity,
        height: double.infinity,
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              '🔒 Your device is locked by the admin.\n\n'
                  'Please contact the phone owner.\n\n'
                  'Switching off or resetting is disabled.\n\n'
                  'You must continue EMI payments.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      )
          : Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            if (_connectedCode == null) ...[
              TextField(
                controller: _deviceCodeController,
                decoration: const InputDecoration(labelText: 'Enter Device Code'),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _connectToDevice,
                child: const Text('Connect'),
              ),
            ] else ...[
              Text(
                'Already connected to: $_connectedCode',
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 30),
              Text(
                'Lock Status: $_lockStatus',
                style: const TextStyle(fontSize: 24),
              ),
            ],
          ],
        ),
      ),
    );
  }

}

///uninstalling by notification check possibility
///