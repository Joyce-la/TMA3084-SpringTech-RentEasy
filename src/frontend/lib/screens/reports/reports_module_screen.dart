import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:src/screens/ai_assistant/ai_assistant_screen.dart';
import 'package:src/providers/report_provider.dart';
import 'package:src/theme/rent_easy_theme.dart';
import 'package:src/widgets/app_top_bar.dart';

import '../maintenance/maintenance_screen.dart';
import 'report_dashboard_screen.dart';

class ReportsModuleScreen extends StatefulWidget {
  const ReportsModuleScreen({super.key});

  @override
  State<ReportsModuleScreen> createState() => _ReportsModuleScreenState();
}

class _ReportsModuleScreenState extends State<ReportsModuleScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final showMaintenance = _selectedIndex == 0;
    final report = context.read<ReportProvider>();
    return Scaffold(
      backgroundColor: RentEasyTheme.canvas,
      body: Listener(
        onPointerDown: (_) => report.clearTooltip(),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: AppTopBar(
                  title: showMaintenance ? 'Maintenance' : 'Reports',
                  onAssistantTap: () => AiAssistantScreen.open(context),
                  onProfileTap: () => _showMessage('Profile'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: RentEasyTheme.neutralContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    children: [_tab('Maintenance', 0), _tab('Reports', 1)],
                  ),
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _selectedIndex,
                  children: const [
                    MaintenanceScreen(),
                    ReportDashboardScreen(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(String label, int index) {
    final selected = _selectedIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedIndex = index),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? RentEasyTheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? RentEasyTheme.onPrimary : RentEasyTheme.muted,
              fontSize: 15,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  void _showMessage(String label) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$label is not available yet.')));
  }
}
