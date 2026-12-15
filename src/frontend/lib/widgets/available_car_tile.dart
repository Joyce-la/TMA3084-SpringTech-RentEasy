import 'package:material_ui/material_ui.dart';
import 'package:src/widgets/vehicle_photo.dart';

/// Grid tile on the Available Car screen: vehicle photo (or car icon when
/// there is no photo) in a tinted rounded box, with "Name (Plate)" below.
class AvailableCarTile extends StatelessWidget {
  const AvailableCarTile({
    super.key,
    required this.name,
    required this.plateNumber,
    required this.onTap,
    this.photoPath,
  });

  final String name;
  final String plateNumber;
  final String? photoPath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Expanded(
            child: VehiclePhoto(
              path: photoPath,
              width: double.infinity,
              radius: 16,
              iconSize: 72,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$name ($plateNumber)',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
