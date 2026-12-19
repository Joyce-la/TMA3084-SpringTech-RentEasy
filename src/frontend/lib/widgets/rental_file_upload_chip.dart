import 'package:material_ui/material_ui.dart';
import 'package:src/theme/rent_easy_theme.dart';

/// "File Uploaded:" row with a pill chip showing the attached file name,
/// or an upload prompt when nothing is attached yet.
class RentalFileUploadChip extends StatelessWidget {
  const RentalFileUploadChip({
    super.key,
    required this.onTap,
    this.fileName,
    this.onRemove,
  });

  final String? fileName;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final name = fileName;
    final hasFile = name != null && name.isNotEmpty;

    return Row(
      children: [
        Text(
          'File Uploaded:',
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: RentEasyTheme.ink),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: RentEasyTheme.fieldFill,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    hasFile ? Icons.folder : Icons.upload_file,
                    size: 16,
                    color: RentEasyTheme.neutralInk,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      hasFile ? name : 'Upload file',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: RentEasyTheme.muted),
                    ),
                  ),
                  if (hasFile && onRemove != null) ...[
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: onRemove,
                      child: const Icon(
                        Icons.close,
                        size: 14,
                        color: RentEasyTheme.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
