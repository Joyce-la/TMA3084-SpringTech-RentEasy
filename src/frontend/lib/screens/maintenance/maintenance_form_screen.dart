import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:src/models/maintenance_record.dart';
import 'package:src/providers/maintenance_provider.dart';
import 'package:src/screens/maintenance/maintenance_page_header.dart';
import 'package:src/theme/rent_easy_theme.dart';

class MaintenanceFormScreen extends StatefulWidget {
  const MaintenanceFormScreen({super.key, this.record});

  final MaintenanceRecord? record;

  @override
  State<MaintenanceFormScreen> createState() => _MaintenanceFormScreenState();
}

class _MaintenanceFormScreenState extends State<MaintenanceFormScreen> {
  static const _navy = RentEasyTheme.primary;
  static const _error = RentEasyTheme.error;
  static const _sectionGrey = RentEasyTheme.surface;
  static const _borderGrey = RentEasyTheme.outline;

  final _formKey = GlobalKey<FormState>();
  final _otherServiceAnchor = GlobalKey();
  final _vehicleAnchor = GlobalKey();
  final _endDateAnchor = GlobalKey();
  final _costAnchor = GlobalKey();
  final _workshopAnchor = GlobalKey();
  final _completionDateAnchor = GlobalKey();
  late final TextEditingController _serviceController;
  late final TextEditingController _workshopController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _costController;
  late DateTime _startDate;
  DateTime? _endDate;
  DateTime? _completionDate;
  String? _endDateError;
  String? _completionDateError;
  bool _hasAttemptedSave = false;
  bool _isSaving = false;
  bool _serviceOtherTouched = false;
  bool _costTouched = false;
  bool _workshopTouched = false;
  bool _isCompleted = false;
  late MaintenanceCategory _category;
  late String _selectedServiceType;
  int? _vehicleId;

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    _serviceController = TextEditingController();
    _workshopController = TextEditingController(text: record?.workshop ?? '');
    _descriptionController = TextEditingController(
      text: record?.description ?? '',
    );
    _costController = TextEditingController(
      text: record == null ? '' : record.cost.toStringAsFixed(2),
    );
    _startDate = record?.startDate ?? DateTime.now();
    _endDate = record?.endDate;
    _category = record?.category ?? MaintenanceCategory.repair;
    _isCompleted = record?.status == MaintenanceRecordStatus.completed;
    _completionDate = record?.completedDate;
    final options = _serviceOptions(_category);
    if (record == null || options.contains(record.serviceType)) {
      _selectedServiceType = record?.serviceType ?? options.first;
    } else {
      _selectedServiceType = 'Other';
      _serviceController.text = record.serviceType;
    }
    _vehicleId = record?.vehicleId;
  }

  @override
  void dispose() {
    _serviceController.dispose();
    _workshopController.dispose();
    _descriptionController.dispose();
    _costController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MaintenanceProvider>();
    final vehicles = provider.vehicles;
    _vehicleId ??= vehicles.isEmpty
        ? null
        : provider.vehicleIdFor(vehicles.first);

    return Scaffold(
      backgroundColor: RentEasyTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            MaintenancePageHeader(
              title: widget.record == null
                  ? 'Add Maintenance'
                  : 'Edit Maintenance',
            ),
            Expanded(
              child: Theme(
                data: Theme.of(context).copyWith(
                  colorScheme: Theme.of(context).colorScheme
                      .copyWith(error: _error),
                ),
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Column(
                      children: [
                        _section('Service', [
                          _labeled(
                            'Category *',
                            DropdownButtonFormField<MaintenanceCategory>(
                              key: const Key('maintenance-category'),
                              initialValue: _category,
                              decoration: _fieldDecoration().copyWith(
                                suffixIcon: IconButton(
                                  tooltip: 'About this category',
                                  onPressed: _showCategoryHelp,
                                  icon: const Icon(Icons.info_outline),
                                ),
                              ),
                              items: MaintenanceCategory.values
                                  .map(
                                    (category) => DropdownMenuItem(
                                      value: category,
                                      child: Text(category.label),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (category) {
                                if (category == null) return;
                                setState(() {
                                  _category = category;
                                  _selectedServiceType = _serviceOptions(
                                    category,
                                  ).first;
                                  _serviceController.clear();
                                  _endDateError = null;
                                  _completionDateError = null;
                                });
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                          _labeled(
                            'Service type *',
                            DropdownButtonFormField<String>(
                              key: const Key('maintenance-service-type'),
                              initialValue: _selectedServiceType,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              decoration: _fieldDecoration(),
                              items: _serviceOptions(_category)
                                  .map(
                                    (service) => DropdownMenuItem(
                                      value: service,
                                      child: Text(service),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (service) {
                                if (service != null) {
                                  setState(
                                    () => _selectedServiceType = service,
                                  );
                                }
                              },
                              validator: (value) => value == null
                                  ? 'Choose a service type'
                                  : null,
                            ),
                          ),
                          if (_selectedServiceType == 'Other') ...[
                            const SizedBox(height: 12),
                            _labeled(
                              'Describe the service *',
                              KeyedSubtree(
                                key: _otherServiceAnchor,
                                child: TextFormField(
                                  key: const Key('maintenance-service'),
                                  controller: _serviceController,
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  onChanged: (_) => setState(() {
                                    _serviceOtherTouched = true;
                                  }),
                                  decoration: _fieldDecoration(),
                                  validator: _required,
                                ),
                              ),
                            ),
                          ],
                        ]),
                        const SizedBox(height: 20),
                        _section('Vehicle and Schedule', [
                          _labeled(
                            'Vehicle *',
                            KeyedSubtree(
                              key: _vehicleAnchor,
                              child: DropdownButtonFormField<int>(
                                key: const Key('maintenance-vehicle'),
                                initialValue: _vehicleId,
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: RentEasyTheme.ink,
                                ),
                                dropdownColor: RentEasyTheme.surface,
                                menuMaxHeight: 240,
                                borderRadius: BorderRadius.circular(12),
                                decoration: _fieldDecoration(),
                                items: vehicles
                                    .map(
                                      (vehicle) => DropdownMenuItem(
                                        value: provider.vehicleIdFor(vehicle)!,
                                        child: Text(
                                          '${vehicle.plateNumber} · ${vehicle.name}',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) =>
                                    setState(() => _vehicleId = value),
                                validator: (value) =>
                                    value == null ? 'Select a vehicle' : null,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _dateField(
                            fieldKey: const Key(
                              'maintenance-start-date-picker',
                            ),
                            label: _isComplianceCategory
                                ? 'Effective date *'
                                : 'Start date *',
                            date: _startDate,
                            onPicked: (date) => setState(() {
                              _startDate = date;
                              _endDateError = _endDateRangeValidationError();
                              _completionDateError =
                                  _completionDateRangeValidationError();
                            }),
                          ),
                          const SizedBox(height: 12),
                          _dateField(
                            anchorKey: _endDateAnchor,
                            fieldKey: const Key('maintenance-end-date-picker'),
                            label: _isComplianceCategory
                                ? 'Expiry date *'
                                : 'Expected finish date *',
                            date: _endDate,
                            errorText: _hasAttemptedSave || _endDate != null
                                ? _endDateError
                                : null,
                            onPicked: (date) => setState(() {
                              _endDate = date;
                              _endDateError = _endDateRangeValidationError();
                            }),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 4),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                _statusPreview(),
                                key: const Key('maintenance-status-preview'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: RentEasyTheme.neutralInk,
                                ),
                              ),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 20),
                        _section('Cost and Service Provider', [
                          _labeled(
                            'Cost (RM) *',
                            KeyedSubtree(
                              key: _costAnchor,
                              child: TextFormField(
                                key: const Key('maintenance-cost'),
                                controller: _costController,
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                onChanged: (_) => setState(() {
                                  _costTouched = true;
                                }),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: _fieldDecoration(),
                                validator: _validCost,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _labeled(
                            _isComplianceCategory
                                ? 'Insurer / provider *'
                                : 'Workshop *',
                            KeyedSubtree(
                              key: _workshopAnchor,
                              child: TextFormField(
                                key: const Key('maintenance-workshop'),
                                controller: _workshopController,
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                onChanged: (_) => setState(() {
                                  _workshopTouched = true;
                                }),
                                decoration: _fieldDecoration(),
                                validator: _required,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _labeled(
                            'Description',
                            TextFormField(
                              key: const Key('maintenance-description'),
                              controller: _descriptionController,
                              minLines: 2,
                              maxLines: 4,
                              decoration: _fieldDecoration(),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 20),
                        _section('Completion', [
                          SwitchListTile.adaptive(
                            key: const Key('maintenance-already-completed'),
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Already completed',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              _isComplianceCategory
                                  ? 'Mark this insurance or road tax record as renewed.'
                                  : 'Record work that was completed before adding it.',
                            ),
                            value: _isCompleted,
                            onChanged: (value) => setState(() {
                              _isCompleted = value;
                              _completionDateError = null;
                              if (!value) _completionDate = null;
                            }),
                          ),
                          if (_isCompleted) ...[
                            const SizedBox(height: 12),
                            _dateField(
                              anchorKey: _completionDateAnchor,
                              fieldKey: const Key(
                                'maintenance-completion-date-picker',
                              ),
                              label: _isComplianceCategory
                                  ? 'Renewed date *'
                                  : 'Completion date *',
                              date: _completionDate,
                              errorText: _completionDateError,
                              onPicked: (date) => setState(() {
                                _completionDate = date;
                                _completionDateError =
                                    _completionDateRangeValidationError();
                              }),
                            ),
                          ],
                        ]),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _bottomButtons(),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: RentEasyTheme.ink, fontWeight: FontWeight.w700),
        ),
      ),
      Material(
        color: _sectionGrey,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: RentEasyTheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ),
    ],
  );

  Widget _labeled(String label, Widget field) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: RentEasyTheme.neutralInk),
      ),
      const SizedBox(height: 6),
      field,
    ],
  );

  InputDecoration _fieldDecoration() {
    OutlineInputBorder border(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      filled: true,
      fillColor: RentEasyTheme.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: border(_borderGrey),
      enabledBorder: border(_borderGrey),
      focusedBorder: border(_navy, 2),
      errorBorder: border(_error),
      focusedErrorBorder: border(_error, 2),
      errorStyle: const TextStyle(
        color: _error,
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _bottomButtons() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
    child: Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 52,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: RentEasyTheme.neutralInk,
                backgroundColor: RentEasyTheme.surface,
                side: const BorderSide(color: RentEasyTheme.outline),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Cancel',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 52,
            child: FilledButton(
              key: const Key('save-maintenance'),
              onPressed: _isSaving
                  ? null
                  : _hasAttemptedSave
                  ? (_allFieldsValid ? _save : null)
                  : (_hasLiveInputError ? null : _save),
              style: FilledButton.styleFrom(
                backgroundColor: _navy,
                foregroundColor: RentEasyTheme.onPrimary,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              child: Text(
                _isSaving
                    ? 'Saving…'
                    : widget.record == null
                    ? 'Add'
                    : 'Save',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _dateField({
    Key? anchorKey,
    Key? fieldKey,
    required String label,
    required DateTime? date,
    required ValueChanged<DateTime> onPicked,
    String? errorText,
    VoidCallback? onClear,
  }) => KeyedSubtree(
    key: anchorKey,
    child: _labeled(
      label,
      InputDecorator(
        decoration: _fieldDecoration().copyWith(
          errorText: errorText,
          suffixIcon: onClear == null
              ? const Icon(
                  Icons.calendar_month,
                  color: RentEasyTheme.neutralInk,
                )
              : IconButton(
                  tooltip: 'Clear end date',
                  onPressed: onClear,
                  icon: const Icon(Icons.close),
                ),
        ),
        child: InkWell(
          key: fieldKey,
          onTap: () async {
            final now = DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: date ?? now,
              firstDate: DateTime(now.year - 10),
              lastDate: DateTime(now.year + 20),
            );
            if (picked != null) onPicked(picked);
          },
          child: SizedBox(
            height: 24,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                date == null ? 'Choose date' : _formatDate(date),
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> _save() async {
    setState(() {
      _hasAttemptedSave = true;
      _endDateError = _endDateValidationError();
      _completionDateError = _completionDateValidationError();
    });
    final formIsValid = _formKey.currentState!.validate();
    if (!formIsValid || _endDateError != null || _completionDateError != null) {
      _scrollToFirstInvalidField();
      return;
    }
    final provider = context.read<MaintenanceProvider>();
    final current = widget.record;
    final record = MaintenanceRecord(
      maintenanceId:
          current?.maintenanceId ??
          (provider.usesApi ? 0 : provider.nextMaintenanceId),
      vehicleId: _vehicleId!,
      category: _category,
      serviceType: _selectedServiceType == 'Other'
          ? _serviceController.text.trim()
          : _selectedServiceType,
      startDate: _startDate,
      endDate: _endDate!,
      completedDate: _isCompleted ? _dateOnly(_completionDate!) : null,
      cost: double.parse(_costController.text.trim()),
      description: _descriptionController.text.trim(),
      workshop: _workshopController.text.trim(),
      status: _isCompleted
          ? MaintenanceRecordStatus.completed
          : MaintenanceRecordStatus.scheduled,
    );
    setState(() => _isSaving = true);
    final saved = await provider.saveMaintenance(record);
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (saved == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Could not save this maintenance record.',
          ),
        ),
      );
      return;
    }
    Navigator.pop(context, saved);
  }

  String? _endDateValidationError() {
    if (_endDate == null) return 'Choose an end date.';
    return _endDateRangeValidationError();
  }

  String? _endDateRangeValidationError() {
    if (_endDate == null) return null;
    final start = _dateOnly(_startDate);
    final end = _dateOnly(_endDate!);
    if (end.isBefore(start)) {
      return _isComplianceCategory
          ? 'Expiry date must be after the effective date.'
          : 'Expected finish date must be on or after the start date.';
    }
    if (_isComplianceCategory && !end.isAfter(start)) {
      return 'Expiry date must be after the effective date.';
    }
    return null;
  }

  String? _completionDateValidationError() {
    if (!_isCompleted) return null;
    if (_completionDate == null) return 'Choose a completion date.';
    return _completionDateRangeValidationError();
  }

  String? _completionDateRangeValidationError() {
    if (!_isCompleted || _completionDate == null) return null;
    final completed = _dateOnly(_completionDate!);
    final today = _dateOnly(DateTime.now());
    if (completed.isAfter(today)) {
      return 'Completion date cannot be in the future.';
    }
    if (!_isComplianceCategory && completed.isBefore(_dateOnly(_startDate))) {
      return 'Completion date cannot be before the start date.';
    }
    return null;
  }

  bool get _allFieldsValid =>
      (_selectedServiceType != 'Other' ||
          _serviceController.text.trim().isNotEmpty) &&
      _vehicleId != null &&
      _endDateValidationError() == null &&
      _costError() == null &&
      _workshopController.text.trim().isNotEmpty &&
      _completionDateValidationError() == null;

  bool get _hasLiveInputError =>
      (_serviceOtherTouched &&
          _selectedServiceType == 'Other' &&
          _required(_serviceController.text) != null) ||
      (_costTouched && _costError() != null) ||
      (_workshopTouched && _required(_workshopController.text) != null) ||
      (_endDate != null && _endDateRangeValidationError() != null) ||
      (_completionDate != null &&
          _completionDateRangeValidationError() != null);

  void _scrollToFirstInvalidField() {
    final invalidField =
        _selectedServiceType == 'Other' &&
            _serviceController.text.trim().isEmpty
        ? _otherServiceAnchor
        : _vehicleId == null
        ? _vehicleAnchor
        : _endDateError != null
        ? _endDateAnchor
        : _costError() != null
        ? _costAnchor
        : _workshopController.text.trim().isEmpty
        ? _workshopAnchor
        : _completionDateError != null
        ? _completionDateAnchor
        : _vehicleAnchor;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final fieldContext = invalidField.currentContext;
      if (fieldContext == null) return;
      Scrollable.ensureVisible(
        fieldContext,
        alignment: 0.15,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  String _statusPreview() {
    if (_isCompleted) {
      return _completionDate == null
          ? 'Choose a completion date to mark this record Done.'
          : _completionDateRangeValidationError() != null
          ? 'Check the highlighted completion date.'
          : 'Status will be: Done';
    }
    if (_endDate == null) return 'Choose an end date to preview the status.';
    if (_endDateRangeValidationError() != null) {
      return 'Check the highlighted end date.';
    }
    final today = _dateOnly(DateTime.now());
    final start = _dateOnly(_startDate);
    final end = _dateOnly(_endDate!);
    if (_isComplianceCategory) {
      if (today.isAfter(end)) return 'Status will be: Overdue';
      return 'Status will be: Scheduled · Expires in ${end.difference(today).inDays} days';
    }
    if (today.isAfter(end)) return 'Status will be: Overdue';
    if (today.isBefore(start)) return 'Status will be: Scheduled';
    return 'Status will be: In Progress';
  }

  Future<void> _showCategoryHelp() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(_category.label),
      content: Text(_category.guidance),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Got it'),
        ),
      ],
    ),
  );

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  List<String> _serviceOptions(MaintenanceCategory category) =>
      switch (category) {
        MaintenanceCategory.repair => [
          'Brake inspection',
          'Tire replacement',
          'Engine repair',
          'Electrical repair',
          'Air conditioning repair',
          'Body / glass repair',
          'Other',
        ],
        MaintenanceCategory.preventiveUpkeep => [
          'Scheduled service',
          'Oil & filter change',
          'Tire rotation',
          'Battery check',
          'Fluid service',
          'Other',
        ],
        MaintenanceCategory.insurance => [
          'Insurance renewal',
          'Policy update',
          'Other',
        ],
        MaintenanceCategory.roadTax => ['Road tax renewal', 'Other'],
      };

  bool get _isComplianceCategory => _category.isCompliance;

  String? _validCost(String? value) {
    final amount = double.tryParse(value?.trim() ?? '');
    if (amount == null || amount < 0) return 'Enter a valid cost';
    return null;
  }

  String? _costError() => _validCost(_costController.text);

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
