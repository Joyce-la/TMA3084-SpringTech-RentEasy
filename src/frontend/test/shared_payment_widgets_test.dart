import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:src/screens/payments/payments_screen_components.dart';
import 'package:src/theme/rent_easy_theme.dart';
import 'package:src/widgets/action_button_bar.dart';
import 'package:src/widgets/choice_toggle_button.dart';
import 'package:src/widgets/labeled_text_field.dart';

void main() {
  testWidgets('ActionButtonBar forwards both button actions', (tester) async {
    var secondaryPressed = false;
    var primaryPressed = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: RentEasyTheme.light,
        home: Scaffold(
          body: ActionButtonBar(
            secondaryLabel: 'Cancel',
            primaryLabel: 'Confirm',
            onSecondaryPressed: () => secondaryPressed = true,
            onPrimaryPressed: () => primaryPressed = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Cancel'));
    await tester.tap(find.text('Confirm'));

    expect(secondaryPressed, isTrue);
    expect(primaryPressed, isTrue);
  });

  testWidgets('ChoiceToggleButton displays selection and forwards taps', (
    tester,
  ) async {
    var selected = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: RentEasyTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => ChoiceToggleButton(
              label: 'Bank transfer',
              selected: selected,
              onPressed: () => setState(() => selected = !selected),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Bank transfer'));
    await tester.pump();

    final toggleLabel = tester.widget<Text>(find.text('Bank transfer'));
    expect(selected, isTrue);
    expect(toggleLabel.style?.color, RentEasyTheme.onPrimary);
    expect(find.byType(OutlinedButton), findsNothing);
  });

  testWidgets('Payment section tabs use the separate segmented design', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: RentEasyTheme.light,
        home: Scaffold(
          body: buildPaymentsSectionTabs(
            depositsSelected: false,
            onInvoiceTap: () {},
            onDepositsTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Invoice'), findsOneWidget);
    expect(find.text('Deposits'), findsOneWidget);
    expect(find.byType(ChoiceToggleButton), findsNothing);
  });

  testWidgets('LabeledTextField exposes its key and validation messages', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: RentEasyTheme.light,
        home: Scaffold(
          body: LabeledTextField(
            inputKey: const Key('test-field'),
            controller: controller,
            label: 'Amount',
            helperText: 'Enter an amount',
            errorText: 'Required',
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('test-field')), findsOneWidget);
    expect(find.text('Amount'), findsOneWidget);
    expect(find.text('Enter an amount'), findsOneWidget);
    expect(find.text('Required'), findsOneWidget);
  });
}
