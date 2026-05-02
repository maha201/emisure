import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/constants.dart';
import '../../../core/constants/navigator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import 'customerScreen.dart';

class CustomerDetail extends StatefulWidget {
  final int? installmentId;
  const CustomerDetail({super.key, this.installmentId});

  @override
  State<CustomerDetail> createState() => _CustomerDetailState();
}

class _CustomerDetailState extends State<CustomerDetail> {
  List<Map<String, dynamic>> loans = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchProfile();
  }

  Future<void> fetchProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final response = await http.post(
        Uri.parse(ApiConstants.getInstallmentProfile),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"installment_id": widget.installmentId}),
      );

      final data = jsonDecode(response.body);

      print('ata');
      print(data);
      if (response.statusCode == 200 && data['status'] == "success") {
        final profile = data['data']['profile_data'];

        print('profile');
        print(profile);
        final List<Map<String, dynamic>> mappedLoans = [
          {
            "title": profile['name'],
            "id": profile['id'],
            "total": profile['emi_amount'] != null
                ? int.tryParse(profile['emi_amount'])! * profile['emi_months']
                : 0,
            "email": profile['email'],
            "phone": profile['phone'],
            "address": profile['address'],
            "productKey": profile['product_key']?['product_key'] ?? "-",
            "remaining": profile['emi_amount'] != null
                ? int.tryParse(profile['emi_amount'])! *
                profile['installment_dues'].where((d) => d['status'] == 0).length
                : 0,
            "isBlocked": profile['app_is_lock'],
            "months": (profile['installment_dues'] as List)
                .map<Map<String, dynamic>>((due) {
              return {
                "month": due['payment_date'],
                "amount": due['emi_amount'],
                "status": due['status'] == 1 ? "Paid" : "Unpaid",
                "id": due['id'],
                "installment_id": due['installment_id'],
              };
            }).toList(),
          },
        ];

        setState(() {
          loans = mappedLoans;
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
        _showSnack("Failed to load customer data", Colors.red);
      }
    } catch (e) {
      debugPrint("Error fetching profile: $e");
      setState(() => isLoading = false);
      _showSnack("Something went wrong", Colors.red);
    }
  }
  bool _showKey = false;

  void _toggleKey() {
    setState(() {
      _showKey = !_showKey;
    });
  }

  void _copyKey() {
    Clipboard.setData(ClipboardData(text: loans[0]["productKey"]));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Product key copied'), backgroundColor: Colors.green),
    );
  }

  Future<void> _toggleAppLock(int loanId, int loanIndex) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final currentValue = loans[loanIndex]["isBlocked"];

      final actionType = currentValue == 0 ? "app_is_lock_on" : "app_is_lock_off";
      print("Sending API request → loanId: $loanId, action: $actionType");

      final response = await http.post(
        Uri.parse(ApiConstants.appLock),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"id": loanId, "type": actionType}),
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        print("API Response: $result");

        if (result['status'] == "success") {
          setState(() {
            loans[loanIndex]["isBlocked"] = currentValue == 0 ? 1 : 0;
          });

          print("Updated isBlocked → ${loans[loanIndex]["isBlocked"]}");

          _showSnack(
            loans[loanIndex]["isBlocked"] == 1 ? "Loan Locked" : "Loan Unlocked",
            loans[loanIndex]["isBlocked"] == 1 ? Colors.red : Colors.green,
          );
        } else {
          _showSnack("Failed to update lock status", Colors.red);
        }
      }
    } catch (e) {
      print("Error toggling lock: $e");
      _showSnack("Something went wrong", Colors.red);
    }
  }

  Future<void> _markAsPaid(
      int loanIndex,
      int monthIndex,
      int installmentId,
      int id,
      ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final response = await http.post(
        Uri.parse(ApiConstants.installmentStatus),
        headers: {"Authorization": "Bearer $token"},
        body: {
          "id": id.toString(),
          "installment_id": installmentId.toString(),
        },
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['status'] == "success") {
          setState(() {
            loans[loanIndex]["months"][monthIndex]["status"] = "Paid";
          });
          _showSnack("Payment Successful", Colors.green);
        }
      }
    } catch (e) {
      _showSnack("Something went wrong", Colors.red);
    }
  }

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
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
          onPressed: () {
            FadePageRoute(
              destination: CustomerScreen(),
            ).navigate(context);
          }
        ),
      ),
      body: isLoading
          ? Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.backgroundTop, AppColors.backgroundBottom],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: const Center(child: CircularProgressIndicator()))
          : loans.isEmpty
          ? const Center(child: Text("No Data Available"))
          : Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.backgroundTop, AppColors.backgroundBottom],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Section with lock button
              // Header Section
            Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primary.withOpacity(0.7)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ✅ Title + Lock Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        loans[0]["title"].toString().toUpperCase(),
                        style: AppTextStyles.heading1.copyWith(color: Colors.white),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white24,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      icon: Icon(
                        loans[0]["isBlocked"] == 0 ? Icons.lock_open : Icons.lock,
                        color: Colors.white,
                      ),
                      label: Text(
                        loans[0]["isBlocked"] == 0 ? "Lock" : "Un Lock",
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: () {
                        _toggleAppLock(loans[0]["id"], 0);
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 20),
// ✅ Address Icon with Popup
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => Dialog(
                          backgroundColor:  AppColors.primary, // Dark theme background
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.location_on, color: Colors.white),
                                    SizedBox(width: 8),
                                    Text(
                                      "Customer Address",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  loans[0]['address'] ?? "-",
                                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                                ),
                                const SizedBox(height: 20),

                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    child: Row(
                      children: const [
                        Icon(Icons.location_on, color: Colors.white),
                        SizedBox(width: 10),
                        Text(
                          "View Address",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),


                // ✅ Email Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.email, color: Colors.white),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            final email = loans[0]["email"];
                            launchUrl(Uri.parse("mailto:$email"));
                          },
                          child: Text(
                            loans[0]["email"],
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ✅ Product Key Card
                // Row(
                //   children: [
                //     // Product Key
                //     Expanded(
                //       child: Container(
                //         height: 60,
                //         padding: const EdgeInsets.all(14),
                //         decoration: BoxDecoration(
                //           color: Colors.white24,
                //           borderRadius: BorderRadius.circular(16),
                //         ),
                //         child: Row(
                //           children: [
                //             const Icon(Icons.vpn_key, color: Colors.white),
                //             const SizedBox(width: 10),
                //             Expanded(
                //               child: Text(
                //                 'key',
                //             //    '${loans[0]['productKey']}',
                //                 style: const TextStyle(
                //                   color: Colors.white,
                //                   fontWeight: FontWeight.w600,
                //                 ),
                //                 overflow: TextOverflow.ellipsis,
                //               ),
                //             ),
                //             IconButton(
                //               icon: const Icon(Icons.remove_red_eye_outlined, color: Colors.white70, size: 18),
                //               onPressed: () {
                //                 Clipboard.setData(
                //                   ClipboardData(text: loans[0]["productKey"]),
                //                 );
                //                 _showSnack('Product key copied', Colors.green);
                //               },
                //             ),
                //           ],
                //         ),
                //       ),
                //     ),
                //     //intha eye click panna key ku pathula actual ithu show space athuku etha mathiri full ah occupy pannanum phone la apom pothu venum phone
                //     //icon iruntha potum ipa marupadiyum click panna intha state la venum like that i want start rewrite the code for tat
                //
                //     const SizedBox(width: 12), // Space between the two boxes
                //
                //     // Phone Number
                //     Expanded(
                //       child: Container(
                //         height: 60,
                //         padding: const EdgeInsets.all(14),
                //         decoration: BoxDecoration(
                //           color: Colors.white24,
                //           borderRadius: BorderRadius.circular(16),
                //         ),
                //         child: Row(
                //           children: [
                //             const Icon(Icons.call, color: Colors.white),
                //             const SizedBox(width: 10),
                //             Expanded(
                //               child: Text(
                //                 '${loans[0]['phone']}',
                //                 style: const TextStyle(
                //                   color: Colors.white,
                //                   fontWeight: FontWeight.w600,
                //                 ),
                //               ),
                //             ),
                //             // IconButton(
                //             //   icon: Container(),
                //             //   onPressed: () {
                //             //     Clipboard.setData(
                //             //       ClipboardData(text: loans[0]["phone"]),
                //             //     );
                //             //     _showSnack('Phone number copied', Colors.green);
                //             //   },
                //             // ),
                //           ],
                //         ),
                //       ),
                //     ),
                //   ],
                // ),

            Row(
              children: [
                // Product Key
                Expanded(
                  child: Container(
                    height: 60,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.vpn_key, color: Colors.white),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _showKey ? loans[0]['productKey'] : '************',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: Icon(
                                _showKey ? Icons.visibility_off : Icons.remove_red_eye_outlined,
                                color: Colors.white70,
                                size: 20,
                              ),
                              onPressed: _toggleKey,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                //na view pannum pothu intha second container marikanum
                if(!_showKey)
                const SizedBox(width: 12), // Space between the two boxes
                if(!_showKey)
                // Phone Number
                Expanded(
                  child: Container(
                    height: 60,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.call, color: Colors.white),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${loans[0]['phone']}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),


                // ✅ Loan Progress
                // Text("Total Loan: ₹${loans[0]["total"]}",
                //     style: const TextStyle(color: Colors.white70)),
                // Text("Remaining: ₹${loans[0]["remaining"]}",
                //     style: const TextStyle(color: Colors.white70)),
                // LinearProgressIndicator(
                //   value: (loans[0]["total"] - loans[0]["remaining"]) /
                //       (loans[0]["total"] == 0 ? 1 : loans[0]["total"]),
                //   backgroundColor: Colors.white24,
                //   color: Colors.white,
                //   minHeight: 8,
                //   borderRadius: BorderRadius.circular(10),
                // ),
              ],
            ),
          ),
          // Container(
          //   width: double.infinity,
          //   padding: const EdgeInsets.all(20),
          //   decoration: BoxDecoration(
          //     gradient: LinearGradient(
          //       colors: [AppColors.primary, AppColors.primary.withOpacity(0.7)],
          //       begin: Alignment.topLeft,
          //       end: Alignment.bottomRight,
          //     ),
          //     borderRadius: const BorderRadius.only(
          //       bottomLeft: Radius.circular(30),
          //       bottomRight: Radius.circular(30),
          //     ),
          //   ),
          //   child: Column(
          //     crossAxisAlignment: CrossAxisAlignment.start,
          //     children: [
          //       // ✅ Title + Lock Button
          //       Row(
          //         mainAxisAlignment: MainAxisAlignment.spaceBetween,
          //         children: [
          //           Expanded(
          //             child: Text(
          //               loans[0]["title"].toString().toUpperCase(),
          //               style: AppTextStyles.heading1.copyWith(color: Colors.white),
          //               overflow: TextOverflow.ellipsis,
          //             ),
          //           ),
          //           TextButton.icon(
          //             style: TextButton.styleFrom(
          //               foregroundColor: Colors.white,
          //               backgroundColor: Colors.white24,
          //               shape: RoundedRectangleBorder(
          //                 borderRadius: BorderRadius.circular(20),
          //               ),
          //               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          //             ),
          //             icon: Icon(
          //               loans[0]["isBlocked"] == 0 ? Icons.lock_open : Icons.lock,
          //               color: Colors.white,
          //             ),
          //             label: Text(
          //               loans[0]["isBlocked"] == 0 ? "Lock" : "Un Lock",
          //               style: const TextStyle(
          //                 color: Colors.white,
          //                 fontWeight: FontWeight.w600,
          //               ),
          //             ),
          //             onPressed: () {
          //               _toggleAppLock(loans[0]["id"], 0);
          //             },
          //           ),
          //         ],
          //       ),
          //
          //       const SizedBox(height: 16),
          //
          //       // ✅ Customer Info Cards
          //       Row(
          //         children: [
          //           Expanded(
          //             child: Container(
          //               padding: const EdgeInsets.all(12),
          //               decoration: BoxDecoration(
          //                 color: Colors.white24,
          //                 borderRadius: BorderRadius.circular(16),
          //               ),
          //               child: Row(
          //                 children: [
          //                   const Icon(Icons.email, color: Colors.white),
          //                   const SizedBox(width: 8),
          //                   Expanded(
          //                     child: InkWell(
          //                       onTap: () {
          //                         final email = loans[0]["email"];
          //                         launchUrl(Uri.parse("mailto:$email"));
          //                       },
          //                       child: Text(
          //                         loans[0]["email"],
          //                         style: const TextStyle(
          //                           color: Colors.white,
          //                           fontWeight: FontWeight.w600,
          //                         ),
          //                         overflow: TextOverflow.ellipsis,
          //                       ),
          //                     ),
          //                   ),
          //                 ],
          //               ),
          //             ),
          //           ),
          //           const SizedBox(width: 12),
          //           Expanded(
          //             child: Container(
          //               padding: const EdgeInsets.all(12),
          //               decoration: BoxDecoration(
          //                 color: Colors.white24,
          //                 borderRadius: BorderRadius.circular(16),
          //               ),
          //               child: Row(
          //                 children: [
          //                   const Icon(Icons.vpn_key, color: Colors.white),
          //                   const SizedBox(width: 8),
          //                   Expanded(
          //                     child: Text(
          //                       loans[0]["productKey"],
          //                       style: const TextStyle(
          //                         color: Colors.white,
          //                         fontWeight: FontWeight.w600,
          //                       ),
          //                       overflow: TextOverflow.ellipsis,
          //                     ),
          //                   ),
          //                   IconButton(
          //                     icon: const Icon(Icons.copy, color: Colors.white70, size: 18),
          //                     onPressed: () {
          //                       Clipboard.setData(
          //                         ClipboardData(text: loans[0]["productKey"]),
          //                       );
          //                       ScaffoldMessenger.of(context).showSnackBar(
          //                         const SnackBar(content: Text("Product key copied")),
          //                       );
          //                     },
          //                   ),
          //                 ],
          //               ),
          //             ),
          //           ),
          //         ],
          //       ),
          //
          //       const SizedBox(height: 16),
          //
          //       // ✅ Loan Progress
          //       Text("Total Loan: ₹${loans[0]["total"]}",
          //           style: const TextStyle(color: Colors.white70)),
          //       Text("Remaining: ₹${loans[0]["remaining"]}",
          //           style: const TextStyle(color: Colors.white70)),
          //       const SizedBox(height: 12),
          //       LinearProgressIndicator(
          //         value: (loans[0]["total"] - loans[0]["remaining"]) /
          //             (loans[0]["total"] == 0 ? 1 : loans[0]["total"]),
          //         backgroundColor: Colors.white24,
          //         color: Colors.white,
          //         minHeight: 8,
          //         borderRadius: BorderRadius.circular(10),
          //       ),
          //     ],
          //   ),
          // ),

          // Container(
          //     width: double.infinity,
          //     padding: const EdgeInsets.all(20),
          //     decoration: BoxDecoration(
          //       gradient: LinearGradient(
          //         colors: [AppColors.primary, AppColors.primary.withOpacity(0.7)],
          //         begin: Alignment.topLeft,
          //         end: Alignment.bottomRight,
          //       ),
          //       borderRadius: const BorderRadius.only(
          //         bottomLeft: Radius.circular(30),
          //         bottomRight: Radius.circular(30),
          //       ),
          //     ),
          //     child: Column(
          //       crossAxisAlignment: CrossAxisAlignment.start,
          //       children: [
          //         Row(
          //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
          //           crossAxisAlignment: CrossAxisAlignment.center,
          //           children: [
          //             Expanded(
          //               child: Text(
          //                 loans[0]["title"].toString().toUpperCase(),
          //                 style: AppTextStyles.heading1.copyWith(color: Colors.white),
          //                 overflow: TextOverflow.ellipsis,
          //               ),
          //             ),
          //             TextButton.icon(
          //               style: TextButton.styleFrom(
          //                 foregroundColor: Colors.white,
          //                 backgroundColor: Colors.white24,
          //                 shape: RoundedRectangleBorder(
          //                   borderRadius: BorderRadius.circular(20),
          //                 ),
          //                 padding:
          //                 const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          //               ),
          //               icon: Icon(
          //                 loans[0]["isBlocked"] == 0 ? Icons.lock_open : Icons.lock,
          //                 color: Colors.white,
          //               ),
          //               label: Text(
          //                 loans[0]["isBlocked"] == 0 ? "Lock" : "Un Lock",
          //                 style: const TextStyle(
          //                     color: Colors.white, fontWeight: FontWeight.w600),
          //               ),
          //               onPressed: () {
          //                 _toggleAppLock(loans[0]["id"], 0);
          //               },
          //             ),
          //           ],
          //         ),
          //         const SizedBox(height: 12),
          //
          //         // ✅ Customer details
          //         Text("Email: ${loans[0]["email"]}",
          //             style: const TextStyle(color: Colors.white70)),
          //         Text("Product Key: ${loans[0]["productKey"]}",
          //             style: const TextStyle(color: Colors.white70)),
          //
          //         const SizedBox(height: 8),
          //
          //         // ✅ Loan details
          //         Text("Total Loan: ₹${loans[0]["total"]}",
          //             style: const TextStyle(color: Colors.white70)),
          //         Text("Remaining: ₹${loans[0]["remaining"]}",
          //             style: const TextStyle(color: Colors.white70)),
          //
          //         const SizedBox(height: 16),
          //         LinearProgressIndicator(
          //           value: (loans[0]["total"] - loans[0]["remaining"]) /
          //               (loans[0]["total"] == 0 ? 1 : loans[0]["total"]),
          //           backgroundColor: Colors.white24,
          //           color: Colors.white,
          //           minHeight: 8,
          //           borderRadius: BorderRadius.circular(10),
          //         ),
          //       ],
          //     ),
          //   ),


              const SizedBox(height: 20),

              // Timeline Installments
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: loans[0]["months"].length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = loans[0]["months"][index];
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Timeline Dot
                        Column(
                          children: [
                            CircleAvatar(
                              radius: 10,
                              backgroundColor: item["status"] == "Paid"
                                  ? Colors.green
                                  : AppColors.primary,
                            ),
                            if (index != loans[0]["months"].length - 1)
                              Container(
                                width: 2,
                                height: 50,
                                color: Colors.grey.shade300,
                              ),
                          ],
                        ),
                        const SizedBox(width: 16),

                        // Installment Info
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black12,
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item["month"], style: AppTextStyles.heading2),
                                    const SizedBox(height: 4),
                                    Text("₹ ${item["amount"]}", style: AppTextStyles.cardSubtitle),
                                  ],
                                ),
                                item["status"] == "Paid"
                                    ? Chip(
                                  label: const Text("Paid", style: TextStyle(color: Colors.white)),
                                  backgroundColor: Colors.green,
                                )
                                    : ElevatedButton(
                                  onPressed: () => _markAsPaid(0, index, item['installment_id'], item['id']),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    shape: const StadiumBorder(),
                                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                                  ),
                                  child: const Text("Pay", style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 7),
            ],
          ),
        ),
      ),
    );
  }
}