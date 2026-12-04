import 'package:material_ui/material_ui.dart';

class ActionButtonBar extends StatelessWidget {
  const ActionButtonBar({
    super.key,
    required this.secondaryLabel,
    required this.primaryLabel,
    required this.onSecondaryPressed,
    required this.onPrimaryPressed,
    this.secondaryKey,
    this.primaryKey,
    this.primaryIcon,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 16),
    this.secondaryFlex = 2,
    this.primaryFlex = 4,
    this.gap = 12,
  });

  final String secondaryLabel;
  final String primaryLabel;
  final VoidCallback onSecondaryPressed;
  final VoidCallback? onPrimaryPressed;
  final Key? secondaryKey;
  final Key? primaryKey;
  final Widget? primaryIcon;
  final EdgeInsetsGeometry padding;
  final int secondaryFlex;
  final int primaryFlex;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            flex: secondaryFlex,
            child: SizedBox(
              height: 52,
              child: OutlinedButton(
                key: secondaryKey,
                onPressed: onSecondaryPressed,
                child: Text(secondaryLabel),
              ),
            ),
          ),
          SizedBox(width: gap),
          Expanded(
            flex: primaryFlex,
            child: SizedBox(
              height: 52,
              child: ElevatedButton(
                key: primaryKey,
                onPressed: onPrimaryPressed,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (primaryIcon != null) ...[
                      primaryIcon!,
                      const SizedBox(width: 8),
                    ],
                    Flexible(child: Text(primaryLabel)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
