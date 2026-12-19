import 'package:material_ui/material_ui.dart';
import 'package:src/models/vehicle.dart';
import 'package:src/screens/maintenance/maintenance_page_header.dart';
import 'package:src/screens/rental/create_rental_screen.dart';
import 'package:src/widgets/available_car_tile.dart';
import 'package:src/theme/rent_easy_theme.dart';

/// Method 1 of creating a rental: after picking a date range on the
/// calendar, the user chooses one of the free cars here, which opens
/// Create New Rental with that car and the dates already filled in.
class AvailableCarScreen extends StatelessWidget {
  const AvailableCarScreen({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.vehicles,
  });

  final DateTime startDate;
  final DateTime endDate;
  final List<VehicleData> vehicles;

  void _openCreateRental(BuildContext context, VehicleData vehicle) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateRentalScreen(
          initialVehicle: vehicle,
          initialPickup: DateTime(
            startDate.year,
            startDate.month,
            startDate.day,
            9,
          ),
          initialReturn: DateTime(
            endDate.year,
            endDate.month,
            endDate.day + 1,
            9,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RentEasyTheme.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MaintenancePageHeader(title: 'Available Car'),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                itemCount: vehicles.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 20,
                  crossAxisSpacing: 20,
                  childAspectRatio: 0.95,
                ),
                itemBuilder: (context, index) {
                  final vehicle = vehicles[index];
                  return AvailableCarTile(
                    name: vehicle.name,
                    plateNumber: vehicle.plateNumber,
                    photoPath: vehicle.photoPath,
                    onTap: () => _openCreateRental(context, vehicle),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
