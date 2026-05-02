// // filename: main.dart
// // A single-file Flutter app that mimics an EMI dealer app (Emi Sathi-style)
// // with upgraded UI/UX. Flows: Login -> Dashboard -> Customers -> Details,
// // Add Customer/Loan, Payments, Profile (theme + logout). Dummy data included.
// // No external packages. Null-safety enabled.
//
// import 'dart:ui';
//
// import 'package:flutter/material.dart';
// import 'dart:math';
//
// void main() {
//   runApp(const EmiSathiApp());
// }
//
//
//
// /// #### ROOT APP ####
// class EmiSathiApp extends StatefulWidget {
//   const EmiSathiApp({Key? key}) : super(key: key);
//
//   @override
//   State<EmiSathiApp> createState() => _EmiSathiAppState();
// }
//
// class _EmiSathiAppState extends State<EmiSathiApp> {
//   final AppState _state = AppState.withDummyData();
//
//   @override
//   Widget build(BuildContext context) {
//     return AppStateScope(
//       state: _state,
//       child: AnimatedBuilder(
//         animation: _state,
//         builder: (context, _) {
//           final themeMode = _state.isDarkMode ? ThemeMode.dark : ThemeMode.light;
//           return MaterialApp(
//             debugShowCheckedModeBanner: false,
//             title: 'Emi Sathi Dealer',
//             themeMode: themeMode,
//             theme: ThemeData(
//               useMaterial3: true,
//               colorScheme: _lightColorScheme,
//               visualDensity: VisualDensity.adaptivePlatformDensity,
//               inputDecorationTheme: const InputDecorationTheme(
//                 border: OutlineInputBorder(),
//               ),
//             ),
//             darkTheme: ThemeData(
//               useMaterial3: true,
//               colorScheme: _darkColorScheme,
//               visualDensity: VisualDensity.adaptivePlatformDensity,
//               inputDecorationTheme: const InputDecorationTheme(
//                 border: OutlineInputBorder(),
//               ),
//             ),
//             initialRoute: _state.session == null ? LoginScreen.route : Shell.route,
//             routes: {
//               LoginScreen.route: (_) => const LoginScreen(),
//               Shell.route: (_) => const Shell(),
//               AddCustomerScreen.route: (_) => const AddCustomerScreen(),
//               AddLoanScreen.route: (_) => const AddLoanScreen(),
//             },
//             onGenerateRoute: (settings) {
//               if (settings.name == CustomerDetailScreen.route &&
//                   settings.arguments is String) {
//                 final id = settings.arguments as String;
//                 return MaterialPageRoute(
//                   builder: (_) => CustomerDetailScreen(customerId: id),
//                 );
//               }
//               return null;
//             },
//           );
//         },
//       ),
//     );
//   }
// }
//
// /// #### SIMPLE APP STATE / REPOSITORY ####
// class AppState extends ChangeNotifier {
//   AppState();
//
//   bool isDarkMode = false;
//
//   Session? session;
//   final List<Customer> customers = [];
//   final List<Payment> payments = [];
//
//   // ---- Session & Theme
//   void toggleTheme() {
//     isDarkMode = !isDarkMode;
//     notifyListeners();
//   }
//
//   bool login({required String phone, required String password}) {
//     // Dummy creds
//     if ((phone == '9999999999' && password == 'dealer@123') ||
//         (phone == '8888888888' && password == 'demo@123')) {
//       session = Session(
//         dealerName: 'Apex Mobiles',
//         phone: phone,
//       );
//       notifyListeners();
//       return true;
//     }
//     return false;
//   }
//
//   void logout() {
//     session = null;
//     notifyListeners();
//   }
//
//   // ---- Data Ops
//   void addCustomer(Customer c) {
//     customers.add(c);
//     notifyListeners();
//   }
//
//   void addLoan(String customerId, Loan loan) {
//     final c = customers.firstWhere((e) => e.id == customerId);
//     c.loans.add(loan);
//     notifyListeners();
//   }
//
//   void recordPayment({
//     required String customerId,
//     required String loanId,
//     required String installmentId,
//     required double amount,
//     required DateTime date,
//   })
//   {
//     final c = customers.firstWhere((e) => e.id == customerId);
//     final loan = c.loans.firstWhere((l) => l.id == loanId);
//     final emi = loan.installments.firstWhere((i) => i.id == installmentId);
//     emi.paidAmount += amount.clamp(0, emi.amountDue - emi.paidAmount);
//     final p = Payment(
//       id: _id(),
//       customerId: customerId,
//       loanId: loanId,
//       installmentId: installmentId,
//       amount: amount,
//       date: date,
//     );
//     payments.insert(0, p);
//     notifyListeners();
//   }
//
//   void toggleDeviceLock(String customerId, String loanId, bool locked) {
//     final c = customers.firstWhere((e) => e.id == customerId);
//     final loan = c.loans.firstWhere((l) => l.id == loanId);
//     loan.deviceLocked = locked;
//     notifyListeners();
//   }
//
//   // ---- Aggregates
//   int get activeLoans =>
//       customers.fold(0, (sum, c) => sum + c.loans.where((l) => !l.isClosed).length);
//
//   int get overdueInstallments {
//     final today = DateTime.now();
//     int count = 0;
//     for (final c in customers) {
//       for (final l in c.loans) {
//         for (final i in l.installments) {
//           if (i.dueDate.isBefore(DateUtils.dateOnly(today)) && !i.isFullyPaid) {
//             count++;
//           }
//         }
//       }
//     }
//     return count;
//   }
//
//   double get todayCollections {
//     final today = DateUtils.dateOnly(DateTime.now());
//     return payments
//         .where((p) => DateUtils.dateOnly(p.date) == today)
//         .fold(0.0, (sum, p) => sum + p.amount);
//   }
//
//   // ---- Dummy data
//   AppState.withDummyData() {
//     final rand = Random(42);
//     final names = [
//       'Ravi Kumar',
//       'Priya Singh',
//       'Amit Sharma',
//       'Neha Gupta',
//       'Vikram Rao',
//       'Kiran Patel',
//       'Anita Desai',
//       'Sanjay Verma'
//     ];
//     for (var i = 0; i < names.length; i++) {
//       final c = Customer(
//         id: _id(),
//         name: names[i],
//         phone: '98${rand.nextInt(99999999).toString().padLeft(8, '0')}',
//         address: 'Street ${rand.nextInt(200)}, City',
//         createdAt: DateTime.now().subtract(Duration(days: rand.nextInt(600))),
//         loans: [],
//       );
//       // each customer 0..2 loans
//       final loanCount = rand.nextInt(3);
//       for (var l = 0; l < loanCount; l++) {
//         final principal = (rand.nextInt(20) + 5) * 1000; // 5k..25k
//         final tenure = [6, 9, 12].elementAt(rand.nextInt(3));
//         final monthly = (principal / tenure) + rand.nextInt(300);
//         final start = DateTime.now().subtract(Duration(days: rand.nextInt(540)));
//         final installments = <EmiInstallment>[];
//         for (var m = 0; m < tenure; m++) {
//           final due = DateTime(start.year, start.month + m + 1, 5);
//           final paid = rand.nextBool()
//               ? (monthly * [0, 1].elementAt(rand.nextInt(2)))
//               : 0.0;
//           installments.add(EmiInstallment(
//             id: _id(),
//             number: m + 1,
//             dueDate: due,
//             amountDue: monthly.roundToDouble(),
//             paidAmount: paid.toDouble(),
//           ));
//         }
//         final deviceLock = rand.nextBool() && rand.nextBool();
//         final loan = Loan(
//           id: _id(),
//           productName: ['Vivo Y200', 'Samsung A15', 'Redmi 13C', 'Realme Narzo']
//               .elementAt(rand.nextInt(4)),
//           principal: principal.toDouble(),
//           tenureMonths: tenure,
//           startDate: start,
//           installments: installments,
//           deviceLocked: deviceLock,
//         );
//         c.loans.add(loan);
//       }
//       customers.add(c);
//     }
//
//     // seed some payments history
//     for (var i = 0; i < 12; i++) {
//       final customer = customers[rand.nextInt(customers.length)];
//       if (customer.loans.isEmpty) continue;
//       final loan = customer.loans[rand.nextInt(customer.loans.length)];
//       final dueList = loan.installments.where((e) => !e.isFullyPaid).toList();
//       if (dueList.isEmpty) continue;
//       final inst = dueList[rand.nextInt(dueList.length)];
//       final date = DateTime.now().subtract(Duration(days: rand.nextInt(30)));
//       final amount = min(500 + rand.nextInt(1500), (inst.amountDue - inst.paidAmount)).toDouble();
//       payments.add(Payment(
//         id: _id(),
//         customerId: customer.id,
//         loanId: loan.id,
//         installmentId: inst.id,
//         amount: amount,
//         date: date,
//       ));
//       inst.paidAmount += amount;
//     }
//   }
// }
//
// String _id() => UniqueKey().toString();
//
// class Session {
//   final String dealerName;
//   final String phone;
//   Session({required this.dealerName, required this.phone});
// }
//
// /// #### ENTITIES ####
// class Customer {
//   final String id;
//   final String name;
//   final String phone;
//   final String address;
//   final DateTime createdAt;
//   final List<Loan> loans;
//
//   Customer({
//     required this.id,
//     required this.name,
//     required this.phone,
//     required this.address,
//     required this.createdAt,
//     required this.loans,
//   });
//
//   int get openLoans => loans.where((l) => !l.isClosed).length;
// }
//
// class Loan {
//   final String id;
//   final String productName;
//   final double principal;
//   final int tenureMonths;
//   final DateTime startDate;
//   final List<EmiInstallment> installments;
//   bool deviceLocked;
//
//   Loan({
//     required this.id,
//     required this.productName,
//     required this.principal,
//     required this.tenureMonths,
//     required this.startDate,
//     required this.installments,
//     this.deviceLocked = false,
//   });
//
//   double get totalDue => installments.fold(0.0, (s, i) => s + i.amountDue);
//   double get totalPaid => installments.fold(0.0, (s, i) => s + i.paidAmount);
//   bool get isClosed => installments.every((e) => e.isFullyPaid);
//   int get remainingInstallments => installments.where((e) => !e.isFullyPaid).length;
// }
//
// class EmiInstallment {
//   final String id;
//   final int number;
//   final DateTime dueDate;
//   final double amountDue;
//   double paidAmount;
//
//   EmiInstallment({
//     required this.id,
//     required this.number,
//     required this.dueDate,
//     required this.amountDue,
//     this.paidAmount = 0.0,
//   });
//
//   bool get isFullyPaid => paidAmount >= amountDue - 0.01;
//   double get pending => max(0, amountDue - paidAmount);
//   bool get isOverdue =>
//       dueDate.isBefore(DateUtils.dateOnly(DateTime.now())) && !isFullyPaid;
// }
//
// class Payment {
//   final String id;
//   final String customerId;
//   final String loanId;
//   final String installmentId;
//   final double amount;
//   final DateTime date;
//
//   Payment({
//     required this.id,
//     required this.customerId,
//     required this.loanId,
//     required this.installmentId,
//     required this.amount,
//     required this.date,
//   });
// }
//
// /// #### INHERITED STATE SCOPE ####
// class AppStateScope extends InheritedNotifier<AppState> {
//   final AppState state;
//   const AppStateScope({
//     Key? key,
//     required this.state,
//     required Widget child,
//   }) : super(key: key, notifier: state, child: child);
//
//   static AppState of(BuildContext context) {
//     final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
//     assert(scope != null, 'AppStateScope not found in context');
//     return scope!.state;
//   }
// }
//
//
//
// /// #### BOTTOM NAV SHELL ####
// class Shell extends StatefulWidget {
//   static const route = '/';
//   const Shell({Key? key}) : super(key: key);
//   @override
//   State<Shell> createState() => _ShellState();
// }
//
// class _ShellState extends State<Shell> {
//   int _index = 0;
//
//   final _screens = const [
//     DashboardScreen(),
//     CustomersScreen(),
//     PaymentsScreen(),
//     ProfileScreen(),
//   ];
//
//   @override
//   Widget build(BuildContext context) {
//     final state = AppStateScope.of(context);
//     final dealer = state.session?.dealerName ?? 'Dealer';
//     return Scaffold(
//       // appBar: AppBar(
//       //   title: Text('Welcome, $dealer'),
//       //   actions: [
//       //     IconButton(
//       //       tooltip: 'Add Customer',
//       //       onPressed: () => Navigator.of(context).pushNamed(AddCustomerScreen.route),
//       //       icon: const Icon(Icons.person_add_alt_1),
//       //     ),
//       //     const SizedBox(width: 4),
//       //     IconButton(
//       //       tooltip: 'New Loan',
//       //       onPressed: () => Navigator.of(context).pushNamed(AddLoanScreen.route),
//       //       icon: const Icon(Icons.post_add),
//       //     ),
//       //     const SizedBox(width: 8),
//       //   ],
//       // ),
//       body: _screens[_index],
//         bottomNavigationBar: ProBottomNav(
//           currentIndex: _index,
//           onTap: (i) => setState(() => _index = i),
//         ),
//
//     );
//   }
// }
//
// class ProBottomNav extends StatelessWidget {
//   final int currentIndex;
//   final ValueChanged<int> onTap;
//
//   const ProBottomNav({
//     Key? key,
//     required this.currentIndex,
//     required this.onTap,
//   }) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     final cs = Theme.of(context).colorScheme;
//
//     return Container(
//       margin: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(30),
//         color: cs.surface.withOpacity(0.7),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.08),
//             blurRadius: 20,
//             offset: const Offset(0, 8),
//           ),
//         ],
//       ),
//       child: ClipRRect(
//         borderRadius: BorderRadius.circular(30),
//         child: BackdropFilter(
//           filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
//           child: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.spaceAround,
//               children: [
//                 _buildItem(context, Icons.home_rounded, "Home", 0, cs),
//                 _buildItem(context, Icons.group_rounded, "Customers", 1, cs),
//                 _buildItem(context, Icons.receipt_long_rounded, "Payments", 2, cs),
//                 _buildItem(context, Icons.person_rounded, "Profile", 3, cs),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildItem(BuildContext context, IconData icon, String label,
//       int index, ColorScheme cs) {
//     final isSelected = index == currentIndex;
//
//     return Expanded(
//       child: GestureDetector(
//         onTap: () => onTap(index),
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 300),
//           padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
//           decoration: BoxDecoration(
//             color: isSelected ? cs.primary.withOpacity(0.15) : Colors.transparent,
//             borderRadius: BorderRadius.circular(20),
//           ),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               AnimatedContainer(
//                 duration: const Duration(milliseconds: 300),
//                 curve: Curves.easeOut,
//                 height: 4,
//                 width: isSelected ? 20 : 0,
//                 margin: const EdgeInsets.only(bottom: 6),
//                 decoration: BoxDecoration(
//                   color: cs.primary,
//                   borderRadius: BorderRadius.circular(2),
//                 ),
//               ),
//               Icon(
//                 icon,
//                 size: isSelected ? 26 : 22,
//                 color: isSelected ? cs.primary : cs.onSurfaceVariant,
//               ),
//               const SizedBox(height: 4),
//               AnimatedSwitcher(
//                 duration: const Duration(milliseconds: 250),
//                 child: isSelected
//                     ? Text(
//                   label,
//                   key: ValueKey(label),
//                   style: TextStyle(
//                     fontSize: 12,
//                     fontWeight: FontWeight.w600,
//                     color: cs.primary,
//                   ),
//                 )
//                     : const SizedBox(height: 12), // keep height stable
//               )
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// /// #### DASHBOARD ####
// /// #### DASHBOARD ####
// class DashboardScreen extends StatelessWidget {
//   const DashboardScreen({Key? key}) : super(key: key);
//
//   Widget _metricCard(BuildContext context,
//       {required String title,
//         required String value,
//         required IconData icon,
//         Color? color}) {
//     final cs = Theme.of(context).colorScheme;
//     return Container(
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(16),
//         gradient: LinearGradient(
//           colors: [
//             (color ?? cs.primary).withOpacity(0.9),
//             (color ?? cs.primary).withOpacity(0.7),
//           ],
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: (color ?? cs.primary).withOpacity(0.3),
//             blurRadius: 8,
//             offset: const Offset(2, 4),
//           ),
//         ],
//       ),
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Row(
//           crossAxisAlignment: CrossAxisAlignment.center,
//           children: [
//             CircleAvatar(
//               radius: 26,
//               backgroundColor: Colors.white.withOpacity(0.2),
//               child: Icon(icon, size: 28, color: Colors.white),
//             ),
//             const SizedBox(width: 14),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(title,
//                       style: Theme.of(context).textTheme.labelLarge?.copyWith(
//                         color: Colors.white70,
//                       )),
//                   const SizedBox(height: 6),
//                   Text(value,
//                       style: Theme.of(context).textTheme.headlineSmall?.copyWith(
//                         fontWeight: FontWeight.bold,
//                         color: Colors.white,
//                       )),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _quickActionCard(BuildContext context,
//       {required IconData icon,
//         required String label,
//         required VoidCallback onTap,
//         Color? color}) {
//     final cs = Theme.of(context).colorScheme;
//     return InkWell(
//       onTap: onTap,
//       borderRadius: BorderRadius.circular(16),
//       child: Container(
//         width: 150,
//         padding: const EdgeInsets.all(16),
//         decoration: BoxDecoration(
//           color: color ?? cs.surface,
//           borderRadius: BorderRadius.circular(16),
//           border: Border.all(color: cs.outlineVariant.withOpacity(0.2)),
//           boxShadow: [
//             BoxShadow(
//               color: cs.shadow.withOpacity(0.08),
//               blurRadius: 6,
//               offset: const Offset(2, 4),
//             )
//           ],
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             CircleAvatar(
//               radius: 24,
//               backgroundColor: (color ?? cs.primary).withOpacity(0.1),
//               child: Icon(icon, color: color ?? cs.primary),
//             ),
//             const SizedBox(height: 12),
//             Text(label,
//                 textAlign: TextAlign.center,
//                 style: Theme.of(context).textTheme.bodyMedium?.copyWith(
//                   fontWeight: FontWeight.w600,
//                   color: cs.onSurface,
//                 )),
//           ],
//         ),
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final s = AppStateScope.of(context);
//     final totalCustomers = s.customers.length;
//     final activeLoans = s.activeLoans;
//     final overdue = s.overdueInstallments;
//     final collectionsToday = s.todayCollections.toStringAsFixed(2);
//
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Dashboard"),
//         actions: [
//           IconButton(
//             onPressed: () {},
//             icon: const Icon(Icons.notifications_outlined),
//           ),
//           const SizedBox(width: 8),
//           CircleAvatar(
//             radius: 18,
//             backgroundColor: Theme.of(context).colorScheme.primaryContainer,
//             child: const Icon(Icons.person, color: Colors.white),
//           ),
//           const SizedBox(width: 16),
//         ],
//       ),
//       body: ListView(
//         padding: const EdgeInsets.all(16),
//         children: [
//           // Metrics
//           Text("Overview",
//               style: Theme.of(context).textTheme.titleLarge?.copyWith(
//                 fontWeight: FontWeight.bold,
//               )),
//           const SizedBox(height: 12),
//           GridView.count(
//             physics: const NeverScrollableScrollPhysics(),
//             shrinkWrap: true,
//             crossAxisCount: 2,
//             crossAxisSpacing: 14,
//             mainAxisSpacing: 14,
//             childAspectRatio: 1.6,
//             children: [
//               _metricCard(context,
//                   title: 'Total Customers',
//                   value: '$totalCustomers',
//                   icon: Icons.groups_rounded,
//                   color: Colors.blue),
//               _metricCard(context,
//                   title: 'Active Loans',
//                   value: '$activeLoans',
//                   icon: Icons.credit_score_rounded,
//                   color: Colors.green),
//               _metricCard(context,
//                   title: 'Overdue',
//                   value: '$overdue',
//                   icon: Icons.warning_amber_rounded,
//                   color: Colors.orange),
//               _metricCard(context,
//                   title: 'Collections Today',
//                   value: '₹ $collectionsToday',
//                   icon: Icons.currency_rupee_rounded,
//                   color: Colors.purple),
//             ],
//           ),
//           const SizedBox(height: 28),
//
//           // Quick Actions
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text("Quick Actions",
//                   style: Theme.of(context).textTheme.titleLarge?.copyWith(
//                     fontWeight: FontWeight.bold,
//                   )),
//               TextButton(
//                 onPressed: () {},
//                 child: const Text("See All"),
//               )
//             ],
//           ),
//           const SizedBox(height: 12),
//           Wrap(
//             spacing: 14,
//             runSpacing: 14,
//             children: [
//               _quickActionCard(
//                 context,
//                 icon: Icons.person_add_alt_1,
//                 label: "Add Customer",
//                 onTap: () => Navigator.of(context)
//                     .pushNamed(AddCustomerScreen.route),
//               ),
//               _quickActionCard(
//                 context,
//                 icon: Icons.post_add,
//                 label: "Create Loan",
//                 onTap: () =>
//                     Navigator.of(context).pushNamed(AddLoanScreen.route),
//               ),
//               _quickActionCard(
//                 context,
//                 icon: Icons.group,
//                 label: "View Customers",
//                 onTap: () =>
//                     Navigator.of(context).pushNamed(Shell.route),
//               ),
//               _quickActionCard(
//                 context,
//                 icon: Icons.share,
//                 label: "Share Receipt",
//                 onTap: () {},
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// /// #### CUSTOMERS LIST ####
// class CustomersScreen extends StatefulWidget {
//   const CustomersScreen({Key? key}) : super(key: key);
//
//   @override
//   State<CustomersScreen> createState() => _CustomersScreenState();
// }
//
// class _CustomersScreenState extends State<CustomersScreen> {
//   String _query = '';
//
//   @override
//   Widget build(BuildContext context) {
//     final s = AppStateScope.of(context);
//     final filtered = s.customers
//         .where((c) =>
//     c.name.toLowerCase().contains(_query.toLowerCase()) ||
//         c.phone.contains(_query))
//         .toList();
//
//     return Column(
//       children: [
//         Padding(
//           padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
//           child: TextField(
//             decoration: const InputDecoration(
//               hintText: 'Search by name or phone',
//               prefixIcon: Icon(Icons.search),
//             ),
//             onChanged: (v) => setState(() => _query = v),
//           ),
//         ),
//         Expanded(
//           child: ListView.separated(
//             padding: const EdgeInsets.all(8),
//             itemCount: filtered.length,
//             separatorBuilder: (_, __) => const SizedBox(height: 6),
//             itemBuilder: (context, i) {
//               final c = filtered[i];
//               return Card(
//                 elevation: 0,
//                 child: ListTile(
//                   leading: CircleAvatar(
//                     child: Text(c.name.split(' ').first.characters.first),
//                   ),
//                   title: Text(c.name),
//                   subtitle: Text('${c.phone} • Open loans: ${c.openLoans}'),
//                   trailing: const Icon(Icons.chevron_right_rounded),
//                   onTap: () => Navigator.of(context).pushNamed(
//                     CustomerDetailScreen.route,
//                     arguments: c.id,
//                   ),
//                 ),
//               );
//             },
//           ),
//         ),
//       ],
//     );
//   }
// }
//
// /// #### CUSTOMER DETAIL ####
// class CustomerDetailScreen extends StatelessWidget {
//   static const route = '/customer';
//   final String customerId;
//   const CustomerDetailScreen({Key? key, required this.customerId})
//       : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     final s = AppStateScope.of(context);
//     final c = s.customers.firstWhere((e) => e.id == customerId);
//
//     return Scaffold(
//       appBar: AppBar(title: Text(c.name)),
//       body: ListView(
//         padding: const EdgeInsets.all(16),
//         children: [
//           Card(
//             elevation: 0,
//             child: ListTile(
//               leading: const Icon(Icons.contact_page_outlined),
//               title: Text(c.name),
//               subtitle: Text('${c.phone}\n${c.address}'),
//               isThreeLine: true,
//             ),
//           ),
//           const SizedBox(height: 8),
//           if (c.loans.isEmpty)
//             Center(
//               child: Column(
//                 children: [
//                   const SizedBox(height: 20),
//                   const Text('No loans yet'),
//                   const SizedBox(height: 8),
//                   FilledButton.icon(
//                     onPressed: () => Navigator.of(context)
//                         .pushNamed(AddLoanScreen.route),
//                     icon: const Icon(Icons.post_add),
//                     label: const Text('Create Loan'),
//                   ),
//                 ],
//               ),
//             )
//           else
//             ...c.loans.map((l) => _loanCard(context, s, c, l)),
//         ],
//       ),
//     );
//   }
//
//   Widget _chip(BuildContext context, String text, IconData icon) {
//     final cs = Theme.of(context).colorScheme;
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//       decoration: BoxDecoration(
//         color: cs.secondaryContainer,
//         borderRadius: BorderRadius.circular(20),
//       ),
//       child: Row(mainAxisSize: MainAxisSize.min, children: [
//         Icon(icon, size: 16, color: cs.onSecondaryContainer),
//         const SizedBox(width: 6),
//         Text(text, style: TextStyle(color: cs.onSecondaryContainer)),
//       ]),
//     );
//   }
//
//   Widget _loanCard(BuildContext context, AppState s, Customer c, Loan l) {
//     final emi = (l.totalDue / l.tenureMonths).round();
//     final percent = (l.totalPaid / l.totalDue).clamp(0, 1);
//     final overdue = l.installments.where((e) => e.isOverdue && !e.isFullyPaid).length;
//
//     return Card(
//       elevation: 0,
//       margin: const EdgeInsets.only(bottom: 12),
//       child: Padding(
//         padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(children: [
//               Expanded(
//                 child: Text(l.productName,
//                     style: Theme.of(context).textTheme.titleMedium),
//               ),
//               _chip(
//                   context,
//                   l.deviceLocked ? 'Device Locked' : 'Device Unlocked',
//                   l.deviceLocked ? Icons.lock : Icons.lock_open),
//             ]),
//             const SizedBox(height: 10),
//             Row(
//               children: [
//                 Expanded(
//                   child: _kv(context, 'Principal', '₹ ${l.principal.toStringAsFixed(0)}'),
//                 ),
//                 Expanded(child: _kv(context, 'Tenure', '${l.tenureMonths} mo')),
//                 Expanded(child: _kv(context, 'EMI', '₹ $emi')),
//               ],
//             ),
//             const SizedBox(height: 8),
//             LinearProgressIndicator(),
//             const SizedBox(height: 6),
//             Row(
//               children: [
//                 Expanded(child: _kv(context, 'Paid', '₹ ${l.totalPaid.toStringAsFixed(0)}')),
//                 Expanded(child: _kv(context, 'Due', '₹ ${(l.totalDue - l.totalPaid).toStringAsFixed(0)}')),
//                 _chip(context, 'Overdue: $overdue', Icons.warning_amber_rounded),
//               ],
//             ),
//             const Divider(height: 24),
//             Text('Installments',
//                 style: Theme.of(context).textTheme.titleSmall),
//             const SizedBox(height: 8),
//             ...l.installments.map((i) => ListTile(
//               dense: true,
//               visualDensity: VisualDensity.compact,
//               leading: CircleAvatar(
//                 radius: 14,
//                 child: Text('${i.number}'),
//               ),
//               title: Text('Due: ₹ ${i.amountDue.toStringAsFixed(0)}'),
//               subtitle: Text(
//                   'Date: ${_fmtDate(i.dueDate)} • Paid: ₹ ${i.paidAmount.toStringAsFixed(0)}'),
//               trailing: i.isFullyPaid
//                   ? const Icon(Icons.verified_rounded, color: Colors.green)
//                   : FilledButton.tonal(
//                 onPressed: () {
//                   _showRecordPaymentSheet(context, s, c, l, i);
//                 },
//                 child: const Text('Pay'),
//               ),
//             )),
//             const SizedBox(height: 8),
//             Row(
//               children: [
//                 FilledButton.icon(
//                   onPressed: () {
//                     final lock = !l.deviceLocked;
//                     s.toggleDeviceLock(c.id, l.id, lock);
//                     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//                         content: Text(lock
//                             ? 'Device lock simulated for this loan.'
//                             : 'Device unlock simulated for this loan.')));
//                   },
//                   icon: Icon(l.deviceLocked ? Icons.lock_open : Icons.lock),
//                   label: Text(l.deviceLocked ? 'Unlock Device' : 'Lock Device'),
//                 ),
//                 const SizedBox(width: 8),
//                 OutlinedButton.icon(
//                   onPressed: () {
//                     ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
//                         content: Text('Reminder sent (demo).')));
//                   },
//                   icon: const Icon(Icons.sms),
//                   label: const Text('Send Reminder'),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 8),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _kv(BuildContext context, String k, String v) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(k,
//             style: Theme.of(context)
//                 .textTheme
//                 .labelMedium
//                 ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
//         const SizedBox(height: 4),
//         Text(v, style: Theme.of(context).textTheme.titleMedium),
//       ],
//     );
//   }
//
//   void _showRecordPaymentSheet(BuildContext context, AppState s, Customer c,
//       Loan l, EmiInstallment inst) {
//     final ctrl = TextEditingController(
//         text: inst.pending.toStringAsFixed(0));
//     showModalBottomSheet(
//       context: context,
//       useSafeArea: true,
//       showDragHandle: true,
//       builder: (_) {
//         return Padding(
//           padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Text('Record Payment',
//                   style: Theme.of(context).textTheme.titleLarge),
//               const SizedBox(height: 8),
//               Row(
//                 children: [
//                   Expanded(
//                     child: TextField(
//                       controller: ctrl,
//                       keyboardType:
//                       const TextInputType.numberWithOptions(decimal: true),
//                       decoration: const InputDecoration(
//                         labelText: 'Amount (₹)',
//                         prefixIcon: Icon(Icons.currency_rupee),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(width: 8),
//                   FilledButton(
//                     onPressed: () {
//                       final amt = double.tryParse(ctrl.text) ?? 0;
//                       if (amt <= 0) {
//                         Navigator.pop(context);
//                         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
//                             content: Text('Enter valid amount')));
//                         return;
//                       }
//                       s.recordPayment(
//                         customerId: c.id,
//                         loanId: l.id,
//                         installmentId: inst.id,
//                         amount: amt,
//                         date: DateTime.now(),
//                       );
//                       Navigator.pop(context);
//                       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
//                           content: Text('Payment recorded')));
//                     },
//                     child: const Text('Save'),
//                   )
//                 ],
//               ),
//               const SizedBox(height: 12),
//               Align(
//                 alignment: Alignment.centerLeft,
//                 child: Text(
//                   'Pending: ₹ ${inst.pending.toStringAsFixed(0)}',
//                   style: Theme.of(context).textTheme.bodySmall,
//                 ),
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }
// }
//
// String _fmtDate(DateTime d) =>
//     '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

// /// #### ADD CUSTOMER ####
// class AddCustomerScreen extends StatefulWidget {
//   static const route = '/add-customer';
//   const AddCustomerScreen({Key? key}) : super(key: key);
//
//   @override
//   State<AddCustomerScreen> createState() => _AddCustomerScreenState();
// }
//
// class _AddCustomerScreenState extends State<AddCustomerScreen> {
//   final _formKey = GlobalKey<FormState>();
//   final _name = TextEditingController();
//   final _phone = TextEditingController();
//   final _address = TextEditingController();
//
//   @override
//   Widget build(BuildContext context) {
//     final s = AppStateScope.of(context);
//     return Scaffold(
//       appBar: AppBar(title: const Text('Add Customer')),
//       body: Form(
//         key: _formKey,
//         child: ListView(
//           padding: const EdgeInsets.all(16),
//           children: [
//             TextFormField(
//               controller: _name,
//               decoration: const InputDecoration(labelText: 'Full name'),
//               validator: (v) => v == null || v.isEmpty ? 'Required' : null,
//             ),
//             const SizedBox(height: 12),
//             TextFormField(
//               controller: _phone,
//               decoration: const InputDecoration(labelText: 'Phone'),
//               keyboardType: TextInputType.phone,
//               validator: (v) => v == null || v.length < 8 ? 'Invalid phone' : null,
//             ),
//             const SizedBox(height: 12),
//             TextFormField(
//               controller: _address,
//               decoration: const InputDecoration(labelText: 'Address'),
//               maxLines: 2,
//             ),
//             const SizedBox(height: 16),
//             FilledButton.icon(
//               onPressed: () {
//                 if (!_formKey.currentState!.validate()) return;
//                 final c = Customer(
//                   id: _id(),
//                   name: _name.text.trim(),
//                   phone: _phone.text.trim(),
//                   address: _address.text.trim(),
//                   createdAt: DateTime.now(),
//                   loans: [],
//                 );
//                 s.addCustomer(c);
//                 Navigator.pop(context);
//                 ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(content: Text('Customer added')));
//               },
//               icon: const Icon(Icons.save),
//               label: const Text('Save'),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// /// #### ADD LOAN ####
// class AddLoanScreen extends StatefulWidget {
//   static const route = '/add-loan';
//   const AddLoanScreen({Key? key}) : super(key: key);
//
//   @override
//   State<AddLoanScreen> createState() => _AddLoanScreenState();
// }
//
// class _AddLoanScreenState extends State<AddLoanScreen> {
//   String? _customerId;
//   final _product = TextEditingController(text: 'Samsung A15');
//   final _principal = TextEditingController(text: '18000');
//   int _tenure = 12;
//   DateTime _start = DateTime.now();
//
//   @override
//   Widget build(BuildContext context) {
//     final s = AppStateScope.of(context);
//     return Scaffold(
//       appBar: AppBar(title: const Text('Create Loan')),
//       body: ListView(
//         padding: const EdgeInsets.all(16),
//         children: [
//           DropdownButtonFormField<String>(
//             value: _customerId,
//             items: s.customers
//                 .map((c) => DropdownMenuItem(
//               value: c.id,
//               child: Text('${c.name} (${c.phone})'),
//             ))
//                 .toList(),
//             onChanged: (v) => setState(() => _customerId = v),
//             decoration: const InputDecoration(
//               labelText: 'Select Customer',
//             ),
//             validator: (v) => v == null ? 'Choose customer' : null,
//           ),
//           const SizedBox(height: 12),
//           TextField(
//             controller: _product,
//             decoration: const InputDecoration(labelText: 'Product name'),
//           ),
//           const SizedBox(height: 12),
//           TextField(
//             controller: _principal,
//             keyboardType:
//             const TextInputType.numberWithOptions(decimal: true),
//             decoration: const InputDecoration(labelText: 'Principal (₹)'),
//           ),
//           const SizedBox(height: 12),
//           DropdownButtonFormField<int>(
//             value: _tenure,
//             items: const [6, 9, 12, 15, 18]
//                 .map((e) => DropdownMenuItem(value: e, child: Text('$e months')))
//                 .toList(),
//             onChanged: (v) => setState(() => _tenure = v ?? 12),
//             decoration: const InputDecoration(labelText: 'Tenure'),
//           ),
//           const SizedBox(height: 12),
//           ListTile(
//             contentPadding: EdgeInsets.zero,
//             leading: const Icon(Icons.date_range),
//             title: const Text('Start Date'),
//             subtitle: Text(_fmtDate(_start)),
//             trailing: OutlinedButton(
//               onPressed: () async {
//                 final picked = await showDatePicker(
//                   context: context,
//                   firstDate: DateTime(2020),
//                   lastDate: DateTime(2030),
//                   initialDate: _start,
//                 );
//                 if (picked != null) setState(() => _start = picked);
//               },
//               child: const Text('Pick'),
//             ),
//           ),
//           const SizedBox(height: 16),
//           FilledButton.icon(
//             onPressed: () {
//               if (_customerId == null) {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(content: Text('Select a customer')));
//                 return;
//               }
//               final principal = double.tryParse(_principal.text) ?? 0;
//               if (principal <= 0) {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(content: Text('Enter valid principal')));
//                 return;
//               }
//               final monthly = (principal / _tenure).ceilToDouble();
//               final installments = List.generate(_tenure, (index) {
//                 final due = DateTime(_start.year, _start.month + index + 1, 5);
//                 return EmiInstallment(
//                   id: _id(),
//                   number: index + 1,
//                   dueDate: due,
//                   amountDue: monthly,
//                   paidAmount: 0,
//                 );
//               });
//               final loan = Loan(
//                 id: _id(),
//                 productName: _product.text.trim(),
//                 principal: principal,
//                 tenureMonths: _tenure,
//                 startDate: _start,
//                 installments: installments,
//                 deviceLocked: false,
//               );
//               AppStateScope.of(context).addLoan(_customerId!, loan);
//               Navigator.pop(context);
//               ScaffoldMessenger.of(context).showSnackBar(
//                   const SnackBar(content: Text('Loan created')));
//             },
//             icon: const Icon(Icons.save),
//             label: const Text('Create Loan'),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// /// #### PAYMENTS LIST (Redesigned) ####
// /// #### PAYMENTS LIST (Pro Redesign) ####
// class PaymentsScreen extends StatefulWidget {
//   const PaymentsScreen({Key? key}) : super(key: key);
//
//   @override
//   State<PaymentsScreen> createState() => _PaymentsScreenState();
// }
//
// class _PaymentsScreenState extends State<PaymentsScreen>
//     with SingleTickerProviderStateMixin {
//   late TabController _tabController;
//
//   @override
//   void initState() {
//     super.initState();
//     _tabController = TabController(length: 4, vsync: this);
//   }
//
//   String _fmtDate(DateTime d) =>
//       "${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}";
//
//   @override
//   Widget build(BuildContext context) {
//     final s = AppStateScope.of(context);
//     final cs = Theme.of(context).colorScheme;
//
//     return Scaffold(
//       backgroundColor: cs.surfaceVariant.withOpacity(0.1),
//
//       /// ---- Modern AppBar ----
//       appBar: AppBar(
//         elevation: 0,
//         backgroundColor: cs.surface,
//         centerTitle: true,
//         shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
//         ),
//         title: Text(
//           "Payments",
//           style: Theme.of(context).textTheme.titleLarge?.copyWith(
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//         bottom: PreferredSize(
//           preferredSize: const Size.fromHeight(90),
//           child: Column(
//             children: [
//               Padding(
//                 padding:
//                 const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//                 child: Row(
//                   children: [
//                     _summaryTile(
//                         context,
//                         "Collected",
//                         "₹ ${s.todayCollections.toStringAsFixed(0)}",
//                         Icons.check_circle,
//                         Colors.green),
//                     const SizedBox(width: 12),
//                     _summaryTile(context, "Overdue", "${s.overdueInstallments}",
//                         Icons.warning_amber, Colors.orange),
//                     const SizedBox(width: 12),
//                     _summaryTile(context, "Loans", "${s.activeLoans}",
//                         Icons.credit_score, cs.primary),
//                   ],
//                 ),
//               ),
//               TabBar(
//                 controller: _tabController,
//                 labelColor: cs.primary,
//                 unselectedLabelColor: cs.onSurfaceVariant,
//                 indicatorColor: cs.primary,
//                 tabs: const [
//                   Tab(text: "All"),
//                   Tab(text: "Paid"),
//                   Tab(text: "Pending"),
//                   Tab(text: "Overdue"),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//
//       /// ---- Body with Tab Views ----
//       body: TabBarView(
//         controller: _tabController,
//         children: List.generate(4, (tabIndex) {
//           final items = s.payments; // filter by tab later if needed
//           if (items.isEmpty) {
//             return _emptyState(context);
//           }
//
//           return ListView.separated(
//             padding: const EdgeInsets.all(16),
//             itemCount: items.length,
//             separatorBuilder: (_, __) => const SizedBox(height: 12),
//             itemBuilder: (context, i) {
//               final p = items[i];
//               final cust =
//               s.customers.firstWhere((c) => c.id == p.customerId);
//               final loan = cust.loans.firstWhere(
//                     (l) => l.id == p.loanId,
//                 orElse: () => cust.loans.first,
//               );
//
//               final status = "Paid"; // extend logic later
//               final statusColor = {
//                 "Paid": Colors.green,
//                 "Pending": Colors.orange,
//                 "Overdue": Colors.red,
//               }[status]!;
//
//               return GestureDetector(
//                 onTap: () {
//                   _showPaymentDetails(context, p, cust, loan, status, statusColor);
//                 },
//                 child: Container(
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(16),
//                     color: cs.surface,
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.black.withOpacity(0.05),
//                         blurRadius: 6,
//                         offset: const Offset(0, 3),
//                       )
//                     ],
//                   ),
//                   child: ListTile(
//                     contentPadding:
//                     const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//                     leading: CircleAvatar(
//                       backgroundColor: cs.primaryContainer,
//                       child: Icon(Icons.currency_rupee,
//                           color: cs.onPrimaryContainer),
//                     ),
//                     title: Text(
//                       "₹ ${p.amount.toStringAsFixed(0)}",
//                       style: Theme.of(context).textTheme.titleMedium?.copyWith(
//                         fontWeight: FontWeight.bold,
//                         color: cs.primary,
//                       ),
//                     ),
//                     subtitle: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(cust.name,
//                             style: Theme.of(context).textTheme.bodyMedium),
//                         Text("Loan: ${loan.productName}",
//                             style: Theme.of(context)
//                                 .textTheme
//                                 .bodySmall
//                                 ?.copyWith(color: cs.onSurfaceVariant)),
//                         const SizedBox(height: 4),
//                         Text(_fmtDate(p.date),
//                             style: Theme.of(context)
//                                 .textTheme
//                                 .bodySmall
//                                 ?.copyWith(color: cs.onSurfaceVariant)),
//                       ],
//                     ),
//                     trailing: Chip(
//                       backgroundColor: statusColor.withOpacity(0.1),
//                       label: Text(
//                         status,
//                         style: TextStyle(
//                             color: statusColor, fontWeight: FontWeight.w600),
//                       ),
//                     ),
//                   ),
//                 ),
//               );
//             },
//           );
//         }),
//       ),
//     );
//   }
//
//   /// ---- Summary Tile ----
//   Widget _summaryTile(BuildContext context, String title, String value,
//       IconData icon, Color color) {
//     return Expanded(
//       child: Container(
//         padding: const EdgeInsets.all(12),
//         decoration: BoxDecoration(
//           color: color.withOpacity(0.08),
//           borderRadius: BorderRadius.circular(12),
//         ),
//         child: Column(
//           children: [
//             Icon(icon, color: color, size: 22),
//             const SizedBox(height: 4),
//             Text(value,
//                 style: Theme.of(context)
//                     .textTheme
//                     .bodyMedium
//                     ?.copyWith(fontWeight: FontWeight.bold)),
//             Text(title,
//                 style: Theme.of(context)
//                     .textTheme
//                     .bodySmall
//                     ?.copyWith(color: color)),
//           ],
//         ),
//       ),
//     );
//   }
//
//   /// ---- Empty State ----
//   Widget _emptyState(BuildContext context) {
//     final cs = Theme.of(context).colorScheme;
//     return Center(
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Icon(Icons.receipt_long, size: 72, color: cs.onSurfaceVariant),
//           const SizedBox(height: 16),
//           Text("No payments yet",
//               style: Theme.of(context).textTheme.titleMedium),
//           const SizedBox(height: 4),
//           Text("All transactions will appear here.",
//               style: Theme.of(context)
//                   .textTheme
//                   .bodySmall
//                   ?.copyWith(color: cs.onSurfaceVariant)),
//         ],
//       ),
//     );
//   }
//
//   /// ---- Payment Details Bottom Sheet ----
//   void _showPaymentDetails(BuildContext context, dynamic p, dynamic cust,
//       dynamic loan, String status, Color statusColor) {
//     final cs = Theme.of(context).colorScheme;
//     showModalBottomSheet(
//       context: context,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       builder: (ctx) => Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Center(
//               child: Container(
//                 width: 40,
//                 height: 4,
//                 margin: const EdgeInsets.only(bottom: 16),
//                 decoration: BoxDecoration(
//                     color: cs.onSurfaceVariant,
//                     borderRadius: BorderRadius.circular(2)),
//               ),
//             ),
//             Text("Payment Details",
//                 style: Theme.of(context)
//                     .textTheme
//                     .titleLarge
//                     ?.copyWith(fontWeight: FontWeight.bold)),
//             const SizedBox(height: 16),
//             Text("Customer: ${cust.name}"),
//             Text("Loan: ${loan.productName}"),
//             Text("Amount: ₹ ${p.amount.toStringAsFixed(0)}"),
//             Text("Date: ${_fmtDate(p.date)}"),
//             const SizedBox(height: 12),
//             Chip(
//               label: Text(status,
//                   style: TextStyle(color: statusColor, fontWeight: FontWeight.w600)),
//               backgroundColor: statusColor.withOpacity(0.1),
//             ),
//             const SizedBox(height: 20),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.end,
//               children: [
//                 OutlinedButton.icon(
//                   onPressed: () {},
//                   icon: const Icon(Icons.share),
//                   label: const Text("Share"),
//                 ),
//                 const SizedBox(width: 8),
//                 FilledButton.icon(
//                   onPressed: () {},
//                   icon: const Icon(Icons.download),
//                   label: const Text("Receipt"),
//                 ),
//               ],
//             )
//           ],
//         ),
//       ),
//     );
//   }
// }
//
//
// /// #### PROFILE ####
// class ProfileScreen extends StatelessWidget {
//   const ProfileScreen({Key? key}) : super(key: key);
//
//   Widget _sectionTitle(BuildContext context, String title) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 12),
//       child: Text(
//         title,
//         style: Theme.of(context).textTheme.titleMedium?.copyWith(
//           fontWeight: FontWeight.w600,
//           color: Theme.of(context).colorScheme.onSurfaceVariant,
//         ),
//       ),
//     );
//   }
//
//   Widget _optionTile({
//     required BuildContext context,
//     required IconData icon,
//     required String title,
//     String? subtitle,
//     Widget? trailing,
//     VoidCallback? onTap,
//     Color? iconColor,
//   }) {
//     final cs = Theme.of(context).colorScheme;
//     return Card(
//       elevation: 0,
//       margin: const EdgeInsets.symmetric(vertical: 6),
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       child: ListTile(
//         leading: CircleAvatar(
//           radius: 22,
//           backgroundColor: (iconColor ?? cs.primary).withOpacity(0.12),
//           child: Icon(icon, color: iconColor ?? cs.primary),
//         ),
//         title: Text(title,
//             style: Theme.of(context).textTheme.bodyLarge?.copyWith(
//               fontWeight: FontWeight.w600,
//             )),
//         subtitle: subtitle != null ? Text(subtitle) : null,
//         trailing: trailing,
//         onTap: onTap,
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final s = AppStateScope.of(context);
//     final session = s.session!;
//     final cs = Theme.of(context).colorScheme;
//
//     return Scaffold(
//       body: ListView(
//         padding: EdgeInsets.zero,
//         children: [
//           // Header
//           Container(
//             padding: const EdgeInsets.only(top: 60, bottom: 30),
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 colors: [cs.primary, cs.primary.withOpacity(0.7)],
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//               ),
//               borderRadius: const BorderRadius.only(
//                 bottomLeft: Radius.circular(28),
//                 bottomRight: Radius.circular(28),
//               ),
//             ),
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 CircleAvatar(
//                   radius: 42,
//                   backgroundColor: Colors.white,
//                   child: Icon(Icons.store, size: 42, color: cs.primary),
//                 ),
//                 const SizedBox(height: 12),
//                 Text(
//                   session.dealerName,
//                   style: Theme.of(context).textTheme.titleLarge?.copyWith(
//                     fontWeight: FontWeight.bold,
//                     color: Colors.white,
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 Text(
//                   "Dealer Phone: ${session.phone}",
//                   style: Theme.of(context).textTheme.bodyMedium?.copyWith(
//                     color: Colors.white70,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//
//           // Preferences
//           Padding(
//             padding: const EdgeInsets.all(16),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 _sectionTitle(context, "Preferences"),
//                 _optionTile(
//                   context: context,
//                   icon: Icons.brightness_6_rounded,
//                   title: "Dark Mode",
//                   subtitle: "Toggle app theme",
//                   trailing: Switch(
//                     value: s.isDarkMode,
//                     onChanged: (_) => s.toggleTheme(),
//                   ),
//                 ),
//
//                 _sectionTitle(context, "App Info"),
//                 _optionTile(
//                   context: context,
//                   icon: Icons.verified_user,
//                   title: "Data Safety",
//                   subtitle:
//                   "Demo app only. No real data transmission or lock system.",
//                   onTap: () {},
//                 ),
//
//                 _sectionTitle(context, "Account"),
//                 _optionTile(
//                   context: context,
//                   icon: Icons.logout_rounded,
//                   title: "Logout",
//                   subtitle: "End session and return to login",
//                   iconColor: Colors.red,
//                   onTap: () {
//                     s.logout();
//                     Navigator.of(context).pushNamedAndRemoveUntil(
//                       LoginScreen.route,
//                           (route) => false,
//                     );
//                   },
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
