import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:googleapis_auth/auth.dart';
import 'package:googleapis_auth/auth_io.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _db = FirebaseDatabase.instance.ref();
  String? _generatedCode;
  List<Map<String, dynamic>> _userDevices = [];

  @override
  void initState() {
    super.initState();
    _fetchUserDevices();
  }

  String _generateRandomCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rand = Random();
    return List.generate(6, (index) => chars[rand.nextInt(chars.length)]).join();
  }

  Future<void> _createNewDevice() async {
    final code = _generateRandomCode();

    await _db.child('devices/$code').set({
      'admin_id': 'admin@example.com', // Replace if needed
      'user_connected': false,
      'status': 'unlocked',
    });

    setState(() {
      _generatedCode = code;
    });

    _fetchUserDevices();
  }

  Future<void> _fetchUserDevices() async {
    final snapshot = await _db.child('devices').get();
    final devices = snapshot.value as Map<dynamic, dynamic>?;

    if (devices != null) {
      final List<Map<String, dynamic>> userList = [];

      devices.forEach((key, value) {
        final data = Map<String, dynamic>.from(value);
        if (data['role'] == 'user') {
          userList.add({
            'code': key,
            'status': data['status'] ?? 'unknown',
            'fcm_token': data['fcm_token'] ?? '',
          });
        }
      });

      setState(() {
        _userDevices = userList;
      });
    }
  }

  Future<void> _updateStatusAndNotify({
    required String code,
    required String status,
    required String fcmToken,
  }) async {
    await _db.child('devices/$code/status').set(status);

    await sendPushNotification(
      fcmToken,
      status == 'locked' ? 'Phone Locked' : 'Phone Unlocked',
      status == 'locked' ? 'Your phone was locked by admin.' : 'Admin unlocked your phone.',
      status == 'locked' ? 'lock' : 'unlock',
    );

    _fetchUserDevices();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Panel')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ElevatedButton(
              onPressed: _createNewDevice,
              child: const Text('Add New User Device'),
            ),
            if (_generatedCode != null) ...[
              const SizedBox(height: 16),
              Text('✅ Created Device Code: $_generatedCode',
                  style: const TextStyle(fontSize: 18)),
              const Divider(height: 32),
            ],
            const SizedBox(height: 10),
            const Text('Connected User Devices', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 10),
            Expanded(
              child: _userDevices.isEmpty
                  ? const Center(child: Text('No users connected yet.'))
                  : ListView.builder(
                itemCount: _userDevices.length,
                itemBuilder: (context, index) {
                  final device = _userDevices[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      title: Text('Code: ${device['code']}'),
                      subtitle: Text('Status: ${device['status']}'),
                      trailing: Wrap(
                        spacing: 10,
                        children: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                            onPressed: () {
                              _updateStatusAndNotify(
                                code: device['code'],
                                status: 'locked',
                                fcmToken: device['fcm_token'],
                              );
                            },
                            child: const Text('Lock'),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                            onPressed: () {
                              _updateStatusAndNotify(
                                code: device['code'],
                                status: 'unlocked',
                                fcmToken: device['fcm_token'],
                              );
                            },
                            child: const Text('Unlock'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
