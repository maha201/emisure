import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:security_app/features/dealer_dashboard/profile/changepassword.dart';
import 'package:security_app/features/dealer_dashboard/profile/support.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/constants.dart';
import '../../../core/constants/navigator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  static const route = "/profile";

  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? profileData;
  bool isLoading = true;
  String errorMessage = "";

  @override
  void initState() {
    super.initState();
    getProfile();
  }

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  Future<void> getProfile() async {
    const url = ApiConstants.getshopProfile;
    final prefs = await SharedPreferences.getInstance();

    final token = prefs.getString('token') ?? '';
    final retailShopString = prefs.getString('userData') ?? '';

    if (retailShopString.isEmpty) {
      _showSnack("No retail shop data found!", Colors.red);
      return;
    }

    final data = jsonDecode(retailShopString) as Map<String, dynamic>;
    final retailShops = data['retail_shops'] as List?;

    if (retailShops == null || retailShops.isEmpty) {
      _showSnack("No retail shop found!", Colors.red);
      return;
    }

    final retailShopId = (retailShops.first as Map<String, dynamic>)['id'];

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"retail_shop_id": retailShopId}),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        setState(() {
          profileData = body["data"]["profile_data"];
          isLoading = false;
        });
      } else {
        setState(() {
          errorMessage = "Failed: ${response.statusCode}";
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = "Error: $e";
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      backgroundColor: Colors.grey[100],
      body:
          isLoading
              ? Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.backgroundTop,
                      AppColors.backgroundBottom,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Center(child: CircularProgressIndicator()),
              )
              : errorMessage.isNotEmpty
              ? Center(child: Text(errorMessage))
              : _buildProfilePage(context),
    );
  }

  Widget _buildProfilePage(BuildContext context) {
    return Column(
      children: [
        // Top Header with gradient and profile picture
        Container(
          height: 220,
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, AppColors.backgroundBottom],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(40),
              bottomRight: Radius.circular(40),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircleAvatar(
                radius: 35,
                backgroundColor: Colors.white,
                child: Icon(Icons.person, size: 60, color: AppColors.primary),
              ),
              const SizedBox(height: 12),
              Text(
                profileData?["name"]?.toString().toUpperCase() ?? "",
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                profileData?["phone"] ?? "",
                style: const TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Profile Info Card
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // 🔑 Left Side (Label + Subtext)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      "Available Keys",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Keys ready to assign",
                      style: TextStyle(fontSize: 13, color: Colors.black54),
                    ),
                  ],
                ),

                // 🔹 Right Side (Count in styled box)
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blueAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "${profileData?["available_keys"] ?? 0}",
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.blueAccent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // // Profile Info Card
        // Padding(
        //   padding: const EdgeInsets.symmetric(horizontal: 20),
        //   child: Container(
        //     padding: const EdgeInsets.all(20),
        //     decoration: BoxDecoration(
        //       color: Colors.white,
        //       borderRadius: BorderRadius.circular(20),
        //       boxShadow: [
        //         BoxShadow(
        //           color: Colors.black.withOpacity(0.05),
        //           blurRadius: 10,
        //           offset: const Offset(0, 5),
        //         ),
        //       ],
        //     ),
        //     child: Column(
        //       children: [
        //         _buildInfoRow("Phone", profileData?["phone"] ?? "-"),
        //         const Divider(),
        //         _buildInfoRow(
        //           "Available Keys",
        //           "${profileData?["available_keys"] ?? 0}",
        //           highlight: true,
        //         ),
        //       ],
        //     ),
        //   ),
        // ),
        const SizedBox(height: 30),

        // Options
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              _buildOptionCard(
                icon: Icons.vpn_key,
                title: "Request product key",
                // color: Colors.redAccent,
                onTap: () async {
                  await _showRequestProductKeyDialog(context);
                  // if (confirmed) {
                  //   FadePageRoute(destination: LoginScreen()).navigate(context);
                  // }
                },
              ),
              const SizedBox(height: 16),
              _buildOptionCard(
                icon: Icons.lock,
                title: "Change Password",
                onTap: () {
                  FadePageRoute(
                    destination: const ChangePasswordScreen(),
                  ).navigate(context);
                },
              ),
              const SizedBox(height: 16),
              _buildOptionCard(
                icon: Icons.help,
                title: "Help & Support",
                onTap: () {
                  FadePageRoute(destination: SupportPage()).navigate(context);
                },
              ),
              const SizedBox(height: 16),
              _buildOptionCard(
                icon: Icons.logout,
                title: "Logout",
                color: Colors.redAccent,
                onTap: () async {
                  final confirmed = await _showLogoutConfirmation(context);
                  if (confirmed) {
                    FadePageRoute(destination: LoginScreen()).navigate(context);
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<bool> _showLogoutConfirmation(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: true, // allow tap outside to dismiss
          builder: (context) {
            return Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                    gradient: LinearGradient(
                      colors: [
                        AppColors.backgroundTop,
                        AppColors.backgroundBottom,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.logout, size: 48, color: Colors.white),
                      const SizedBox(height: 16),
                      const Text(
                        "Confirm Logout",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        "Are you sure you want to logout from your account?",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: Colors.white70),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.white70),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => Navigator.of(context).pop(false),
                              child: const Text(
                                "Cancel",
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.redAccent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => Navigator.of(context).pop(true),
                              child: const Text(
                                "Logout",
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ) ??
        false;
  }

  Future<void> _requestProductKeys(BuildContext context, String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final token = prefs.getString('token') ?? '';
      final retailShopString = prefs.getString('userData') ?? '';
      final Map<String, dynamic> data = jsonDecode(retailShopString);

      final retailShop = (data['retail_shops'] as List).first;
      final retailShopId = retailShop['id'];

      final body = {
        "retail_shop_id": retailShopId,
        "requested_keys": key,
      };

      final response = await http.post(
        Uri.parse(ApiConstants.requestProductKey),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode(body),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData["status"] == "success") {
        _showSnack( responseData["data"]["message"],Colors.green);
      } else {
        _showSnack( responseData["data"]["message"],Colors.red);
       // CustomSnackBar.show(context, responseData["data"]?["message"] ?? "Request failed");
      }

    } catch (e) {
      CustomSnackBar.show(context, "Error: $e");
    }
  }


  Future<void> _showRequestProductKeyDialog(BuildContext context) async {
    final TextEditingController keyController = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.all(Radius.circular(12)),
                gradient: LinearGradient(
                  colors: [AppColors.backgroundTop, AppColors.backgroundBottom],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.vpn_key, size: 48, color: Colors.white),
                  const SizedBox(height: 16),
                  const Text(
                    "Request Product Key",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Enter the number of product keys you want to request.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: keyController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    cursorColor: Colors.white,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      counterText: "",
                      // hide length counter
                      hintText: "0",
                      hintStyle: const TextStyle(color: Colors.white54),
                      filled: true,
                      fillColor: Colors.white10,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.white38),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.white70),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text(
                            "Cancel",
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.blueAccent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () async {
                            final key = keyController.text.trim();
                            final numValue = int.tryParse(key) ?? 0;

                            if (key.isEmpty || numValue <= 0) {
                              // Navigator.of(context).pop();
                              _showSnack("Number must be greater than 0",Colors.red);
                              return;
                            }

                            Navigator.of(context).pop();
                            await _requestProductKeys(context, key);
                          },

                          // onPressed: () {
                          //   final key = keyController.text.trim();
                          //   final numValue = int.tryParse(key) ?? 0;
                          //
                          //   if (key.isEmpty ||
                          //       key.length < 6 ||
                          //       numValue <= 0) {
                          //     ScaffoldMessenger.of(context).showSnackBar(
                          //       const SnackBar(
                          //         content:
                          //         Text("Number must be greater than 0 and 6 digits"),
                          //       ),
                          //     );
                          //     return;
                          //   }
                          //
                          //   Navigator.of(context).pop();
                          //   //post method la ApiConstants.requestProductKey its an url and
                          //   //body la retail_shop_id & requested_keys vanthu intha key varanum that's all send hit pannanum enaku rewrite please
                          //
                          //   // handle your valid product key request logic here
                          // },
                          child: const Text(
                            "Request",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }


  Widget _buildOptionCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color color = AppColors.primary,
  })
  {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: color.withOpacity(0.1),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                size: 18,
                color: Colors.black45,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
