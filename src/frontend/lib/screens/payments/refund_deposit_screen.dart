import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/deposit.dart';
import '../../providers/deposit_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../theme/rent_easy_theme.dart';
import '../../theme/rent_easy_typography.dart';
import '../../widgets/action_button_bar.dart';
import '../../widgets/choice_toggle_button.dart';
import '../../widgets/deposit_status_tag.dart';
import '../../widgets/labeled_text_field.dart';

class RefundDepositScreen extends StatefulWidget {
  const RefundDepositScreen({super.key, required this.deposit});

  final DepositData deposit;

  @override
  State<RefundDepositScreen> createState() => _RefundDepositScreenState();
}

class _RefundDepositScreenState extends State<RefundDepositScreen> {
  late final TextEditingController _amountController;
  final _referenceController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _partial = false;
  String _method = 'Cash';
  bool _isSubmitting = false;

  bool _isChecking(DepositData deposit) =>
      deposit.status == DepositStatus.checking;

  @override
  void initState() {
    super.initState();
    _partial = _isChecking(widget.deposit);
    _amountController = TextEditingController(
      text: _isChecking(widget.deposit)
          ? ''
          : widget.deposit.collectedAmount.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  double get _amount => double.tryParse(_amountController.text.trim()) ?? 0.0;

  double _refundAvailable(DepositData deposit) =>
      (deposit.collectedAmount <
              deposit.totalDepositAmount - deposit.deductedAmount
          ? deposit.collectedAmount
          : deposit.totalDepositAmount - deposit.deductedAmount) -
      (deposit.refundedAmount ?? 0);

  double _deduction(DepositData deposit) =>
      (deposit.totalDepositAmount -
              _amount -
              (deposit.refundedAmount ?? 0) -
              deposit.deductedAmount)
          .clamp(0.0, deposit.totalDepositAmount)
          .toDouble();

  bool _canConfirm(DepositData deposit) {
    if (_isSubmitting) return false;
    final validAmount = _amount > 0 && _amount <= _refundAvailable(deposit);
    if (_isChecking(deposit)) {
      return _partial &&
          validAmount &&
          _deduction(deposit) + deposit.deductedAmount > 0 &&
          _descriptionController.text.trim().isNotEmpty;
    }
    return validAmount;
  }

  @override
  Widget build(BuildContext context) {
    final deposit = context.watch<DepositProvider>().deposits.firstWhere(
      (item) => item.invoiceNumber == widget.deposit.invoiceNumber,
      orElse: () => widget.deposit,
    );

    return Scaffold(
      backgroundColor: RentEasyTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ScrollConfiguration(
                behavior: const MaterialScrollBehavior().copyWith(
                  overscroll: false,
                ),
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionCard(
                        'Deposit',
                        Column(
                          children: [
                            _labelValue(
                              'Invoice no.',
                              deposit.invoiceNumber,
                              valueColor: RentEasyTheme.primary,
                              valueStyle: RentEasyTypography.code,
                            ),
                            _labelValue('Customer', deposit.customerName),
                            _labelValue(
                              'Car Type',
                              deposit.carType.isEmpty
                                  ? deposit.plateNumber
                                  : deposit.carType,
                              valueStyle: deposit.carType.isEmpty
                                  ? RentEasyTypography.code
                                  : null,
                            ),
                            _labelValue(
                              'Deposit collected',
                              _money(deposit.collectedAmount),
                              valueStyle: RentEasyTypography.tabularNumbers,
                            ),
                            if (deposit.returnedDate != null &&
                                deposit.returnedDate!.isNotEmpty)
                              _labelValue(
                                'Returned',
                                deposit.returnedDate!,
                                valueStyle: RentEasyTypography.tabularNumbers,
                              ),
                            _labelValueWidget(
                              'Status',
                              DepositStatusTag(status: deposit.status),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _sectionCard(
                        'Refund details',
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _labeledField(
                              'Refund type *',
                              Row(
                                children: [
                                  Expanded(
                                    child: _choiceButton(
                                      key: const Key('refund-all'),
                                      label: 'Refund all',
                                      selected: !_partial,
                                      enabled: !_isChecking(deposit),
                                      onTap: () {
                                        setState(() {
                                          _partial = false;
                                          _amountController.text = deposit
                                              .collectedAmount
                                              .toStringAsFixed(2);
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _choiceButton(
                                      key: const Key('refund-partial'),
                                      label: 'Partial refund',
                                      selected: _partial,
                                      enabled: _isChecking(deposit),
                                      onTap: () {
                                        if (_partial) return;
                                        setState(() {
                                          _partial = true;
                                          _amountController.clear();
                                        });
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_isChecking(deposit)) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Refund all options after the 3-day check (15 Nov).',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: RentEasyTheme.neutralInk,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            LabeledTextField(
                              inputKey: const Key('refund-amount'),
                              controller: _amountController,
                              label: 'Refund amount (RM) *',
                              style: RentEasyTypography.tabularNumbers,
                              readOnly: !_partial,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.]'),
                                ),
                              ],
                              onChanged: (_) => setState(() {}),
                              errorText: _amount <= 0
                                  ? 'Required'
                                  : (_amount > _refundAvailable(deposit)
                                        ? 'Amount exceeds deposit'
                                        : null),
                              fillColor: _partial
                                  ? RentEasyTheme.surface
                                  : RentEasyTheme.fieldFill,
                              helperText:
                                  'More than 0 and less than or equal to ${_money(_refundAvailable(deposit))}',
                              helperStyle: RentEasyTypography.tabularNumbers,
                            ),
                            const SizedBox(height: 12),
                            _labelValue(
                              'Deduction (auto)',
                              _money(_deduction(deposit)),
                              valueStyle: RentEasyTypography.tabularNumbers,
                            ),
                            const SizedBox(height: 12),
                            _labeledField(
                              'Refund method *',
                              Row(
                                children: [
                                  Expanded(child: _methodButton('Cash')),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _methodButton('Bank transfer'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (_method == 'Bank transfer') ...[
                              const SizedBox(height: 12),
                              LabeledTextField(
                                inputKey: const Key('refund-reference'),
                                controller: _referenceController,
                                label: 'Reference no.',
                                style: RentEasyTypography.code,
                                onChanged: (_) => setState(() {}),
                              ),
                            ],
                            const SizedBox(height: 12),
                            LabeledTextField(
                              inputKey: const Key('refund-description'),
                              controller: _descriptionController,
                              label: _isChecking(deposit)
                                  ? 'Description *'
                                  : 'Description',
                              hintText: 'Description',
                              maxLines: 3,
                              onChanged: (_) => setState(() {}),
                              errorText:
                                  _isChecking(deposit) &&
                                      _descriptionController.text.trim().isEmpty
                                  ? 'Required'
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _buildBottomButtons(deposit),
          ],
        ),
      ),
    );
  }

  Future<void> _confirm() async {
    final deposit =
        context
            .read<DepositProvider>()
            .deposits
            .where((item) => item.invoiceNumber == widget.deposit.invoiceNumber)
            .firstOrNull ??
        widget.deposit;
    if (!_canConfirm(deposit)) return;
    setState(() => _isSubmitting = true);
    final invoiceId = context
        .read<InvoiceProvider>()
        .invoices
        .where((item) => item.invoiceNumber == widget.deposit.invoiceNumber)
        .firstOrNull
        ?.invoiceId;
    try {
      await context.read<DepositProvider>().submitRefund(
        deposit: deposit,
        refundAmount: _amount,
        description: _descriptionController.text,
        method: _method,
        reference: _referenceController.text,
        invoiceId: invoiceId,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Widget _choiceButton({
    Key? key,
    required String label,
    required bool selected,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return ChoiceToggleButton(
      buttonKey: key,
      label: label,
      selected: selected,
      onPressed: enabled ? onTap : null,
    );
  }

  Widget _methodButton(String method) {
    return ChoiceToggleButton(
      label: method,
      selected: _method == method,
      onPressed: () => setState(() => _method = method),
    );
  }

  Widget _buildHeader() => Padding(
    padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.chevron_left, size: 28),
          onPressed: () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            'Refund deposit',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
        ),
      ],
    ),
  );

  Widget _buildBottomButtons(DepositData deposit) => ActionButtonBar(
    secondaryLabel: 'Cancel',
    primaryLabel: 'Confirm refund',
    onSecondaryPressed: () => Navigator.of(context).pop(),
    onPrimaryPressed: _canConfirm(deposit) ? _confirm : null,
    primaryKey: const Key('confirm-refund'),
  );

  Widget _sectionCard(String title, Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: RentEasyTheme.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: RentEasyTheme.outline),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(color: RentEasyTheme.ink, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );

  Widget _labeledField(String label, Widget field) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: RentEasyTheme.muted),
      ),
      const SizedBox(height: 6),
      field,
    ],
  );

  Widget _labelValue(
    String label,
    String value, {
    Color valueColor = RentEasyTheme.ink,
    TextStyle? valueStyle,
  }) => _labelValueWidget(
    label,
    Text(
      value,
      textAlign: TextAlign.right,
      style:
          valueStyle?.copyWith(color: valueColor) ??
          Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: valueColor, fontWeight: FontWeight.w600),
    ),
  );

  Widget _labelValueWidget(String label, Widget value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: RentEasyTheme.muted),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(child: value),
      ],
    ),
  );

  String _money(double amount) => 'RM ${amount.toStringAsFixed(2)}';
}
