import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:security_app/core/constants/constants.dart';
import 'package:security_app/features/dealer_dashboard/customer/customerDetail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import '../../../core/constants/navigator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../dashboard_screen.dart';

class CreateInstallmentPage extends StatefulWidget {
  const CreateInstallmentPage({super.key});

  @override
  State<CreateInstallmentPage> createState() => _CreateInstallmentPageState();
}

class _CreateInstallmentPageState extends State<CreateInstallmentPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _imeiController = TextEditingController();
  final TextEditingController _emiAmountController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  String? _selectedEmiMonths;
  bool _isLoading = false;

  final List<String> emiMonths = [
    "3 Months",
    "6 Months",
    "9 Months",
    "12 Months",
    "18 Months",
    "24 Months",
  ];

  // Future<void> _submitInstallment() async {
  //   if (!_formKey.currentState!.validate()) return;
  //
  //   setState(() => _isLoading = true);
  //
  //   try {
  //     final prefs = await SharedPreferences.getInstance();
  //     final token = prefs.getString('token') ?? '';
  //     final retailShopString = prefs.getString('userData') ?? '';
  //
  //     print("RAW retailShopString => $retailShopString");
  //     print("RAW token => $token");
  //
  //     if (retailShopString.isEmpty) {
  //       _showSnack("No retail shop data found!", Colors.red);
  //       return;
  //     }
  //
  //     final Map<String, dynamic> data = jsonDecode(retailShopString);
  //     print("Decoded DATA => $data");
  //
  //     // Make sure retail_shops exists and is a list
  //     if (data['retail_shops'] == null || data['retail_shops'] is! List) {
  //       _showSnack("Retail shops missing or invalid!", Colors.red);
  //       return;
  //     }
  //
  //     final List<dynamic> retailShops = data['retail_shops'];
  //     print("Retail Shops LIST => $retailShops");
  //
  //     if (retailShops.isEmpty) {
  //       _showSnack("No retail shop found inside data!", Colors.red);
  //       return;
  //     }
  //
  //     // Get ID safely
  //     final retailShop = retailShops.first as Map<String, dynamic>;
  //     final retailShopId = retailShop['id'];
  //     print("✅ retailShopId => $retailShopId");
  //
  //     final body = {
  //       "retail_shop_id": retailShopId,
  //       "name": _nameController.text.trim(),
  //       "address": _addressController.text.trim(),
  //       "email": _emailController.text.trim(),
  //       "imei": _imeiController.text.trim(),
  //       "emi_amount": _emiAmountController.text.trim(),
  //       "emi_months": _selectedEmiMonths?.split(" ").first ?? "",
  //       "device_id": "dummy_device_123",
  //       "phone": _phoneController.text.trim(),
  //     };
  //
  //     print("Request Body => $body");
  //     final api = ApiConstants.createInstallment.toString();
  //     final url = Uri.parse(
  //       api
  //       //"https://cabletv.cloud/mobile_emi/api/v1/retail-shop/installment/create",
  //     );
  //
  //     final response = await http.post(
  //       url,
  //       headers: {
  //         "Authorization": "Bearer $token",
  //         "Content-Type": "application/json",
  //       },
  //       body: jsonEncode(body),
  //     );
  //
  //     print("Response Status => ${response.statusCode}");
  //     print("Response Body => ${response.body}");
  //
  //     if (response.statusCode == 200 || response.statusCode == 201) {
  //       _showSnack("Installment created successfully!", Colors.green);
  //       _formKey.currentState!.reset();
  //
  //       setState(() => _selectedEmiMonths = null);
  //       //here response la iruntha vara istallment_id ah eduthu intha page ku navigate pannu
  //       // FadePageRoute(
  //       //   destination: CustomerDetail(installmentId: ,),
  //       // ).navigate(context);
  //       // Future.delayed(const Duration(milliseconds: 100), () {
  //       //   if (mounted) {
  //       //     Navigator.pushReplacementNamed(context, "/dashboard");
  //       //   }
  //       // });
  //     } else {
  //       final resBody = jsonDecode(response.body);
  //       _showSnack(
  //         "Failed: ${resBody['message'] ?? 'Unknown error'}",
  //         Colors.red,
  //       );
  //     }
  //   } catch (e, st) {
  //     print("❌ ERROR => $e");
  //     print("❌ STACKTRACE => $st");
  //     _showSnack("Error: $e", Colors.red);
  //   } finally {
  //     setState(() => _isLoading = false);
  //   }
  // }

  Future<void> _submitInstallment() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // 🔹 Load SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final rawUserData = prefs.getString('userData') ?? '';

      if (rawUserData.isEmpty) {
        _showSnack("No retail shop data found!", Colors.red);
        return;
      }

      final decodedData = jsonDecode(rawUserData);
      final retailShops = decodedData['retail_shops'];

      if (retailShops == null || retailShops is! List || retailShops.isEmpty) {
        _showSnack("No valid retail shop found!", Colors.red);
        return;
      }

      final retailShopId = (retailShops.first as Map<String, dynamic>)['id'];
      debugPrint("✅ RetailShopId => $retailShopId");

      // 🔹 Prepare request body
      final body = {
        "retail_shop_id": retailShopId,
        "name": _nameController.text.trim(),
        "address": _addressController.text.trim(),
        "email": _emailController.text.trim(),
        "imei": _imeiController.text.trim(),
        "emi_amount": _emiAmountController.text.trim(),
        "emi_months": _selectedEmiMonths?.split(" ").first ?? "",
        "device_id": "dummy_device_123",
        "phone": _phoneController.text.trim(),
      };

      debugPrint("📦 Request Body => $body");

      // 🔹 API call
      final response = await http.post(
        Uri.parse(ApiConstants.createInstallment),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode(body),
      );

      debugPrint("🔹 Response Status => ${response.statusCode}");
      debugPrint("🔹 Response Body => ${response.body}");

      final resBody = jsonDecode(response.body);

      print('resBody');
      print(resBody);
      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSnack("Installment created successfully!", Colors.green);

        // Reset form
        _formKey.currentState!.reset();
        setState(() => _selectedEmiMonths = null);

        // 🔹 Navigate using installmentId if present
        final installmentId = resBody['data']?['installment_id'];

        if (installmentId != null) {
          FadePageRoute(
            destination: CustomerDetail(installmentId: installmentId),
          ).navigate(context);
        } else {
          Navigator.pushReplacementNamed(context, "/dashboard");
        }
      } else {
        _showSnack(
          "Failed: ${resBody['message'] ?? 'Unknown error'}",
          Colors.red,
        );
      }
    } catch (e, st) {
      debugPrint("❌ ERROR => $e\n$st");
      _showSnack("Something went wrong, please try again.", Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  Widget _fieldTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 3),
          const Text(
            "*",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }
  InputDecoration _inputDecorationd(String hintText) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: AppTextStyles.form,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      errorStyle: TextStyle(
        color: Colors.red.shade700,
        fontWeight: FontWeight.w500,
        backgroundColor: Colors.red.shade50, // very light
      ),
    );
  }


  InputDecoration _inputDecoration(String hintText) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: AppTextStyles.form,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      errorStyle: TextStyle(
        color: Colors.red.shade700,
        fontWeight: FontWeight.w500,
        backgroundColor: Colors.red.shade50, // very light
      ),
    );
  }

  final List<Map<String, dynamic>> loans = [

  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Create Installment",
          style: TextStyle(color: Colors.white),
        ),
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () {
              FadePageRoute(
                destination: DashboardScreen(),
              ).navigate(context);
            }
        ),
        centerTitle: true,
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.backgroundTop, AppColors.backgroundBottom],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Fill details to create installment",
                    style: AppTextStyles.heading.copyWith(
                      fontSize: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Name
                  _fieldTitle("Customer Name", Icons.person),
                  TextFormField(
                    controller: _nameController,
                    decoration: _inputDecoration('Enter Customer Name'),
                    validator:
                        (v) => v!.isEmpty ? "Please enter customer name" : null,
                  ),
                  const SizedBox(height: 16),

                  // Address
                  _fieldTitle("Address", Icons.home),
                  TextFormField(
                    controller: _addressController,
                    decoration: _inputDecoration('Enter your address'),
                    validator:
                        (v) => v!.isEmpty ? "Please enter address" : null,
                  ),
                  const SizedBox(height: 16),

                  // Email
                  _fieldTitle("Email", Icons.email),
                  TextFormField(
                    controller: _emailController,
                    decoration: _inputDecoration('Enter your email'),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.isEmpty) return "Please enter email";
                      final emailRegex = RegExp(
                        r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$",
                      );
                      if (!emailRegex.hasMatch(v)) return "Enter valid email";
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Phone
                  _fieldTitle("Phone Number", Icons.phone),
                  TextFormField(
                    controller: _phoneController,
                    decoration: _inputDecoration('Enter your phone number'),
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return "Please enter phone number";
                      }
                      if (v.length != 10) {
                        return "Phone must be 10 digits";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // IMEI
                  _fieldTitle("Device IMEI", Icons.devices),
                  TextFormField(
                    controller: _imeiController,
                    decoration: _inputDecoration('Enter Device IMEI number'),
                    validator:
                        (v) => v!.isEmpty ? "Please enter IMEI number" : null,
                  ),
                  const SizedBox(height: 16),

                  // EMI Amount
                  _fieldTitle("EMI Amount", Icons.attach_money),
                  TextFormField(
                    controller: _emiAmountController,
                    decoration: _inputDecoration('Enter EMI Amount'),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return "Please enter EMI amount";
                      }
                      if (double.tryParse(v) == null) {
                        return "Enter valid number";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // EMI Months Dropdown
                  _fieldTitle("Select EMI Months", Icons.calendar_today),
                  DropdownButtonFormField2<String>(
                    decoration: _inputDecorationd('Select EMI Months'),
                    value: _selectedEmiMonths,

                    isExpanded: true,
                    items:
                        emiMonths.map((month) {
                          return DropdownMenuItem<String>(
                            value: month,
                            child: Text(month),
                          );
                        }).toList(),
                    onChanged:
                        (val) => setState(() {
                          _selectedEmiMonths = val;
                        }),
                    validator:
                        (v) => v == null ? "Please select EMI months" : null,
                    dropdownStyleData: DropdownStyleData(
                      maxHeight: 200,
                      offset: Offset(0.0, 0.10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white, width: 1),
                      ),
                    ),
                  ),
                  SizedBox(height: 30),
                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submitInstallment,
                      style: ButtonStyle(
                        padding: WidgetStateProperty.all<EdgeInsets>(
                          EdgeInsets.zero,
                        ),
                        shape: WidgetStateProperty.all<RoundedRectangleBorder>(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        backgroundColor: WidgetStateProperty.resolveWith<
                          Color
                        >((states) {
                          if (states.contains(WidgetState.disabled)) {
                            return AppColors
                                .primary; // keep same color even when disabled
                          }
                          return AppColors.primary;
                        }),
                        foregroundColor: WidgetStateProperty.all<Color>(
                          Colors.white,
                        ), // keep text white
                      ),
                      child: Center(
                        child:
                            _isLoading
                                ? Text(
                                  'Creating Installment....',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                )
                                : const Text(
                                  "Create Installment",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

}
