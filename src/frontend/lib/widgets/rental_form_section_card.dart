import 'package:material_ui/material_ui.dart';
import 'package:src/theme/rent_easy_theme.dart';

/// The light-tinted rounded card wrapper used for Customer Info,
/// Vehicle & Schedule, and Add Driver.
/// Reusable across create and edit screens.
class RentalFormSectionCard extends StatelessWidget {
  const RentalFormSectionCard({
    super.key,
    required this.title,
    required this.children,
  });

  static const Color tint = RentEasyTheme.canvas;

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
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: RentEasyTheme.ink),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}
