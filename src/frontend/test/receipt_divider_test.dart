import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:src/widgets/receipt_divider.dart';

void main() {
  testWidgets('ReceiptDivider spans its available width', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SizedBox(width: 240, child: ReceiptDivider())),
      ),
    );

    expect(tester.getSize(find.byType(ReceiptDivider)), const Size(240, 1));
  });
}
