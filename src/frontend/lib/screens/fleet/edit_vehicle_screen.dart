import 'package:material_ui/material_ui.dart';
import 'package:src/widgets/vehicle_photo.dart';

import '../../mock_data/vehicles.dart';
import '../../theme/rent_easy_theme.dart';

class EditVehicleScreen extends StatefulWidget {
  const EditVehicleScreen({super.key, required this.vehicle});

  final VehicleData vehicle;

  @override
  State<EditVehicleScreen> createState() => _EditVehicleScreenState();
}

class _EditVehicleScreenState extends State<EditVehicleScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController plateController;
  late final TextEditingController makeController;
  late final TextEditingController modelController;
  late final TextEditingController policyController;
  late final TextEditingController insuranceDateController;
  late final TextEditingController roadTaxDateController;

  late final List<String> vehicleTypes;
  late String selectedType;
  late VehicleStatus selectedStatus;
  DateTime? insuranceExpiry;
  DateTime? roadTaxExpiry;
  String? photoPath;

  @override
  void initState() {
    super.initState();
    final v = widget.vehicle;

    final trimmed = v.name.trim();
    final space = trimmed.indexOf(' ');
    final make = space == -1 ? trimmed : trimmed.substring(0, space);
    final model = space == -1 ? '' : trimmed.substring(space + 1);

    plateController = TextEditingController(text: v.plateNumber);
    makeController = TextEditingController(text: make);
    modelController = TextEditingController(text: model);
    policyController = TextEditingController(text: v.insuranceNumber);
    insuranceDateController = TextEditingController(
      text: v.insuranceExpiry == null ? '' : formatDate(v.insuranceExpiry!),
    );
    roadTaxDateController = TextEditingController(
      text: v.roadTaxExpiry == null ? '' : formatDate(v.roadTaxExpiry!),
    );

    vehicleTypes = [
      'Sedan',
      'Hatchback',
      'SUV',
      'MPV',
      'Pickup',
      if (!['Sedan', 'Hatchback', 'SUV', 'MPV', 'Pickup'].contains(v.type))
        v.type,
    ];
    selectedType = v.type;
    selectedStatus = v.status;
    insuranceExpiry = v.insuranceExpiry;
    roadTaxExpiry = v.roadTaxExpiry;
    photoPath = v.photoPath;
  }

  @override
  void dispose() {
    plateController.dispose();
    makeController.dispose();
    modelController.dispose();
    policyController.dispose();
    insuranceDateController.dispose();
    roadTaxDateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RentEasyTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Vehicle Photo',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ),
                      VehiclePhotoPicker(
                        path: photoPath,
                        onChanged: (p) => setState(() => photoPath = p),
                      ),
                      const SizedBox(height: 20),
                      buildVehicleInfoSection(),
                      const SizedBox(height: 20),
                      buildInsuranceSection(),
                    ],
                  ),
                ),
              ),
            ),
            buildBottomButtons(),
          ],
        ),
      ),
    );
  }

  Widget buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.chevron_left, size: 28),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 4),
          Text(
            'Edit Vehicle',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
        ],
      ),
    );
  }

  Widget buildVehicleInfoSection() {
    return buildSection(
      title: 'Vehicle Info',
      children: [
        buildTwoColumns(
          buildLabeled(
            'Plate Number',
            TextFormField(
              controller: plateController,
              readOnly: true,
              decoration: fieldDecoration(null).copyWith(
                fillColor: RentEasyTheme.neutralContainer,
                suffixIcon: const Icon(Icons.lock_outline, size: 18),
              ),
            ),
          ),
          buildLabeled(
            'Vehicle Type *',
            DropdownButtonFormField<String>(
              initialValue: selectedType,
              decoration: fieldDecoration(null),
              borderRadius: BorderRadius.circular(12),
              items: vehicleTypes
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => selectedType = value);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        buildTwoColumns(
          buildLabeled(
            'Make *',
            TextFormField(
              controller: makeController,
              textCapitalization: TextCapitalization.words,
              decoration: fieldDecoration('Proton'),
              validator: requiredValidator,
            ),
          ),
          buildLabeled(
            'Model *',
            TextFormField(
              controller: modelController,
              textCapitalization: TextCapitalization.words,
              decoration: fieldDecoration('X50 Flagship'),
              validator: requiredValidator,
            ),
          ),
        ),
        const SizedBox(height: 12),
        buildLabeled(
          'Status *',
          DropdownButtonFormField<VehicleStatus>(
            initialValue: selectedStatus,
            decoration: fieldDecoration(null),
            borderRadius: BorderRadius.circular(12),
            items: VehicleStatus.values
                .map(
                  (s) => DropdownMenuItem(value: s, child: Text(statusText(s))),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => selectedStatus = value);
            },
          ),
        ),
      ],
    );
  }

  Widget buildInsuranceSection() {
    return buildSection(
      title: 'Insurance and Road Tax',
      children: [
        buildLabeled(
          'Insurance Policy No. *',
          TextFormField(
            controller: policyController,
            textCapitalization: TextCapitalization.characters,
            decoration: fieldDecoration('POL-998822'),
            validator: requiredValidator,
          ),
        ),
        const SizedBox(height: 12),
        buildTwoColumns(
          buildLabeled(
            'Insurance Expiry Date *',
            buildDateField(
              controller: insuranceDateController,
              current: () => insuranceExpiry,
              onPicked: (date) => insuranceExpiry = date,
            ),
          ),
          buildLabeled(
            'Road Tax Expiry Date *',
            buildDateField(
              controller: roadTaxDateController,
              current: () => roadTaxExpiry,
              onPicked: (date) => roadTaxExpiry = date,
            ),
          ),
        ),
      ],
    );
  }

  Widget buildSection({required String title, required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title, style: Theme.of(context).textTheme.titleSmall),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: RentEasyTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RentEasyTheme.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ],
    );
  }

  Widget buildTwoColumns(Widget left, Widget right) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 16),
        Expanded(child: right),
      ],
    );
  }

  Widget buildLabeled(String label, Widget field) {
    return Column(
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
  }

  Widget buildDateField({
    required TextEditingController controller,
    required DateTime? Function() current,
    required ValueChanged<DateTime> onPicked,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      decoration: fieldDecoration('dd/mm/yyyy').copyWith(
        suffixIcon: const Icon(
          Icons.calendar_month,
          color: RentEasyTheme.muted,
        ),
      ),
      validator: requiredValidator,
      onTap: () async {
        final now = DateTime.now();
        final existing = current() ?? now;
        final earliest = DateTime(now.year - 1);
        final picked = await showDatePicker(
          context: context,
          initialDate: existing,
          firstDate: existing.isBefore(earliest) ? existing : earliest,
          lastDate: DateTime(
            existing.year > now.year + 10 ? existing.year : now.year + 10,
          ),
        );

        if (picked != null) {
          onPicked(picked);
          controller.text = formatDate(picked);
        }
      },
    );
  }

  InputDecoration fieldDecoration(String? hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: RentEasyTheme.muted),
      filled: true,
      fillColor: RentEasyTheme.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: RentEasyTheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: RentEasyTheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: RentEasyTheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: RentEasyTheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: RentEasyTheme.error, width: 1.5),
      ),
    );
  }

  Widget buildBottomButtons() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 1,
            child: SizedBox(
              height: 48,
              child: FilledButton(onPressed: submit, child: const Text('Save')),
            ),
          ),
        ],
      ),
    );
  }

  void submit() {
    if (!_formKey.currentState!.validate()) return;

    final original = widget.vehicle;
    final updated = VehicleData(
      vehicleId: original.vehicleId,
      photoPath: photoPath,
      plateNumber: original.plateNumber,
      name: '${makeController.text.trim()} ${modelController.text.trim()}',
      type: selectedType,
      status: selectedStatus,
      insuranceNumber: policyController.text.trim(),
      insuranceCompany: original.insuranceCompany,
      insuranceExpiry: insuranceExpiry,
      roadTaxExpiry: roadTaxExpiry,
      maintenanceRecords: original.maintenanceRecords,
      serviceCount: original.serviceCount,
    );

    Navigator.pop(context, updated);
  }

  String? requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required';
    return null;
  }

  String formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  String statusText(VehicleStatus status) {
    switch (status) {
      case VehicleStatus.available:
        return 'Available';
      case VehicleStatus.rented:
        return 'Rented';
      case VehicleStatus.maintenance:
        return 'Maintenance';
      case VehicleStatus.unavailable:
        return 'Unavailable';
    }
  }
}
