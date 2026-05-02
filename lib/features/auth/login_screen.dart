import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:googleapis_auth/auth.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/custom_snackbar.dart';
import '../../core/widgets/custom_text_field.dart';
import 'controllers/login_controller.dart';
import 'package:http/http.dart' as http;

class LoginScreen extends StatefulWidget {
  static const route = '/login';

  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  bool _obscure = true;

  Future<void> savedeviceId(String? token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bearertoken = prefs.getString('token') ?? '';
      final retailShopString = prefs.getString('userData') ?? '';

      print("RAW retailShopString => $retailShopString");
      print("RAW token => $token");

      if (retailShopString.isEmpty) {
        _safeShowSnack("No retail shop data found!", Colors.red);
        return;
      }

      final Map<String, dynamic> data = jsonDecode(retailShopString);
      print("Decoded DATA => $data");

      if (data['retail_shops'] == null || data['retail_shops'] is! List) {
        _safeShowSnack("Retail shops missing or invalid!", Colors.red);
        return;
      }

      final List<dynamic> retailShops = data['retail_shops'];
      print("Retail Shops LIST => $retailShops");

      if (retailShops.isEmpty) {
        _safeShowSnack("No retail shop found inside data!", Colors.red);
        return;
      }

      final retailShop = retailShops.first as Map<String, dynamic>;
      final retailShopId = retailShop['id'];
      print("✅ retailShopId => $retailShopId");

      final body = {"retail_shop_id": retailShopId, "device_id": token};

      print("Request Body => $body");
      final api = ApiConstants.createDeviceId.toString();
      final url = Uri.parse(api);

      final response = await http.post(
        url,
        headers: {
          "Authorization": "Bearer $bearertoken",
          "Content-Type": "application/json",
        },
        body: jsonEncode(body),
      );

      print("Response Status => ${response.statusCode}");
      print("Response Body => ${response.body}");

      if (!mounted) return; // <-- stop if widget was disposed

      if (response.statusCode == 200 || response.statusCode == 201) {
        _safeShowSnack("Device created successfully!", Colors.green);
        print('device id created successfully');
        _formKey.currentState?.reset();
      } else {
        final resBody = jsonDecode(response.body);
        _safeShowSnack(
          "${resBody['message'] ?? ''}",
          Colors.red,
        );
      }
    } catch (e, st) {
      print("❌ ERROR => $e");
      print("❌ STACKTRACE => $st");
      if (!mounted) return; // <-- stop if widget was disposed
      //_safeShowSnack("Error: $e", Colors.red);
    }
  }

  /// Safe wrapper that only shows the SnackBar if the widget is still mounted
  void _safeShowSnack(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
      ),
    );
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }
  Future<Map<String, dynamic>> getDeviceInfo() async {
    final deviceInfoPlugin = DeviceInfoPlugin();

    if (Platform.isAndroid) {
      final androidInfo = await deviceInfoPlugin.androidInfo;
      return {
        'brand': androidInfo.brand,
        'device': androidInfo.device,
        'model': androidInfo.model,
        'manufacturer': androidInfo.manufacturer,
        'androidVersion': androidInfo.version.release,
        'sdkInt': androidInfo.version.sdkInt,
        'id': androidInfo.id,
        'isPhysicalDevice': androidInfo.isPhysicalDevice,
      };
    } else if (Platform.isIOS) {
      final iosInfo = await deviceInfoPlugin.iosInfo;
      return {
        'name': iosInfo.name,
        'model': iosInfo.model,
        'systemName': iosInfo.systemName,
        'systemVersion': iosInfo.systemVersion,
        'identifierForVendor': iosInfo.identifierForVendor,
        'isPhysicalDevice': iosInfo.isPhysicalDevice,
      };
    } else {
      return {'error': 'Unsupported platform'};
    }
  }

  void printDeviceInfo() async {
    final info = await getDeviceInfo();
    print("📱 Device Info:");
    info.forEach((key, value) => print("$key: $value"));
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
          "token": deviceToken,
          "notification": {
            "title":title,
            "body": body
          },
          "data": {
            "action": screen,
          },
          "android": {
            "priority": "HIGH",
            "notification": {
              "click_action": "FLUTTER_NOTIFICATION_CLICK"
            }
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
    return ChangeNotifierProvider(
      create: (_) => LoginController(),
      child: Consumer<LoginController>(
        builder: (context, controller, _) {
          return Scaffold(
            body: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.backgroundTop, AppColors.backgroundBottom],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(25),
                      child: Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.95),
                          borderRadius: BorderRadius.circular(25),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 15,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                radius: 42,
                                backgroundColor: AppColors.primary.withOpacity(
                                  0.1,
                                ),
                                child: Icon(
                                  Icons.payments_rounded,
                                  size: 52,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 20),
                              // IconButton(onPressed: (){
                              //   sendPushNotification
                              //     ('fsaSGL6zTaigbrqs4BCdtC:APA91bGlsr_WmLHbebrb6dfelvJsl_A6ajZP2RLHT3LP49792_5e0Y_LGLdOHRoomqmTKtHxAhN_N9Cp0Lv7cnLJI4T0B2bJS2TXlaatbI1Ljx2aj09DTgE','Retail Shop Application','Device Locked for unpaid due amount','/');
                              // }, icon: Icon(Icons.abc,color: Colors.black,)),
                              Text(
                                "Welcome Back",
                                style: AppTextStyles.cardTitle,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "Login to manage your EMI deals",
                                style: AppTextStyles.cardSubtitle,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 30),

                              CustomTextField(
                                controller: _phoneCtrl,
                                label: "Email",
                                icon: Icons.person_rounded,
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return "Email is required";
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              CustomTextField(
                                controller: _pwdCtrl,
                                label: "Password",
                                icon: Icons.lock_rounded,
                                obscureText: _obscure,
                                suffix: IconButton(
                                  icon: Icon(
                                    _obscure
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                    color: AppColors.primary,
                                  ),
                                  onPressed:
                                      () =>
                                          setState(() => _obscure = !_obscure),
                                ),
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return "Password is required";
                                  }
                                  if (v.length < 4) {
                                    return "Password must be at least 6 characters";
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),

                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text("Forgot password tapped"),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    "Forgot Password?",
                                    style: TextStyle(
                                      color: AppColors.secondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),

                              SizedBox(
                                width: double.infinity,
                                height: 52,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    elevation: 6,
                                  ),
                                  onPressed:
                                      controller.isLoading
                                          ? null
                                          : () async {
                                            if (!_formKey.currentState!
                                                .validate())
                                              return;

                                              final success = await controller
                                                  .login(
                                                    email: _phoneCtrl.text.trim(),
                                                    password: _pwdCtrl.text,
                                                  );

                                              String? token =
                                              await FirebaseMessaging.instance.getToken();
                                              print('token');
                                              print(token);



                                              if (success) {
                                              savedeviceId(token ?? '');
                                              CustomSnackBar.show(
                                                context,
                                                "Login Successful!",
                                              );
                                              Navigator.pushReplacementNamed(
                                                context,
                                                "/dashboard",
                                              );
                                            }
                                            else {
                                              CustomSnackBar.show(
                                                context,
                                                'Something went wrong',
                                                success: false,
                                              );
                                            }
                                          },
                                  child:
                                      controller.isLoading
                                          ? const Text(
                                            "Logging in...",
                                            style: AppTextStyles.button,
                                          )
                                          : const Text(
                                            "Login",
                                            style: AppTextStyles.button,
                                          ),
                                ),
                              ),
                              //),
                              const SizedBox(height: 24),

                              // Demo credentials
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
        },
      ),
    );
  }
}
