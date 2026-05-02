import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:googleapis_auth/auth.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:security_app/features/dealer_dashboard/profile/profile.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/constants.dart';
import '../../core/constants/navigator.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'customer/customerScreen.dart';
import 'customer/searchCustomer.dart';
import 'installment/create_installment.dart';
import 'installment/loan.dart';

class DashboardScreen extends StatefulWidget {
  static const route = "/dashboard";

  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  bool _showProfile = false;
  Map<String, dynamic>? profileData;
  bool isLoading = true;
  String errorMessage = "";
  //Map<String, dynamic> dashboardData = {};
  List<dynamic> installmentDues = [];

  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = 1;

  final ScrollController _scrollController = ScrollController();

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    getProfile();
    getDashboardCount();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200 &&
          !_isLoadingMore &&
          _hasMore) {
        loadMoreInstallments();
      }
    });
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

  Future<void> getProfile() async {
    const url = ApiConstants.getshopProfile;
    final prefs = await SharedPreferences.getInstance();

    // Get token
    final token = prefs.getString('token') ?? '';
    final retailShopString = prefs.getString('userData') ?? '';

    print("RAW retailShopString => $retailShopString");
    print("RAW token => $token");

    if (retailShopString.isEmpty) {
      _showSnack("No retail shop data found!", Colors.red);
      return;
    }

    final Map<String, dynamic> data = jsonDecode(retailShopString);
    print("Decoded DATA => $data");

    // Make sure retail_shops exists and is a list
    if (data['retail_shops'] == null || data['retail_shops'] is! List) {
      _showSnack("Retail shops missing or invalid!", Colors.red);
      return;
    }

    final List<dynamic> retailShops = data['retail_shops'];
    print("Retail Shops LIST => $retailShops");

    if (retailShops.isEmpty) {
      _showSnack("No retail shop found inside data!", Colors.red);
      return;
    }

    // Get ID safely
    final retailShop = retailShops.first as Map<String, dynamic>;
    final retailShopId = retailShop['id'];

    try {
      final body = {"retail_shop_id": retailShopId};
      final response = await http.post(
        Uri.parse(url),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);

        print('body');
        print(body);
        setState(() {
          profileData = body["data"]["profile_data"]; // your nested json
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

  Map<String, dynamic> dashboardData = {};

  Future<void> getDashboardCount({int page = 1}) async {

    setState(() {
      installmentDues =[];
    });
    const url = ApiConstants.dashboard;
    final prefs = await SharedPreferences.getInstance();

    final token = prefs.getString('token') ?? '';
    final retailShopString = prefs.getString('userData') ?? '';

    if (retailShopString.isEmpty) {
      _showSnack("No retail shop data found!", Colors.red);
      return;
    }

    final Map<String, dynamic> data = jsonDecode(retailShopString);

    if (data['retail_shops'] == null || data['retail_shops'] is! List) {
      _showSnack("Retail shops missing or invalid!", Colors.red);
      return;
    }

    final List<dynamic> retailShops = data['retail_shops'];

    if (retailShops.isEmpty) {
      _showSnack("No retail shop found inside data!", Colors.red);
      return;
    }

    final retailShopId =
        (retailShops.first as Map<String, dynamic>)['id'] ?? '';

    try {
      final body = {"retail_shop_id": retailShopId, "page": page};

      final response = await http.post(
        Uri.parse(url),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);

        if (body['status'] == "success" && body['data'] != null) {
          setState(() {
            dashboardData = body['data'];

            if (page == 1) {
              installmentDues = (dashboardData['installmentDues'] as List?) ?? [];
            } else {
              final newItems =
                  (dashboardData['installmentDues'] as List?) ?? [];
              installmentDues.addAll(newItems);
              if (newItems.length < 10) _hasMore = false;
            }

            isLoading = false;
          });
        } else {
          setState(() {
            isLoading = false;
            _hasMore = false;
          });
        }
      } else {
        setState(() {
          isLoading = false;
          _hasMore = false;
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        _hasMore = false;
      });
      print("Error => $e");
    }
  }

  Future<void> loadMoreInstallments() async {
    if (_isLoadingMore || !_hasMore) return;

    setState(() => _isLoadingMore = true);
    _currentPage++;

    await getDashboardCount(page: _currentPage);

    setState(() => _isLoadingMore = false);
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.backgroundTop, AppColors.backgroundBottom],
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
                    // Greeting Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Good Morning,",
                              style: AppTextStyles.cardSubtitle.copyWith(
                                fontSize: 16,
                                color: Colors.white,
                              ),
                            ),
                            // IconButton(onPressed: (){
                            //   sendPushNotification
                            //     ('fsaSGL6zTaigbrqs4BCdtC:APA91bGlsr_WmLHbebrb6dfelvJsl_A6ajZP2RLHT3LP49792_5e0Y_LGLdOHRoomqmTKtHxAhN_N9Cp0Lv7cnLJI4T0B2bJS2TXlaatbI1Ljx2aj09DTgE','Retail Shop Application','Device Locked for unpaid due amount','/');
                            // }, icon: Icon(Icons.abc,color: Colors.white,)),

                            const SizedBox(height: 4),
                            Text(
                              "Welcome to Your Dashboard",
                              style: AppTextStyles.cardTitle.copyWith(
                                fontSize: 18,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap:
                              () => {
                                FadePageRoute(
                                  destination: ProfileScreen(),
                                ).navigate(context),
                              },

                          child: const CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.white,
                            child: Icon(Icons.person, color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 24),
                    // Highlight Cards Row
                  Row(
                    children: [
                      _buildHighlightCard(
                        Icons.people,
                        "Total Customers",
                        (dashboardData?['total'] ?? 0).toString(),
                      ),
                      const SizedBox(width: 16),
                      _buildHighlightCard(
                        Icons.assignment,
                        "Active Installment",
                        (dashboardData?['inprogress'] ?? 0).toString(),
                        onTap: () {},
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                    // Quick Actions
                    Text(
                      "Quick Actions",
                      style: AppTextStyles.cardTitle.copyWith(
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildActionButton(
                          Icons.payments_outlined,
                          "Create Installment",
                          () {
                            final keys = profileData?['available_keys'] ?? 0;

                            if (keys > 0) {
                              FadePageRoute(
                                destination: CreateInstallmentPage(),
                              ).navigate(context);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    "No available keys to create an installment",
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                        ),

                        // _buildActionButton(Icons.history, "Loan"),
                        _buildActionButton(
                          Icons.person_search_outlined,
                          "Search Customer",
                          () {
                            FadePageRoute(
                              destination: searchCustomer(),
                            ).navigate(context);
                          },
                        ),
                        _buildActionButton(Icons.payment, "Installments", () {
                          FadePageRoute(
                            destination: CustomerScreen(),
                          ).navigate(context);
                        }),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Recent Transactions
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          color: Colors.white.withOpacity(0.95),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Today Dues",
                                style: AppTextStyles.cardTitle.copyWith(
                                  fontSize: 18,
                                ),
                              ),
                              const Divider(height: 24),
                              installmentDues.isEmpty ?
                                  Expanded(
                                  //  padding: EdgeInsets.only(top: 50),
                                    child: Center(
                                      child: Text('No Dues Found', style: AppTextStyles.cardTitle.copyWith(
                                        fontSize: 18,
                                      ),),
                                    ),
                                  )
                                  :
                              Expanded(
                                child: ListView.separated(
                                  controller: _scrollController,
                                  itemCount: installmentDues.length + (_hasMore ? 1 : 0),
                                 // itemCount: installmentDues.length + (_hasMore ? 1 : 0),
                                 // itemCount: installmentDues.length + (_isLoadingMore ? 1 : 0),
                                  separatorBuilder: (_, __) => const Divider(),
                                  itemBuilder: (context, index) {
                                    if (index >= installmentDues.length) {
                                      if (_hasMore) {
                                        return const Padding(
                                          padding: EdgeInsets.all(12),
                                          child: Center(child: CircularProgressIndicator()),
                                        );
                                      } else {
                                        return const Padding(
                                          padding: EdgeInsets.all(12),
                                          child: Center(
                                            child: Text(
                                              "No more records",
                                              style: TextStyle(color: Colors.grey),
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                    final installment = installmentDues[index];
                                    return ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: AppColors.primary
                                            .withOpacity(0.1),
                                        child: const Icon(
                                          Icons.payment,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      title: Text(
                                        "EMI Payment #${index + 1}",
                                        style: AppTextStyles.cardSubtitle,
                                      ),
                                      subtitle: Text(
                                        installment['payment_date'] ?? '',
                                        style: AppTextStyles.smallText,
                                      ),
                                      trailing: Text(
                                        "₹ ${installment['emi_amount'] ?? 0}",
                                        style: AppTextStyles.cardTitle.copyWith(
                                          fontSize: 13,
                                          color: Colors.redAccent,
                                        ),
                                      ),
                                    );
                                  },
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
          ),
          if (_showProfile)
            Positioned.fill(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut,
                color: Colors.black.withOpacity(0.7),
                child: Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: ClipRect(
                    child: Container(
                      width: MediaQuery.of(context).size.width * 0.85,
                      height: MediaQuery.of(context).size.height * 0.7,
                      color: Colors.transparent,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Profile",
                                style: AppTextStyles.cardTitle.copyWith(
                                  fontSize: 20,
                                ),
                              ),
                              Container(
                                color: Colors.white,
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.close,
                                    color: AppColors.primary,
                                  ),
                                  onPressed:
                                      () =>
                                          setState(() => _showProfile = false),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          const CircleAvatar(
                            radius: 40,
                            backgroundColor: AppColors.primary,
                            child: Icon(
                              Icons.person,
                              size: 48,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            "John Doe",
                            style: AppTextStyles.cardTitle.copyWith(
                              fontSize: 22,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "johndoe@email.com",
                            style: AppTextStyles.cardSubtitle,
                          ),
                          const SizedBox(height: 24),
                          ListTile(
                            leading: const Icon(
                              Icons.settings,
                              color: AppColors.primary,
                            ),
                            title: const Text("Settings"),
                            onTap: () {},
                          ),
                          ListTile(
                            leading: const Icon(
                              Icons.help,
                              color: AppColors.primary,
                            ),
                            title: const Text("Help & Support"),
                            onTap: () {},
                          ),
                          ListTile(
                            leading: const Icon(
                              Icons.logout,
                              color: Colors.redAccent,
                            ),
                            title: const Text("Logout"),
                            onTap: () {},
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHighlightCard(
    IconData icon,
    String title,
    String value, {
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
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
                  backgroundColor: AppColors.primary.withOpacity(0.1),
                  child: Icon(icon, color: AppColors.primary, size: 28),
                ),
                const SizedBox(height: 12),
                Text(title, style: AppTextStyles.cardSubtitle),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: AppTextStyles.cardTitle.copyWith(fontSize: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    IconData icon,
    String label,
    void Function()? onTap,
  ) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.95),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(icon, color: AppColors.primary, size: 32),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: AppTextStyles.smallText.copyWith(
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}