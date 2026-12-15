import 'package:material_ui/material_ui.dart';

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
        const Text(
          'File Uploaded:',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFDDDDE2),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    hasFile ? Icons.folder : Icons.upload_file,
                    size: 16,
                    color: Colors.black87,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      hasFile ? name : 'Upload file',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                  if (hasFile && onRemove != null) ...[
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: onRemove,
                      child: const Icon(
                        Icons.close,
                        size: 14,
                        color: Colors.black54,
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
