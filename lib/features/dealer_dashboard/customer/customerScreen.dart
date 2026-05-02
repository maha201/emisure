import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:security_app/core/constants/constants.dart';
import 'package:security_app/features/dealer_dashboard/dashboard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/navigator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import 'customerDetail.dart';

class CustomerScreen extends StatefulWidget {
  const CustomerScreen({super.key});

  @override
  State<CustomerScreen> createState() => _CustomerScreenState();
}

class _CustomerScreenState extends State<CustomerScreen> {
  final TextEditingController searchController = TextEditingController();
  String selectedTab = "Upcoming Dues";

  Map<String, dynamic>? _customerData;
  bool _isLoading = false;

  ScrollController _scrollController = ScrollController();
  int _currentPage = 1;
  bool _isLoadingMore = false;
  bool _hasMore = true;

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  Future<Map<String, dynamic>?> filterCustomer({
    required String filter,
    int page = 1,
  }) async {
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
        Uri.parse(filter),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "retail_shop_id": retailShopId,
          "page": page,
        }),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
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
    super.initState();
    inializeData();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200 &&
          !_isLoadingMore &&
          _hasMore) {
        loadMoreData();
      }
    });
  }

  Future<void> inializeData() async {
    setState(() {
      _isLoading = true;
      _currentPage = 1;
      _hasMore = true;
    });

    final String filterUrl = (selectedTab == "Pending Dues")
        ? ApiConstants.pendingDues
        : ApiConstants.upcomingDues;

    final result = await filterCustomer(filter: filterUrl, page: _currentPage);

    setState(() {
      _isLoading = false;
      _customerData = result;
    });
  }

  Future<void> loadMoreData() async {
    if (_isLoadingMore || !_hasMore) return;

    setState(() => _isLoadingMore = true);
    _currentPage++;

    final String filterUrl = (selectedTab == "Pending Dues")
        ? ApiConstants.pendingDues
        : ApiConstants.upcomingDues;

    final result = await filterCustomer(filter: filterUrl, page: _currentPage);

    if (result != null &&
        result['status'] == "success" &&
        (result['data']['payment_details'] as List).isNotEmpty) {
      setState(() {
        (_customerData!['data']['payment_details'] as List)
            .addAll(result['data']['payment_details']);
        if ((result['data']['payment_details'] as List).length < 10) {
          _hasMore = false;
        }
      });
    } else {
      setState(() => _hasMore = false);
    }

    setState(() => _isLoadingMore = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Customers", style: TextStyle(color: Colors.white)),
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () {
              FadePageRoute(destination: DashboardScreen()).navigate(context);
            }),
        centerTitle: true,
      ),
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
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 350,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildTabButton("Upcoming Dues"),
                        _buildTabButton("Pending Dues"),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  Expanded(
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : selectedTab == 'Upcoming Dues'
                        ? _buildCustomerList()
                        : _buildCustomerList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerList() {
    if (_customerData == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final status = _customerData!['status'];
    final List<dynamic> customers =
        _customerData!['data']?['payment_details'] ?? [];

    if (status != "success" || customers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 10.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Text(
                "No Dues 🎉",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                "All installments are cleared.\nGreat job staying on track!",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      itemCount: customers.length + (_isLoadingMore || _hasMore ? 1 : 0),
      physics: const AlwaysScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        if (index == customers.length) {
          if (_hasMore) {
            return const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            );
          } else {
            return const Padding(
              padding: EdgeInsets.all(12),
              child: Center(
                child: Text("No more records",
                    style: TextStyle(color: Colors.grey)),
              ),
            );
          }
        }

        final customer = customers[index];
        final installment = customer['installment'] ?? {};

        return InkWell(
          onTap: () {
            final int installmentId = installment['id'];
            FadePageRoute(
              destination: CustomerDetail(installmentId: installmentId),
            ).navigate(context);
          },
          child: Card(
            margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
            color: Colors.white,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [Color(0xFFEEF2F3), Color(0xFFD9E4EC)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          (installment['name'] ?? "?")[0].toUpperCase(),
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          (installment['name'] ?? "Unknown").toUpperCase(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _infoTile("EMI Amount", "₹${customer['emi_amount']}"),
                      _infoTile("Pay Date", customer['payment_date']),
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

  Widget _infoTile(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(height: 4),
        Text(value,
            style:
            const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildTabButton(String title) {
    final bool isActive = selectedTab == title;
    return GestureDetector(
      onTap: () async {
        setState(() {
          selectedTab = title;
          _isLoading = true;
          _currentPage = 1;
          _hasMore = true;
        });

        final String filterUrl = (selectedTab == "Pending Dues")
            ? ApiConstants.pendingDues
            : ApiConstants.upcomingDues;

        final result = await filterCustomer(filter: filterUrl, page: _currentPage);

        setState(() {
          _isLoading = false;
          _customerData = result;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.black,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
