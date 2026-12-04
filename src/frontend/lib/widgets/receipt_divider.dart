import 'package:material_ui/material_ui.dart';

class ReceiptDivider extends StatelessWidget {
  const ReceiptDivider({super.key, this.color = const Color(0xFFE2E5EB)});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      child: CustomPaint(painter: _DashedLinePainter(color: color)),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height;
    for (var start = 0.0; start < size.width; start += 6) {
      final end = (start + 3).clamp(0.0, size.width);
      canvas.drawLine(
        Offset(start, size.height / 2),
        Offset(end, size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) =>
      color != oldDelegate.color;
}
