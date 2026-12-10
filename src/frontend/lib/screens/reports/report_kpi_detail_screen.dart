import 'package:material_ui/material_ui.dart';

import '../../models/report_data.dart';
import '../../theme/rent_easy_theme.dart';
import '../../widgets/report_record_card.dart';

class ReportKpiDetailScreen extends StatefulWidget {
  const ReportKpiDetailScreen({
    super.key,
    required this.data,
    required this.title,
    required this.recordType,
    required this.summaryValue,
    required this.emptyMessage,
  });

  final ReportDashboardData data;
  final String title;
  final String recordType;
  final String summaryValue;
  final String emptyMessage;

  @override
  State<ReportKpiDetailScreen> createState() => _ReportKpiDetailScreenState();
}

class _ReportKpiDetailScreenState extends State<ReportKpiDetailScreen> {
  static const _navy = RentEasyTheme.primary;
  static const _panel = RentEasyTheme.surface;
  final _searchController = TextEditingController();
  String _selectedFilter = 'All';

  List<ReportRecordDetail> get _records => widget.data.details
      .where((detail) => detail.recordType == widget.recordType)
      .toList();

  String? get _filterField => switch (widget.recordType) {
    'Rental' => 'Rental status',
    'Recognized revenue' => 'Payment method',
    'Outstanding balance' => 'Payment status',
    'Maintenance cost' => 'Service status',
    _ => null,
  };

  List<String> get _filterOptions {
    final fieldName = _filterField;
    if (fieldName == null) return const ['All'];
    final values =
        _records
            .map(
              (record) => record.fields
                  .where((field) => field.label == fieldName)
                  .map((field) => field.value)
                  .firstOrNull,
            )
            .whereType<String>()
            .toSet()
            .toList()
          ..sort();
    return ['All', ...values];
  }

  List<ReportRecordDetail> get _visibleRecords {
    final query = _searchController.text.trim().toLowerCase();
    final filterField = _filterField;
    return _records.where((record) {
      final matchesFilter =
          _selectedFilter == 'All' ||
          record.fields.any(
            (field) =>
                field.label == filterField && field.value == _selectedFilter,
          );
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      final searchable = [
        record.reference,
        record.vehiclePlate,
        record.vehicleModel,
        record.vehicleCategory,
        ...record.fields.map((field) => '${field.label} ${field.value}'),
      ].join(' ').toLowerCase();
      return searchable.contains(query);
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _visibleRecords;
    final hasSearchOrFilter =
        _searchController.text.trim().isNotEmpty || _selectedFilter != 'All';
    return Scaffold(
      backgroundColor: RentEasyTheme.canvas,
      appBar: AppBar(
        backgroundColor: RentEasyTheme.canvas,
        surfaceTintColor: RentEasyTheme.canvas,
        title: Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Text(
              '${widget.data.period.label} | ${widget.data.periodLabel}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Vehicle categories: ${widget.data.categoryLabel}',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: RentEasyTheme.muted),
            ),
            const SizedBox(height: 10),
            _calculationNote(),
            const SizedBox(height: 14),
            _summary(rows.length),
            const SizedBox(height: 16),
            TextField(
              key: const Key('report-detail-search'),
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: _searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
                filled: true,
                fillColor: RentEasyTheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(color: RentEasyTheme.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(color: RentEasyTheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(
                    color: RentEasyTheme.primary,
                    width: 1.5,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 38,
              child: ListView.separated(
                key: const Key('report-detail-filters'),
                scrollDirection: Axis.horizontal,
                itemCount: _filterOptions.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final option = _filterOptions[index];
                  final selected = _selectedFilter == option;
                  return ChoiceChip(
                    label: Text(option),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedFilter = option),
                    selectedColor: _navy,
                    backgroundColor: _panel,
                    labelStyle: TextStyle(
                      color: selected
                          ? RentEasyTheme.onPrimary
                          : RentEasyTheme.neutralInk,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    showCheckmark: false,
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Records',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  hasSearchOrFilter
                      ? 'Showing ${rows.length} of ${_records.length}'
                      : '${rows.length} records',
                  style: TextStyle(fontSize: 12, color: RentEasyTheme.muted),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_records.isEmpty)
              _emptyState(widget.emptyMessage)
            else if (rows.isEmpty)
              _emptyState('No records match your search or filter.')
            else
              ...rows.map(
                (record) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ReportRecordCard(
                    record: record,
                    recordType: widget.recordType,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String get _searchHint => switch (widget.recordType) {
    'Rental' => 'Search customer, vehicle or status',
    'Recognized revenue' => 'Search receipt, customer or vehicle',
    'Outstanding balance' => 'Search invoice, customer or vehicle',
    'Maintenance cost' => 'Search service, workshop or vehicle',
    _ => 'Search records',
  };

  Widget _calculationNote() {
    final explanation = switch (widget.recordType) {
      'Rental' =>
        'Counts rental bookings by pickup date within the selected period.',
      'Recognized revenue' => 'Includes rent and fee payments by payment date. Refundable deposits are excluded.',
      'Outstanding balance' => 'Includes unpaid invoice balances by invoice date. Refundable deposits are excluded.',
      'Maintenance cost' =>
        'Includes completed maintenance records by completion date.',
      _ => '',
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: RentEasyTheme.neutralContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 18,
            color: RentEasyTheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              explanation,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: RentEasyTheme.neutralInk),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summary(int matchingRecords) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: _panel,
      border: Border.all(color: RentEasyTheme.outline),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            widget.summaryValue,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
        ),
        Text(
          '$matchingRecords matching ${matchingRecords == 1 ? 'record' : 'records'}',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: RentEasyTheme.muted),
        ),
      ],
    ),
  );

  Widget _emptyState(String message) => Container(
    constraints: const BoxConstraints(minHeight: 150),
    alignment: Alignment.center,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: RentEasyTheme.surface,
      border: Border.all(color: RentEasyTheme.outline),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: RentEasyTheme.muted),
    ),
  );
}
