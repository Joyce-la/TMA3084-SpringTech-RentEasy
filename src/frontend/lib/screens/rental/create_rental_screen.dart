import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:src/models/vehicle.dart';
import 'package:src/providers/fleet_provider.dart';
import 'package:src/screens/maintenance/maintenance_page_header.dart';
import 'package:src/widgets/rental_file_upload_chip.dart';
import 'package:src/widgets/rental_form_section_card.dart';
import 'package:src/widgets/rental_pill_input_field.dart';
import 'package:src/widgets/rental_summary_chip.dart';

/// Manual "Create New Rental" form (UI only, not connected to a provider yet).
class CreateRentalScreen extends StatefulWidget {
  const CreateRentalScreen({
    super.key,
    this.initialVehicle,
    this.initialPickup,
    this.initialReturn,
  });

  /// Pre-filled values when opened from the calendar's available-car list.
  final VehicleData? initialVehicle;
  final DateTime? initialPickup;
  final DateTime? initialReturn;

  @override
  State<CreateRentalScreen> createState() => _CreateRentalScreenState();
}

class _CreateRentalScreenState extends State<CreateRentalScreen> {
  static const Color _navy = Color(0xFF071957);
  static const double _gap = 14;

  final _formKey = GlobalKey<FormState>();

  // Customer info
  final _nameController = TextEditingController();
  final _icController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emergencyController = TextEditingController();

  // Vehicle & schedule
  final _rateController = TextEditingController();
  final _pickupController = TextEditingController();
  final _returnController = TextEditingController();
  final _depositController = TextEditingController();
  final _deliveryController = TextEditingController();
  final _outstationController = TextEditingController();
  final _addOnsController = TextEditingController();
  final _discountController = TextEditingController();

  // Driver
  final _driverNameController = TextEditingController();
  final _driverPhoneController = TextEditingController();
  final _driverFeeController = TextEditingController();

  VehicleData? _selectedVehicle;
  DateTime? _pickupDateTime;
  DateTime? _returnDateTime;
  String? _uploadedFileName;

