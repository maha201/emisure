import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:security_app/core/constants/constants.dart';
import 'package:security_app/features/dealer_dashboard/dashboard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/navigator.dart';
import '../../../core/theme/app_colors.dart';
import 'customerDetail.dart';

class searchCustomer extends StatefulWidget {
  const searchCustomer({super.key});

  @override
  State<searchCustomer> createState() => _searchCustomerState();
}

class _searchCustomerState extends State<searchCustomer> {
  final TextEditingController searchController = TextEditingController();
  String selectedTab = "Upcoming Dues";

  Map<String, dynamic>? _customerData; // store customer response
  bool _isLoading = false;

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  Future<void> _handleSearch(String mobileNumber) async {
    if (mobileNumber.isEmpty) {
      _showSnack("Please enter mobile number", Colors.red);
      return;
    }

    setState(() {
      _isLoading = true;
      _customerData = null;
    });

    final result = await searchCustomer(mobileNumber: mobileNumber);

    setState(() {
      _isLoading = false;
      _customerData = result;
      print('_customerData');
      print(_customerData);
    });
  }

  Future<Map<String, dynamic>?> searchCustomer({
    required String mobileNumber,
  }) async
  {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final retailShopString = prefs.getString('userData') ?? '';

      if (retailShopString.isEmpty) {
        _showSnack("No retail shop data found!", Colors.red);
      }

      final Map<String, dynamic> data = jsonDecode(retailShopString);

      final List<dynamic> retailShops = data['retail_shops'];
      if (retailShops.isEmpty) {
        _showSnack("No retail shop found inside data!", Colors.red);
      }

      final retailShopId = (retailShops.first as Map<String, dynamic>)['id'];

      final response = await http.post(
        Uri.parse(ApiConstants.searchCustomer),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "retail_shop_id": retailShopId,
          "mobile_number": mobileNumber,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        _showSnack("Search failed!", Colors.red);
        return null;
      }
    } catch (e) {
      print("Error: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> filterCustomer({
    required String filter,
  }) async
  {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final retailShopString = prefs.getString('userData') ?? '';

      if (retailShopString.isEmpty) {
        _showSnack("No retail shop data found!", Colors.red);
        return null;
      }

      final Map<String, dynamic> data = jsonDecode(retailShopString);
      final List<dynamic> retailShops = data['retail_shops'] ?? [];

      if (retailShops.isEmpty) {
        _showSnack("No retail shop found inside data!", Colors.red);
        return null;
      }

      final retailShopId = (retailShops.first as Map<String, dynamic>)['id'];

      final response = await http.post(
        Uri.parse(ApiConstants.getInstallmentProfile),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "retail_shop_id": retailShopId,
          "page": 1,
        }),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        // always ensure list is not null
        decoded['data'] ??= {};
        decoded['data']['payment_details'] ??= [];
        return decoded;
      } else {
        _showSnack("Search failed!", Colors.red);
        return null;
      }
    } catch (e) {
      print("Error: $e");
      return null;
    }
  }


  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    //inializeData();
  }


  Future<void> inializeData() async {
    final String filterUrl = (selectedTab == "Pending Dues")
        ? ApiConstants.pendingDues
        : ApiConstants.upcomingDues;

    final result = await filterCustomer(filter: filterUrl); // 👈 await

    setState(() {
      _isLoading = false;
      _customerData = result;
      print('_customerData');
      print(_customerData);
    });
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Customers", style: TextStyle(color: Colors.white)),
        backgroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () {
              FadePageRoute(
                destination: DashboardScreen(),
              ).navigate(context);
            }
        ),
      ),
      body: Stack(
        children: [
          /// Background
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
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// Search Box
                  TextFormField(
                    controller: searchController,
                    decoration: _inputDecoration('Search by mobile number'),
                    onFieldSubmitted: (value) =>
                        _handleSearch(value),
                  ),
                  /// Tabs
                  const SizedBox(height: 20),

                  selectedTab == 'Upcoming Dues' ?
                  /// Customer Result
                  Expanded(
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _buildCustomerResult(),
                  ) : Text('no data found'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerResult() {
    if (_customerData == null) {
      return const Center(
        child: Text(
          "Search for a customer",
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    if (_customerData!['status'] != "success" ||
        (_customerData!['data']?['payment_details'] as List).isEmpty) {
      return const Center(
        child: Text("No customer found", style: TextStyle(color: Colors.white)),
      );
    }

    final List<dynamic> customers = _customerData!['data']['payment_details'];

    return ListView.builder(
      itemCount: customers.length,
      itemBuilder: (context, index) {
        final customer = customers[index];

        return InkWell(
          onTap: () {
            final int installmentId = customer['id'];
            FadePageRoute(
              destination: CustomerDetail(installmentId: installmentId),
            ).navigate(context);
          },
          child: Card(
            //margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            elevation: 2,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [Color(0xFFF9FBFC), Color(0xFFE7EEF3)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// 🔹 Header Row
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          (customer['name'] ?? "?")[0].toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              customer['name'].toString(),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              customer['phone'].toString(),
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  /// 🔹 Email
                  Row(
                    children: [
                      const Icon(Icons.email, size: 18, color: Colors.black54),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          customer['email'] ?? "-",
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  /// 🔹 EMI + Months + Status
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _infoTile("EMI", "₹${customer['emi_amount']}"),
                      _infoTile("Months", "${customer['emi_months']}"),
                      _infoTile(
                        "Status",
                        customer['app_is_active'] == 1 ? "Active" : "Inactive",
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  /// 🔹 Product Key (badge style)
                  // Container(
                  //   padding:
                  //   const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  //   decoration: BoxDecoration(
                  //     color: Colors.blueGrey.shade50,
                  //     borderRadius: BorderRadius.circular(12),
                  //     border: Border.all(color: Colors.blueGrey.shade200),
                  //   ),
                  //   child: Row(
                  //     mainAxisSize: MainAxisSize.min,
                  //     children: [
                  //       const Icon(Icons.vpn_key, size: 16, color: Colors.black54),
                  //       const SizedBox(width: 6),
                  //       Text(
                  //         "Key: ${customer['product_key_id']}",
                  //         style: const TextStyle(
                  //           color: Colors.black87,
                  //           fontWeight: FontWeight.w600,
                  //         ),
                  //       ),
                  //     ],
                  //   ),
                  // ),

                  const SizedBox(height: 12),

                  /// 🔹 Footer Row
                  // Row(
                  //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  //   children: [
                  //     Text(
                  //       "ID: ${customer['id']}",
                  //       style: const TextStyle(
                  //         fontSize: 12,
                  //         color: Colors.black54,
                  //       ),
                  //     ),
                  //     Text(
                  //       "Created: ${customer['created'].toString().substring(0, 10)}",
                  //       style: const TextStyle(
                  //         fontSize: 12,
                  //         color: Colors.black54,
                  //       ),
                  //     ),
                  //   ],
                  // ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Small info tile helper
  // Widget _infoTile(String title, String value, {Color color = Colors.black87}) {
  //   return Column(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       Text(
  //         title,
  //         style: const TextStyle(
  //           fontSize: 12,
  //           color: Colors.black54,
  //         ),
  //       ),
  //       const SizedBox(height: 2),
  //       Text(
  //         value,
  //         style: TextStyle(
  //           fontSize: 14,
  //           fontWeight: FontWeight.w600,
  //           color: color,
  //         ),
  //       ),
  //     ],
  //   );
  // }

  //this is upcoming dues
  // Widget _buildCustomerResult() {
  //   if (_customerData == null) {
  //     return const Center(
  //       child: Text("Search for a customer", style: TextStyle(color: Colors.white70)),
  //     );
  //   }
  //
  //   if (_customerData!['status'] != "success" ||
  //       (_customerData!['data']?['payment_details'] as List).isEmpty) {
  //     return const Center(
  //       child: Text("No customer found", style: TextStyle(color: Colors.white)),
  //     );
  //   }
  //
  //   final List<dynamic> customers = _customerData!['data']['payment_details'];
  //
  //   return ListView.builder(
  //     itemCount: customers.length,
  //     itemBuilder: (context, index) {
  //       final customer = customers[index];
  //       final installment = customer['installment'] ?? {};
  //
  //       return InkWell(
  //         onTap: () {
  //           final int installmentId = installment['id']; // 👈 get ID
  //           FadePageRoute(
  //             destination: CustomerDetail(installmentId: installmentId),
  //           ).navigate(context);
  //         },
  //         child: Card(
  //           margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
  //           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  //           elevation: 0,
  //           color: Colors.white,
  //           child: Container(
  //             padding: const EdgeInsets.all(16),
  //             decoration: BoxDecoration(
  //               borderRadius: BorderRadius.circular(16),
  //               gradient: const LinearGradient(
  //                 colors: [Color(0xFFEEF2F3), Color(0xFFD9E4EC)],
  //                 begin: Alignment.topLeft,
  //                 end: Alignment.bottomRight,
  //               ),
  //             ),
  //             child: Column(
  //               crossAxisAlignment: CrossAxisAlignment.start,
  //               children: [
  //                 /// Header
  //                 Row(
  //                   children: [
  //                     CircleAvatar(
  //                       radius: 22,
  //                       backgroundColor: AppColors.primary,
  //                       child: Text(
  //                         (installment['name'] ?? "?")[0].toUpperCase(),
  //                         style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
  //                       ),
  //                     ),
  //                     const SizedBox(width: 12),
  //                     Expanded(
  //                       child: Text(
  //                         installment['name'].toString().toUpperCase() ?? "Unknown",
  //                         style: const TextStyle(
  //                           fontSize: 18,
  //                           fontWeight: FontWeight.w700,
  //                           color: Colors.black87,
  //                         ),
  //                       ),
  //                     ),
  //                   ],
  //                 ),
  //                 const SizedBox(height: 12),
  //
  //                 /// EMI + Date
  //                 Row(
  //                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //                   children: [
  //                     _infoTile("EMI Amount", "₹${customer['emi_amount']}"),
  //                     _infoTile("Pay Date", customer['payment_date']),
  //                   ],
  //                 ),
  //                 const SizedBox(height: 10),
  //
  //                 /// Installment ID
  //                 //   _detailRow(Icons.numbers, "Installment ID", "${installment['id']}"),
  //               ],
  //             ),
  //           ),
  //         ),
  //       );
  //     },
  //   );
  // }

  Widget _infoTile(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ],
    );
  }

  InputDecoration _inputDecoration(String hintText) {
    return InputDecoration(
      hintText: hintText,
      suffixIcon: Icon(Icons.search, color: AppColors.primary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
    );
  }
}
