import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/deposit.dart';
import '../../providers/deposit_provider.dart';
import '../../theme/rent_easy_typography.dart';
import '../../widgets/deposit_status_tag.dart';

class RefundDepositScreen extends StatefulWidget {
  const RefundDepositScreen({super.key, required this.deposit});

  final DepositData deposit;

  @override
  State<RefundDepositScreen> createState() => _RefundDepositScreenState();
}

class _RefundDepositScreenState extends State<RefundDepositScreen> {
  static const primary = Color(0xFF004AC6);
  static const ink = Color(0xFF111827);
  static const muted = Color(0xFF666C7A);
  static const outline = Color(0xFFE2E5EB);
  static const fieldGrey = Color(0xFFF1F3F5);

  late final TextEditingController _amountController;
  final _referenceController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _partial = false;
  String _method = 'Cash';

  bool get _isChecking => widget.deposit.status == DepositStatus.checking;

  @override
  void initState() {
    super.initState();
    _partial = _isChecking;
    _amountController = TextEditingController(
      text: _isChecking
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

  double get _deduction => (widget.deposit.collectedAmount - _amount)
      .clamp(0.0, widget.deposit.collectedAmount)
      .toDouble();

  bool get _canConfirm {
    final validAmount =
        _amount > 0 && _amount <= widget.deposit.collectedAmount;
    if (_isChecking) {
      return _partial &&
          validAmount &&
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
      backgroundColor: const Color(0xFFF6F7F9),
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
                              valueColor: primary,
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
                                      enabled: !_isChecking,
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
                                      enabled: true,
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
                            if (_isChecking) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Refund all options after the 3-day check (15 Nov).',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            _labeledField(
                              'Refund amount (RM) *',
                              TextField(
                                key: const Key('refund-amount'),
                                controller: _amountController,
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
                                decoration: _inputDecoration(
                                  errorText: _amount <= 0
                                      ? 'Required'
                                      : (_amount > deposit.collectedAmount
                                            ? 'Amount exceeds deposit'
                                            : null),
                                  fillColor: _partial
                                      ? Colors.white
                                      : fieldGrey,
                                ),
                              ),
                              helperText:
                                  'More than 0 and less than or equal to ${_money(deposit.collectedAmount)}',
                              helperStyle: RentEasyTypography.tabularNumbers,
                            ),
                            const SizedBox(height: 12),
                            _labelValue(
                              'Deduction (auto)',
                              _money(_deduction),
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
                              _labeledField(
                                'Reference no.',
                                TextField(
                                  key: const Key('refund-reference'),
                                  controller: _referenceController,
                                  style: RentEasyTypography.code,
                                  decoration: _inputDecoration(),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            _labeledField(
                              _isChecking ? 'Description *' : 'Description',
                              TextField(
                                key: const Key('refund-description'),
                                controller: _descriptionController,
                                maxLines: 3,
                                onChanged: (_) => setState(() {}),
                                decoration: _inputDecoration(
                                  hintText: 'Description',
                                  errorText:
                                      _isChecking &&
                                          _descriptionController.text
                                              .trim()
                                              .isEmpty
                                      ? 'Required'
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _buildBottomButtons(),
          ],
        ),
      ),
    );
  }

  void _confirm() {
    context.read<DepositProvider>().recordRefund(
      invoiceNumber: widget.deposit.invoiceNumber,
      refundAmount: _amount,
      description: _descriptionController.text,
    );
    Navigator.of(context).pop();
  }

  Widget _choiceButton({
    Key? key,
    required String label,
    required bool selected,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        key: key,
        onPressed: enabled ? onTap : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: selected ? primary : Colors.white,
          foregroundColor: selected ? Colors.white : primary,
          disabledBackgroundColor: const Color(0xFFECEEF2),
          disabledForegroundColor: muted,
          side: BorderSide(
            color: !enabled ? outline : (selected ? primary : outline),
            width: 1,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: !enabled
                ? muted
                : selected
                ? Colors.white
                : primary,
          ),
        ),
      ),
    );
  }

  Widget _methodButton(String method) {
    final selected = _method == method;
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: () => setState(() => _method = method),
        style: OutlinedButton.styleFrom(
          backgroundColor: selected ? primary : Colors.white,
          foregroundColor: selected ? Colors.white : primary,
          side: BorderSide(color: selected ? primary : outline),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
        ),
        child: Text(
          method,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: selected ? Colors.white : primary),
        ),
      ),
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

  Widget _buildBottomButtons() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
    child: Row(
      children: [
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: primary,
                elevation: 0,
                side: const BorderSide(color: outline),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                minimumSize: const Size(48, 48),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 4,
          child: SizedBox(
            height: 52,
            child: ElevatedButton(
              key: const Key('confirm-refund'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                minimumSize: const Size(48, 48),
              ),
              onPressed: _canConfirm ? _confirm : null,
              child: const Text(
                'Confirm refund',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _sectionCard(String title, Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: outline),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(color: ink, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );

  Widget _labeledField(
    String label,
    Widget field, {
    String? helperText,
    TextStyle? helperStyle,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: muted),
      ),
      const SizedBox(height: 6),
      field,
      if (helperText != null) ...[
        const SizedBox(height: 4),
        Text(
          helperText,
          style:
              helperStyle ??
              Theme.of(context).textTheme.labelSmall?.copyWith(color: muted),
        ),
      ],
    ],
  );

  Widget _labelValue(
    String label,
    String value, {
    Color valueColor = ink,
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
                ?.copyWith(color: muted),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(child: value),
      ],
    ),
  );

  InputDecoration _inputDecoration({
    String? hintText,
    String? errorText,
    Color fillColor = Colors.white,
  }) {
    return InputDecoration(
      hintText: hintText,
      errorText: errorText,
      filled: true,
      hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(color: muted),
      fillColor: fillColor,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFBA1A1A)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFBA1A1A), width: 2),
      ),
    );
  }

  String _money(double amount) => 'RM ${amount.toStringAsFixed(2)}';
}
