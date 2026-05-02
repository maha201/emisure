// import 'dart:convert';
//
// import 'package:flutter/material.dart';
// import 'package:security_app/features/dealer_dashboard/customer/customerDetail.dart';
// import 'package:shared_preferences/shared_preferences.dart' show SharedPreferences;
// import '../../../core/constants/constants.dart';
// import '../../../core/theme/app_colors.dart';
// import '../../../core/theme/app_text_styles.dart';
// import 'create_installment.dart';
// import 'package:http/http.dart' as http;
// class ActiveLoansScreen extends StatefulWidget {
//   const ActiveLoansScreen({super.key});
//
//   @override
//   State<ActiveLoansScreen> createState() => _ActiveLoansScreenState();
// }
//
// class _ActiveLoansScreenState extends State<ActiveLoansScreen> {
//
//   @override
//   void initState() {
//     // TODO: implement initState
//     super.initState();
//     //fetchProfile();
//   }
//
//   @override
//   void dispose() {
//     // TODO: implement dispose
//     super.dispose();
//   }
//
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       extendBodyBehindAppBar: true,
//       appBar: AppBar(
//         elevation: 0,
//         backgroundColor: Colors.transparent,
//         title: const Text("Active Loans", style: TextStyle(color: Colors.white)),
//         centerTitle: true,
//       ),
//       body: Container(
//         width: double.infinity,
//         height: double.infinity,
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             colors: [AppColors.backgroundTop, AppColors.backgroundBottom],
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//           ),
//         ),
//         child: SafeArea(
//           child: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//             child: ListView(
//               children: [
//                 _buildLoanCard(
//                   context,
//                   customer: "Ramesh Kumar",
//                   amount: "₹10,000",
//                   dueDate: "2025-09-15",
//                   status: "Active",
//                   onTap: (){
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(builder: (_) => const CustomerDetail()),
//                     );
//                   },
//                 ),
//                 const SizedBox(height: 16),
//                 _buildLoanCard(
//                   context,
//                   customer: "Priya Sharma",
//                   amount: "₹5,000",
//                   dueDate: "2025-09-20",
//                   status: "Overdue",
//                   onTap: (){},
//                 ),
//                 const SizedBox(height: 16),
//                 _buildLoanCard(
//                   context,
//                   customer: "Anand Singh",
//                   amount: "₹8,000",
//                   dueDate: "2025-10-01",
//                   status: "Active",
//                   onTap: (){},
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildLoanCard(
//       BuildContext context, {
//         required String customer,
//         required String amount,
//         required String dueDate,
//         required String status,
//         required void Function()? onTap,
//       }) {
//     return CustomPaint(
//       painter: TicketCardPainter(status: status),
//       child: GestureDetector(
//         onTap: (){
//           onTap!();
//         },
//         child: Container(
//           padding: const EdgeInsets.all(16),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // Header: Name + Status
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Text(customer,
//                       style: AppTextStyles.cardTitle.copyWith(fontSize: 18)),
//                   Container(
//                     padding:
//                     const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//                     decoration: BoxDecoration(
//                       color: status == "Overdue"
//                           ? Colors.red.withOpacity(0.2)
//                           : Colors.green.withOpacity(0.2),
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: Text(
//                       status,
//                       style: TextStyle(
//                         fontWeight: FontWeight.bold,
//                         color: status == "Overdue" ? Colors.red : Colors.green,
//                         fontSize: 12,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 12),
//               // Details
//               _buildDetailRow(Icons.currency_rupee, "Amount: $amount"),
//               const SizedBox(height: 6),
//               _buildDetailRow(Icons.date_range, "Due Date: $dueDate"),
//               const SizedBox(height: 6),
//               _buildDetailRow(Icons.receipt_long, "Loan ID: #LOAN12345"),
//               const SizedBox(height: 12),
//
//               // Perforated line effect
//               Row(
//                 children: List.generate(
//                     40,
//                         (index) => Expanded(
//                       child: Container(
//                         height: 1,
//                         color: index % 2 == 0
//                             ? Colors.grey.shade400
//                             : Colors.transparent,
//                       ),
//                     )),
//               ),
//               const SizedBox(height: 12),
//               // Small “Pay Installment” button
//               // Align(
//               //   alignment: Alignment.centerRight,
//               //   child: SizedBox(
//               //     height: 36,
//               //     child: ElevatedButton.icon(
//               //       onPressed: () {
//               //         Navigator.push(
//               //           context,
//               //           MaterialPageRoute(builder: (_) => const CreateInstallmentPage()),
//               //         );
//               //         // Navigate to create installment for this loan
//               //       },
//               //       icon: const Icon(Icons.payment, size: 18, color: Colors.white),
//               //       label: const Text(
//               //         "Create Installment",
//               //         style: TextStyle(color: Colors.white, fontSize: 14),
//               //       ),
//               //       style: ElevatedButton.styleFrom(
//               //         backgroundColor: AppColors.primary,
//               //         padding:
//               //         const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
//               //         shape: RoundedRectangleBorder(
//               //           borderRadius: BorderRadius.circular(14),
//               //         ),
//               //         elevation: 2,
//               //       ),
//               //     ),
//               //   ),
//               // ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildDetailRow(IconData icon, String text) {
//     return Row(
//       children: [
//         Icon(icon, color: AppColors.primary, size: 18),
//         const SizedBox(width: 8),
//         Text(text, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 14)),
//       ],
//     );
//   }
// }
//
// class TicketCardPainter extends CustomPainter {
//   final String status;
//   TicketCardPainter({required this.status});
//
//   @override
//   void paint(Canvas canvas, Size size) {
//     final paint = Paint()..color = Colors.white;
//     final rect = Rect.fromLTWH(0, 0, size.width, size.height);
//     final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(20));
//     canvas.drawRRect(rrect, paint);
//
//     // Perforated circles on left and right edges
//     final circlePaint = Paint()..color = Colors.grey.shade300;
//     for (double y = 20; y < size.height - 20; y += 16) {
//       canvas.drawCircle(Offset(0, y), 4, circlePaint);
//       canvas.drawCircle(Offset(size.width, y), 4, circlePaint);
//     }
//
//     // Optional: top gradient based on status
//     final gradient = LinearGradient(
//       colors: status == "Overdue"
//           ? [Colors.red.shade300, Colors.red.shade100]
//           : [Colors.green.shade300, Colors.green.shade100],
//       begin: Alignment.topLeft,
//       end: Alignment.topRight,
//     );
//     final topRect = Rect.fromLTWH(0, 0, size.width, 40);
//     final topPaint = Paint()..shader = gradient.createShader(topRect);
//     canvas.drawRect(topRect, topPaint);
//   }
//
//   @override
//   bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
// }
