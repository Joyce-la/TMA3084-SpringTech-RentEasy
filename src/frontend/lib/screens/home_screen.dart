import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/vehicle.dart';
import '../providers/fleet_provider.dart';
import '../providers/invoice_provider.dart';
import 'fleet/fleet_screen.dart';
import 'payments/invoice_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const Color navy = Color(0xFF142B4A);
  static const Color background = Color(0xFFF5F7FA);
  static const Color border = Color(0xFFE3E8EF);
  static const Color muted = Color(0xFF718096);

  @override
  Widget build(BuildContext context) {
    final fleet = context.watch<FleetProvider>();
    final invoices = context.watch<InvoiceProvider>();

    final availableVehicles = fleet.countFor(VehicleStatus.available);

    final outstandingInvoices = invoices.invoices
        .where((invoice) => invoice.balance > 0)
        .toList();

    final outstandingAmount = outstandingInvoices.fold<double>(
      0,
      (total, invoice) => total + invoice.balance,
    );

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _header(),
                  const SizedBox(height: 30),

                  _sectionTitle('Operational Overview'),
                  const SizedBox(height: 16),

                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 1000
                          ? 4
                          : constraints.maxWidth >= 600
                          ? 2
                          : 1;

                      final width =
                          (constraints.maxWidth - (columns - 1) * 16) / columns;

                      return Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          // 1. Available Vehicles -> Fleet
                          SizedBox(
                            width: width,
                            child: _SummaryCard(
                              title: 'Available Vehicles',
                              value: '$availableVehicles',
                              icon: Icons.directions_car_outlined,
                              accent: const Color(0xFF2563A6),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const FleetScreen(),
                                  ),
                                );
                              },
                            ),
                          ),

                          // 2. Today's Pickups -> Rentals (later)
                          SizedBox(
                            width: width,
                            child: const _SummaryCard(
                              title: "Today's Pickups",
                              value: '—',
                              icon: Icons.login_outlined,
                              accent: Color(0xFF0D9488),
                            ),
                          ),

                          // 3. Today's Returns -> Rentals (later)
                          SizedBox(
                            width: width,
                            child: const _SummaryCard(
                              title: "Today's Returns",
                              value: '—',
                              icon: Icons.assignment_return_outlined,
                              accent: Color(0xFFD97706),
                            ),
                          ),

                          // 4. Overdue Rentals -> Rentals (later)
                          SizedBox(
                            width: width,
                            child: const _SummaryCard(
                              title: 'Overdue Rentals',
                              value: '—',
                              icon: Icons.warning_amber_outlined,
                              accent: Color(0xFFDC4545),
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 30),

                  _sectionTitle('Outstanding Payments'),
                  const SizedBox(height: 16),

                  // 5. Outstanding Payments -> Invoice List
                  _OutstandingPaymentCard(
                    invoiceCount: outstandingInvoices.length,
                    amount: outstandingAmount,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const InvoiceScreen(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 30),

                  _sectionTitle('Insurance Alerts'),
                  const SizedBox(height: 16),

                  // 6. Insurance Alerts -> Fleet
                  const _InsuranceAlertCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 26),
      decoration: BoxDecoration(
        color: navy,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'RENTEASY',
            style: TextStyle(
              color: Color(0xFFB9C9DC),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Dashboard',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Daily rental operations overview',
            style: TextStyle(color: Color(0xFFD5DFEA), fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: navy,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        mouseCursor: onTap != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        borderRadius: BorderRadius.circular(9),
        hoverColor: const Color(0xFFEFF2F7),
        splashColor: const Color(0xFFDCE4EF),
        child: Ink(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: HomeScreen.border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 98),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: HomeScreen.muted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(icon, color: accent, size: 22),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  value,
                  style: const TextStyle(
                    color: HomeScreen.navy,
                    fontSize: 29,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OutstandingPaymentCard extends StatelessWidget {
  final int invoiceCount;
  final double amount;
  final VoidCallback onTap;

  const _OutstandingPaymentCard({
    required this.invoiceCount,
    required this.amount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        mouseCursor: SystemMouseCursors.click,
        borderRadius: BorderRadius.circular(9),
        hoverColor: const Color(0xFFEFF2F7),
        splashColor: const Color(0xFFDCE4EF),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: HomeScreen.border),
          ),
          child: Wrap(
            spacing: 40,
            runSpacing: 20,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Outstanding Amount',
                    style: TextStyle(
                      color: HomeScreen.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'RM ${amount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: HomeScreen.navy,
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Outstanding Invoices',
                    style: TextStyle(
                      color: HomeScreen.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '$invoiceCount',
                    style: const TextStyle(
                      color: HomeScreen.navy,
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InsuranceAlertCard extends StatelessWidget {
  const _InsuranceAlertCard();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const FleetScreen()),
          );
        },
        mouseCursor: SystemMouseCursors.click,
        borderRadius: BorderRadius.circular(9),
        hoverColor: const Color(0xFFEFF2F7),
        splashColor: const Color(0xFFDCE4EF),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: HomeScreen.border),
          ),
          child: const Row(
            children: [
              Icon(Icons.shield_outlined, color: HomeScreen.muted, size: 24),
              SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Insurance expiry information will be displayed here.',
                  style: TextStyle(color: HomeScreen.muted, fontSize: 13),
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: HomeScreen.muted, size: 14),
            ],
          ),
        ),
      ),
    );
  }
}
