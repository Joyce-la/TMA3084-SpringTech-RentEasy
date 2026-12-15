enum ReportPeriod { daily, monthly, yearly }

extension ReportPeriodLabel on ReportPeriod {
  String get label => switch (this) {
    ReportPeriod.daily => 'Daily',
    ReportPeriod.monthly => 'Monthly',
    ReportPeriod.yearly => 'Yearly',
  };
}

enum ReportChartType { bar, groupedBar, horizontalBar }

enum ReportExportFormat { pdf, excel }

class ReportSeries {
  const ReportSeries({required this.name, required this.values});

  final String name;
  final List<double> values;
}

class ReportChartData {
  const ReportChartData({
    required this.id,
    required this.title,
    required this.type,
    required this.labels,
    required this.series,
    this.selectedIndex,
    this.mutedIndices = const {},
    this.highlightedLabels = const {},
    this.useSelectedHighlight = false,
    this.note,
    this.subtitle,
    this.valueAxisLabel,
  });

  final String id;
  final String title;
  final ReportChartType type;
  final List<String> labels;
  final List<ReportSeries> series;
  final int? selectedIndex;
  final Set<int> mutedIndices;
  final Set<String> highlightedLabels;
  final bool useSelectedHighlight;
  final String? note;
  final String? subtitle;
  final String? valueAxisLabel;

  bool get hasValues => series.any(
    (item) => item.values.any((value) => value.isFinite && value > 0),
  );
}

class ReportSummary {
  const ReportSummary({
    required this.totalRentals,
    required this.totalRevenue,
    required this.outstandingPayments,
    required this.maintenanceCost,
    required this.comparisonLabel,
    required this.previousTotalRentals,
    required this.previousTotalRevenue,
    required this.previousMaintenanceCost,
  });

  final int totalRentals;
  final double totalRevenue;
  final double outstandingPayments;
  final double maintenanceCost;
  final String comparisonLabel;
  final int previousTotalRentals;
  final double previousTotalRevenue;
  final double previousMaintenanceCost;
}

class ReportRecordDetail {
  const ReportRecordDetail({
    required this.date,
    required this.reference,
    required this.vehiclePlate,
    required this.vehicleModel,
    required this.vehicleCategory,
    required this.recordType,
    required this.description,
    required this.amount,
    this.databaseId,
    this.fields = const [],
  });

  final DateTime date;
  final String reference;
  final String vehiclePlate;
  final String vehicleModel;
  final String vehicleCategory;
  final String recordType;
  final String description;
  final double amount;

  /// Internal key retained for joins and retrieval; never render this value.
  final int? databaseId;
  final List<ReportRecordField> fields;
}

class ReportRecordField {
  const ReportRecordField({
    required this.label,
    required this.value,
    this.rawValue,
  });

  final String label;
  final String value;

  /// Typed source value for export (dates and amounts); never includes IDs.
  final Object? rawValue;
}

class ReportDashboardData {
  const ReportDashboardData({
    required this.period,
    required this.periodLabel,
    required this.selectedCategories,
    required this.generatedAt,
    required this.summary,
    required this.revenueByPeriod,
    required this.revenueVsMaintenance,
    required this.outstandingByAge,
    required this.revenueByCategory,
    required this.details,
  });

  final ReportPeriod period;
  final String periodLabel;
  final List<String> selectedCategories;
  final DateTime generatedAt;
  final ReportSummary summary;
  final ReportChartData revenueByPeriod;
  final ReportChartData revenueVsMaintenance;
  final ReportChartData outstandingByAge;
  final ReportChartData revenueByCategory;
  final List<ReportRecordDetail> details;

  String get categoryLabel => selectedCategories.isEmpty
      ? 'No categories selected'
      : selectedCategories.length == 1
      ? selectedCategories.single
      : selectedCategories.join(', ');
}
