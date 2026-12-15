import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:src/screens/home_screen.dart';
import 'package:src/screens/fleet/fleet_screen.dart';
import 'package:src/screens/rental/rentals_screen.dart';
import 'package:src/screens/payments/deposit_screen.dart';
import 'package:src/screens/payments/invoice_screen.dart';
import 'package:src/screens/auth/login_screen.dart';
import 'package:src/screens/reports/reports_module_screen.dart';

import 'package:src/providers/assistant_provider.dart';
import 'package:src/providers/fleet_provider.dart';
import 'package:src/providers/rental_provider.dart';
import 'package:src/providers/deposit_provider.dart';
import 'package:src/providers/invoice_provider.dart';
import 'package:src/providers/maintenance_provider.dart';
import 'package:src/providers/report_provider.dart';
import 'package:src/services/api_client.dart';
import 'package:src/services/assistant_api_client.dart';
import 'package:src/services/fleet_api_client.dart';
import 'package:src/services/maintenance_api_client.dart';
import 'package:src/services/payments_api.dart';
import 'package:src/theme/rent_easy_theme.dart';

void main() {
  runApp(
    const RentEasyApp(
      requireLogin: true,
      useFleetApi: true,
      usePaymentsApi: true,
    ),
  );
}

class RentEasyApp extends StatelessWidget {
  final bool requireLogin;
  final bool useFleetApi;
  final bool usePaymentsApi;
  final ApiIdTokenProvider? apiIdTokenProvider;

  const RentEasyApp({
    super.key,
    this.requireLogin = false,
    this.useFleetApi = false,
    this.usePaymentsApi = false,
    this.apiIdTokenProvider,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>(
          create: (_) => ApiClient(idTokenProvider: apiIdTokenProvider),
          dispose: (_, client) => client.close(),
        ),
        Provider<PaymentsApi>(
          create: (context) =>
              PaymentsApi(apiClient: context.read<ApiClient>()),
        ),
        ChangeNotifierProvider(
          create: (_) => AssistantProvider(
            apiClient: useFleetApi
                ? AssistantApiClient(idTokenProvider: apiIdTokenProvider)
                : null,
          ),
        ),
        ChangeNotifierProvider(create: (_) => RentalProvider()),
        ChangeNotifierProvider(
          create: (_) => useFleetApi
              ? FleetProvider(apiClient: FleetApiClient(), loadFromApi: true)
              : FleetProvider(),
        ),
        ChangeNotifierProvider(
          create: (context) => InvoiceProvider(
            api: usePaymentsApi ? context.read<PaymentsApi>() : null,
            loadFromApi: usePaymentsApi,
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => DepositProvider(
            api: usePaymentsApi ? context.read<PaymentsApi>() : null,
            loadFromApi: usePaymentsApi,
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => MaintenanceProvider(
            apiClient: useFleetApi ? MaintenanceApiClient() : null,
            fleetProvider: useFleetApi ? context.read<FleetProvider>() : null,
            loadFromApi: useFleetApi,
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => ReportProvider(
            fleetProvider: context.read<FleetProvider>(),
            invoiceProvider: context.read<InvoiceProvider>(),
            maintenanceProvider: context.read<MaintenanceProvider>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'RentEasy',
        debugShowCheckedModeBanner: false,
        theme: RentEasyTheme.light,
        routes: {'/dashboard': (_) => const BottomNav()},
        home: requireLogin ? const LoginScreen() : const BottomNav(),
      ),
    );
  }
}

class BottomNav extends StatefulWidget {
  const BottomNav({super.key});

  @override
  State<BottomNav> createState() => _BottomNavState();
}

class _BottomNavState extends State<BottomNav> {
  int _selectedIndex = 0;
  bool _showDeposits = false;

  void _selectDestination(int index) {
    setState(() {
      _selectedIndex = index;

      if (index != 3) {
        _showDeposits = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildSelectedScreen(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectDestination,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.directions_car_outlined),
            label: 'Fleet',
          ),
          NavigationDestination(
            icon: Icon(Icons.key_outlined),
            label: 'Rentals',
          ),
          NavigationDestination(
            icon: Icon(Icons.payments_outlined),
            label: 'Payment',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            label: 'Reports',
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedScreen() {
    if (_selectedIndex == 0) {
      return const HomeScreen();
    }

    if (_selectedIndex == 1) {
      return const FleetScreen();
    }

    if (_selectedIndex == 2) {
      return const RentalScreen();
    }

    if (_selectedIndex == 3) {
      if (_showDeposits) {
        return DepositScreen(
          onInvoiceSelected: () {
            setState(() => _showDeposits = false);
          },
        );
      }

      return InvoiceScreen(
        onDepositsSelected: () {
          setState(() => _showDeposits = true);
        },
      );
    }

    if (_selectedIndex == 4) {
      return const ReportsModuleScreen();
    }

    const message = 'The Rentals screen is coming soon.';
    return const Center(child: Text(message, textAlign: TextAlign.center));
  }
}
