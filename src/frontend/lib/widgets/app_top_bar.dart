import 'package:material_ui/material_ui.dart';
import 'package:src/theme/rent_easy_typography.dart';

class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.titleSuffix,
    this.onAssistantTap,
    this.onProfileTap,
    this.roleToggle,
  });

  final String title;
  final String? titleSuffix;
  final VoidCallback? onAssistantTap;
  final VoidCallback? onProfileTap;
  final Widget? roleToggle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: title),
                if (titleSuffix != null)
                  TextSpan(
                    text: '  $titleSuffix',
                    style: RentEasyTypography.tabularNumbers.copyWith(
                      fontFamily: RentEasyTypography.bodyFontFamily,
                      color: const Color(0xFF495C95),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
            style: Theme.of(context).textTheme.headlineLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 12),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (roleToggle != null) ...[roleToggle!, const SizedBox(width: 12)],
            _HeaderIcon(
              icon: Icons.smart_toy_outlined,
              tooltip: 'AI assistant',
              onTap: onAssistantTap,
            ),
            const SizedBox(width: 8),
            _HeaderIcon(
              icon: Icons.person,
              tooltip: 'Profile',
              onTap: onProfileTap,
            ),
          ],
        ),
      ],
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        icon: CircleAvatar(
          radius: 17,
          backgroundColor: const Color(0xFFF1F3F5),
          child: Icon(icon, size: 19, color: const Color(0xFF111827)),
        ),
      ),
    );
  }
}
