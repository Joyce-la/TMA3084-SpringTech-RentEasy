import 'package:material_ui/material_ui.dart';

import '../theme/rent_easy_theme.dart';

class ChoiceToggleButton extends StatelessWidget {
  const ChoiceToggleButton({
    super.key,
    this.buttonKey,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.height = 52,
  });

  final Key? buttonKey;
  final String label;
  final bool selected;
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(999);
    final disabled = onPressed == null;

    final backgroundColor = disabled
        ? RentEasyTheme.neutralContainer
        : selected
        ? RentEasyTheme.primary
        : RentEasyTheme.surface;

    final textColor = disabled
        ? RentEasyTheme.muted
        : selected
        ? RentEasyTheme.onPrimary
        : RentEasyTheme.primary;

    final borderColor = disabled
        ? RentEasyTheme.outline
        : selected
        ? RentEasyTheme.primary
        : RentEasyTheme.outline;

    return SizedBox(
      height: height,
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: borderRadius,
          border: Border.all(color: borderColor),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: buttonKey,
            onTap: disabled ? null : onPressed,
            borderRadius: borderRadius,
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            splashColor: Colors.transparent,
            child: Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: textColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