  @override
  void initState() {
    super.initState();
    final plate = widget.initialVehicle?.plateNumber;
    if (plate != null) {
      // Match by plate so the dropdown gets an item from its own list.
      for (final v in _selectableVehicles) {
        if (v.plateNumber == plate) {
          _selectedVehicle = v;
          break;
        }
      }
    }
    final pickup = widget.initialPickup;
    if (pickup != null) {
      _pickupDateTime = pickup;
      _pickupController.text = _formatDateTime(pickup);
    }
    final returning = widget.initialReturn;
    if (returning != null) {
      _returnDateTime = returning;
      _returnController.text = _formatDateTime(returning);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _nameController,
      _icController,
      _phoneController,
      _emergencyController,
      _rateController,
      _pickupController,
      _returnController,
      _depositController,
      _deliveryController,
      _outstationController,
      _addOnsController,
      _discountController,
      _driverNameController,
      _driverPhoneController,
      _driverFeeController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Calculations
  // ---------------------------------------------------------------------------

  double _amount(TextEditingController controller) =>
      double.tryParse(controller.text.trim()) ?? 0;

  int get _rentalDays {
    final pickup = _pickupDateTime;
    final returning = _returnDateTime;
    if (pickup == null || returning == null || !returning.isAfter(pickup)) {
      return 0;
    }
    final days = (returning.difference(pickup).inHours / 24).ceil();
    return days < 1 ? 1 : days;
  }

  /// Base rental fee + extra charges, before discount (FR-09 steps 1-3).
  double get _chargesBeforeDiscount =>
      _amount(_rateController) * _rentalDays +
      _amount(_deliveryController) +
      _amount(_outstationController) +
      _amount(_addOnsController) +
      _amount(_driverFeeController);

  /// Rental total excluding deposit
  double get _rentalTotal {
    final total = _chargesBeforeDiscount - _amount(_discountController);
    return total < 0 ? 0 : total;
  }

  /// Amount shown as "Total Rental Fee": rental total + deposit.
  double get _totalWithDeposit => _rentalTotal + _amount(_depositController);

  /// Vehicles that can be picked: the same fleet the Fleet screen shows,
  /// minus cars in maintenance or unavailable. Real availability for the
  /// chosen dates (FR-07 / BR-03) is re-checked when saving is connected.
  List<VehicleData> get _selectableVehicles => context
      .read<FleetProvider>()
      .vehicles
      .where(
        (v) =>
            v.status != VehicleStatus.maintenance &&
            v.status != VehicleStatus.unavailable,
      )
      .toList();

  // ---------------------------------------------------------------------------
  // Formatting & validation
  // ---------------------------------------------------------------------------

  static String _formatDateTime(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    final hour12 = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final period = value.hour < 12 ? 'am' : 'pm';
    return '${two(value.day)}/${two(value.month)}/${value.year}, '
        '$hour12:${two(value.minute)} $period';
  }

  static String? _required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Required' : null;

  static String? _requiredAmount(String? value) {
    final requiredError = _required(value);
    if (requiredError != null) return requiredError;
    return double.tryParse(value!.trim()) == null ? 'Invalid amount' : null;
  }

  static String? _phone(String? value, {bool required = true}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return required ? 'Required' : null;
    return RegExp(r'^\+?[\d\s-]{9,15}$').hasMatch(text)
        ? null
        : 'Invalid phone number';
  }

  String? _validateDiscount(String? value) {
    final discount = double.tryParse(value?.trim() ?? '') ?? 0;
    return discount > _chargesBeforeDiscount
        ? 'Discount cannot exceed the total rental fee'
        : null;
  }

  String? _validateReturn(String? value) {
    final requiredError = _required(value);
    if (requiredError != null) return requiredError;
    final pickup = _pickupDateTime;
    final returning = _returnDateTime;
    if (pickup != null && returning != null && !returning.isAfter(pickup)) {
      return 'Must be after pickup';
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  Future<void> _pickDateTime({required bool isPickup}) async {
    final now = DateTime.now();
    final current = isPickup ? _pickupDateTime : _returnDateTime;
    final initial =
        current ??
        (isPickup
            ? now
            : (_pickupDateTime ?? now).add(const Duration(days: 1)));

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return;

    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      if (isPickup) {
        _pickupDateTime = picked;
        _pickupController.text = _formatDateTime(picked);
      } else {
        _returnDateTime = picked;
        _returnController.text = _formatDateTime(picked);
      }
    });
    _formKey.currentState?.validate();
  }

  void _pickFile() {
    // TODO: hook up a file picker (image_picker cannot pick PDFs; consider
    // adding file_picker) once uploads are connected to the backend.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('File upload is not connected yet.')),
    );
  }

  void _onSave() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all required fields')),
      );
      return;
    }
    // TODO: (when connected) re-check availability with the backend and show
    // "Vehicle is already booked for these dates" on conflict (FR-08), then
    // save through RentalProvider and show a success message.
    Navigator.pop(context);
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  void _recalculate(String _) => setState(() {});

  Widget _pair(Widget left, Widget right) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: _gap),
        Expanded(child: right),
      ],
    );
  }

  Widget _triple(Widget a, Widget b, Widget c) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: 10),
        Expanded(child: b),
        const SizedBox(width: 10),
        Expanded(child: c),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const MaintenancePageHeader(title: 'Create New Rental'),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: [
                    _buildCustomerSection(),
                    const SizedBox(height: 14),
                    _buildVehicleSection(),
                    const SizedBox(height: 14),
                    _buildDriverSection(),
                    const SizedBox(height: 14),
                    RentalFileUploadChip(
                      fileName: _uploadedFileName,
                      onTap: _pickFile,
                      onRemove: () => setState(() => _uploadedFileName = null),
                    ),
                    const SizedBox(height: 14),
                    RentalSummaryChip(
                      rentalDays: _rentalDays,
                      deposit: _amount(_depositController),
                      totalFee: _totalWithDeposit,
                    ),
                  ],
                ),
              ),
            ),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerSection() {
    return RentalFormSectionCard(
      title: 'Customer Info',
      children: [
        _pair(
          RentalPillInputField(
            label: 'Full Name *',
            controller: _nameController,
            validator: _required,
          ),
          RentalPillInputField(
            label: 'IC / Passport *',
            controller: _icController,
            hintText: '010101-13-0101',
            validator: _required,
          ),
        ),
        const SizedBox(height: 12),
        _pair(
          RentalPillInputField(
            label: 'Phone Number *',
            controller: _phoneController,
            hintText: '012-3456789',
            keyboardType: TextInputType.phone,
            validator: _phone,
          ),
          RentalPillInputField(
            label: 'Emergency Contact',
            controller: _emergencyController,
            hintText: '013-4545676',
            keyboardType: TextInputType.phone,
            validator: (v) => _phone(v, required: false),
          ),
        ),
      ],
    );
  }

  Widget _buildVehicleSection() {
    return RentalFormSectionCard(
      title: 'Vehicle & Schedule',
      children: [
        _pair(
          RentalPillDropdownField<VehicleData>(
            label: 'Select Vehicle *',
            value: _selectedVehicle,
            hintText: 'Choose vehicle',
            items: _selectableVehicles
                .map(
                  (vehicle) => DropdownMenuItem(
                    value: vehicle,
                    child: Text(
                      '${vehicle.name} (${vehicle.plateNumber})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (vehicle) => setState(() => _selectedVehicle = vehicle),
            validator: (vehicle) => vehicle == null ? 'Required' : null,
          ),
          RentalPillInputField.amount(
            label: 'Rental Rate per day *',
            controller: _rateController,
            validator: _requiredAmount,
            onChanged: _recalculate,
          ),
        ),
        const SizedBox(height: 12),
        _pair(
          RentalPillInputField(
            label: 'Pickup Date/Time *',
            controller: _pickupController,
            hintText: 'dd/mm/yy, 00:00am/pm',
            readOnly: true,
            onTap: () => _pickDateTime(isPickup: true),
            validator: _required,
          ),
          RentalPillInputField(
            label: 'Return Date/Time *',
            controller: _returnController,
            hintText: 'dd/mm/yy, 00:00am/pm',
            readOnly: true,
            onTap: () => _pickDateTime(isPickup: false),
            validator: _validateReturn,
          ),
        ),
        const SizedBox(height: 12),
        _pair(
          RentalPillInputField.amount(
            label: 'Deposit *',
            controller: _depositController,
            validator: _requiredAmount,
            onChanged: _recalculate,
          ),
          RentalPillInputField.amount(
            label: 'Delivery Fee *',
            controller: _deliveryController,
            validator: _requiredAmount,
            onChanged: _recalculate,
          ),
        ),
        const SizedBox(height: 12),
        _triple(
          RentalPillInputField.amount(
            label: 'Outstation Fee',
            controller: _outstationController,
            onChanged: _recalculate,
          ),
          RentalPillInputField.amount(
            label: 'Add-ons',
            controller: _addOnsController,
            onChanged: _recalculate,
          ),
          RentalPillInputField.amount(
            label: 'Discount',
            controller: _discountController,
            validator: _validateDiscount,
            onChanged: _recalculate,
          ),
        ),
      ],
    );
  }

  Widget _buildDriverSection() {
    return RentalFormSectionCard(
      title: 'Add Driver',
      children: [
        _pair(
          RentalPillInputField(
            label: 'Full Name',
            controller: _driverNameController,
          ),
          RentalPillInputField(
            label: 'Phone Number',
            controller: _driverPhoneController,
            hintText: '012-3456789',
            keyboardType: TextInputType.phone,
            validator: (v) => _phone(v, required: false),
          ),
        ),
        const SizedBox(height: 12),
        _pair(
          RentalPillInputField.amount(
            label: 'Driver Fee',
            controller: _driverFeeController,
            onChanged: _recalculate,
          ),
          const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(999),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 46,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFDDDDE2),
                  foregroundColor: Colors.black,
                  shape: shape,
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 46,
              child: FilledButton(
                onPressed: _onSave,
                style: FilledButton.styleFrom(
                  backgroundColor: _navy,
                  foregroundColor: Colors.white,
                  shape: shape,
                ),
                child: const Text(
                  'Save',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
