import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:src/providers/fleet_provider.dart';
import 'package:src/widgets/app_top_bar.dart';
import 'package:src/widgets/status_filter_chip.dart';
import 'package:src/widgets/vehicle_card.dart';
import 'package:src/widgets/owner_staff_toggle.dart';
import 'package:src/screens/profile/profile_screen.dart';

import '../../mock_data/vehicles.dart';
import '../../theme/rent_easy_theme.dart';
import '../ai_assistant/ai_assistant_screen.dart';
import 'add_vehicle_screen.dart';
import 'vehicle_details_screen.dart';

class FleetScreen extends StatefulWidget {
  const FleetScreen({super.key});

  @override
  State<FleetScreen> createState() => _FleetScreenState();
}

class _FleetScreenState extends State<FleetScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<FleetProvider>().searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fleet = context.watch<FleetProvider>();
    final list = fleet.visibleVehicles;

    return Scaffold(
      backgroundColor: RentEasyTheme.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: AppTopBar(
                title: 'Fleet',
                onAssistantTap: () => AiAssistantScreen.open(context),
                onProfileTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  );
                },
                roleToggle: const OwnerStaffToggle(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _buildSearchBar(fleet),
            ),
            _buildFilterChips(fleet),
            const SizedBox(height: 12),
            Expanded(
              child: fleet.isLoading && fleet.vehicles.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : fleet.errorMessage != null && fleet.vehicles.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              fleet.errorMessage!,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: RentEasyTheme.muted),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.tonal(
                              onPressed: fleet.refresh,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : list.isEmpty
                  ? Center(
                      child: Text(
                        'No vehicles found.',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: RentEasyTheme.muted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final v = list[index];

                        return VehicleCard(
                          plate: v.plateNumber,
                          name: v.name,
                          type: v.type,
                          services: v.services,
                          statusLabel: _statusLabel(v.status),
                          taxExpiryDays: _daysUntil(v.roadTaxExpiry),
                          insuranceExpiryDays: _daysUntil(v.insuranceExpiry),
                          photoPath: v.photoPath,
                          onTap: () => _openVehicleDetails(context, fleet, v),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: RentEasyTheme.primary,
        foregroundColor: RentEasyTheme.onPrimary,
        tooltip: 'Add vehicle',
        icon: const Icon(Icons.add),
        label: const Text('Add Vehicle'),
        onPressed: () async {
          final newVehicle = await Navigator.push<VehicleData>(
            context,
            MaterialPageRoute(builder: (_) => const AddVehicleScreen()),
          );

          if (newVehicle != null) {
            try {
              await fleet.addVehicle(newVehicle);

              if (!context.mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${newVehicle.plateNumber} added to fleet.'),
                ),
              );
            } catch (error) {
              if (!context.mounted) return;

              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(error.toString())));
            }
          }
        },
      ),
    );
  }

  Widget _buildSearchBar(FleetProvider fleet) {
    return SizedBox(
      height: 48,
      child: TextField(
        controller: _searchController,
        onChanged: fleet.setSearchQuery,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(fontSize: 13, color: RentEasyTheme.ink),
        decoration: InputDecoration(
          hintText: 'Search plate, make or model',
          hintStyle: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(fontSize: 13, color: RentEasyTheme.muted),
          prefixIcon: const Icon(Icons.search, color: RentEasyTheme.muted),
          filled: true,
          fillColor: RentEasyTheme.surface,
          contentPadding: EdgeInsets.zero,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: const BorderSide(color: RentEasyTheme.outline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: const BorderSide(
              color: RentEasyTheme.primary,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips(FleetProvider fleet) {
    return SizedBox(
      height: 48,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        children: [
          _buildChip(fleet, 'All', null),
          _buildChip(fleet, 'Available', VehicleStatus.available),
          _buildChip(fleet, 'Maintenance', VehicleStatus.maintenance),
          _buildChip(fleet, 'Rented', VehicleStatus.rented),
          _buildChip(fleet, 'Unavailable', VehicleStatus.unavailable),
        ],
      ),
    );
  }

  Widget _buildChip(FleetProvider fleet, String label, VehicleStatus? status) {
    return StatusFilterChip(
      label: label,
      count: fleet.countFor(status),
      selected: fleet.selectedStatus == status,
      onSelected: () => fleet.setSelectedStatus(status),
    );
  }

  Future<void> _openVehicleDetails(
    BuildContext context,
    FleetProvider fleet,
    VehicleData vehicle,
  ) async {
    try {
      final detailedVehicle = await fleet.getVehicleDetails(vehicle);

      if (!context.mounted) return;

      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => VehicleDetailsScreen(vehicle: detailedVehicle),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  int? _daysUntil(DateTime? date) {
    if (date == null) return null;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);

    return target.difference(today).inDays;
  }

  String _statusLabel(VehicleStatus status) {
    switch (status) {
      case VehicleStatus.available:
        return 'Available';
      case VehicleStatus.rented:
        return 'Rented';
      case VehicleStatus.maintenance:
        return 'Maintenance';
      case VehicleStatus.unavailable:
        return 'Unavailable';
    }
  }
}
