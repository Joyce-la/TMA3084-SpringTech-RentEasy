import 'package:material_ui/material_ui.dart';

/// The light-tinted rounded card wrapper used for Customer Info,
/// Vehicle & Schedule, and Add Driver.
/// Reusable across create and edit screens.
class RentalFormSectionCard extends StatelessWidget {
  const RentalFormSectionCard({
    super.key,
    required this.title,
    required this.children,
  });

  static const Color tint = Color(0xFFF1F1F5);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}
