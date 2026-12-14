import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import '../models/chat_message.dart';
import '../models/deposit.dart';
import '../models/invoice.dart';
import '../models/maintenance_record.dart';
import '../models/report_data.dart';
import '../models/vehicle.dart';
import '../theme/rent_easy_theme.dart';

typedef AssistantIdTokenProvider = Future<String?> Function();

/// Sends assistant questions and fleet context to the Dart Frog API.
class AssistantApiClient {
  /// Creates a client for the Dart Frog assistant route.
  AssistantApiClient({
    http.Client? client,
    String? baseUrl,
    this.idTokenProvider,
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? _defaultBaseUrl;

  final http.Client _client;
  final String _baseUrl;
  final AssistantIdTokenProvider? idTokenProvider;

  static const _configuredBaseUrl = String.fromEnvironment(
    'AI_ASSISTANT_API_BASE_URL',
  );
  static const _fleetBaseUrl = String.fromEnvironment('FLEET_API_BASE_URL');

  static String get _defaultBaseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    if (_fleetBaseUrl.isNotEmpty) return _fleetBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  /// Gets a Gemini reply using the current vehicle data and earlier turns.
  Future<AssistantApiReply> sendMessage({
    required String message,
    required List<VehicleData> vehicles,
    required List<MaintenanceRecord> maintenanceRecords,
    required String Function(MaintenanceRecord record) maintenanceStatusFor,
    List<InvoiceData> invoices = const [],
    List<DepositData> deposits = const [],
    ReportDashboardData? reportDashboard,
    required List<Map<String, String>> history,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    final token = await idTokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    final uri = Uri.parse(
      '${_baseUrl.replaceFirst(RegExp(r'/$'), '')}/ai_assistant/chat',
    );
    final maintenanceByVehicle = <int, List<MaintenanceRecord>>{};
    for (final record in maintenanceRecords) {
      maintenanceByVehicle.putIfAbsent(record.vehicleId, () => []).add(record);
    }
    final body = jsonEncode({
      'message': message,
      'history': history,
      'context': {
        'vehicles': [
          for (final vehicle in vehicles)
            {
              'plate': vehicle.plateNumber,
              'name': vehicle.name,
              'type': vehicle.type,
              'status': vehicle.status.name,
              'maintenance': [
                for (final record in _recordsForVehicle(
                  vehicle,
                  maintenanceByVehicle,
                ))
                  {
                    'category': record.category.label,
                    'service': record.serviceType,
                    'start_date': _dateOnly(record.startDate),
                    'end_date': _dateOnly(record.endDate),
                    'completed_date': record.completedDate == null
                        ? null
                        : _dateOnly(record.completedDate!),
                    'status': maintenanceStatusFor(record),
                    'cost': record.cost,
                    'workshop': record.workshop,
                    'description': record.description,
                  },
              ],
            },
        ],
        'reports': reportDashboard == null
            ? null
            : _reportContext(reportDashboard),
        'payments': [
          for (final invoice in invoices.take(100))
            {
              'invoice': invoice.invoiceNumber,
              'plate': invoice.plateNumber,
              'date': invoice.date,
              'status': invoice.status.name,
              'total': invoice.totalAmount,
              'paid': invoice.paidAmount,
              'balance': invoice.balance,
            },
        ],
        'deposits': [
          for (final deposit in deposits.take(100))
            {
              'invoice': deposit.invoiceNumber,
              'plate': deposit.plateNumber,
              'status': deposit.status.name,
              'collected': deposit.collectedAmount,
              'refund_due': deposit.returnedDate,
              'refunded': deposit.refundedAmount,
              'deducted': deposit.deductedAmount,
            },
        ],
      },
    });

    final http.Response response;
    try {
      response = await _client
          .post(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const AssistantApiException(
        'The AI request timed out. Check that the backend is running.',
      );
    } on http.ClientException {
      throw const AssistantApiException(
        'Cannot connect to the AI backend. Check the server and API URL.',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const AssistantApiException(
        'The AI backend returned an invalid response.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map<String, dynamic>
          ? decoded['message']?.toString()
          : null;
      throw AssistantApiException(
        message ?? 'AI request failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw const AssistantApiException(
        'The AI backend returned an invalid response.',
      );
    }
    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const AssistantApiException(
        'The AI backend returned an invalid response.',
      );
    }
    final reply = data['reply'];
    if (reply is! String || reply.trim().isEmpty) {
      throw const AssistantApiException('The AI reply was empty.');
    }
    return AssistantApiReply(
      text: reply.trim(),
      layout: _parseLayout(data['layout']),
    );
  }

  List<MaintenanceRecord> _recordsForVehicle(
    VehicleData vehicle,
    Map<int, List<MaintenanceRecord>> maintenanceByVehicle,
  ) {
    final id = vehicle.vehicleId;
    if (id == null) return const <MaintenanceRecord>[];
    return maintenanceByVehicle[id] ?? const <MaintenanceRecord>[];
  }

  String _dateOnly(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _formatRinggit(double amount) {
    final fixed = amount.toStringAsFixed(2).split('.');
    final groupedInteger = fixed.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return 'RM$groupedInteger.${fixed.last}';
  }

  Map<String, Object?> _reportContext(ReportDashboardData report) => {
    'period': report.period.label,
    'period_label': report.periodLabel,
    'selected_categories': report.selectedCategories,
    'summary': {
      'total_rentals': report.summary.totalRentals,
      'total_revenue': report.summary.totalRevenue,
      'outstanding_payments': report.summary.outstandingPayments,
      'maintenance_cost': report.summary.maintenanceCost,
      'comparison_label': report.summary.comparisonLabel,
      'previous_total_rentals': report.summary.previousTotalRentals,
      'previous_total_revenue': report.summary.previousTotalRevenue,
      'previous_maintenance_cost': report.summary.previousMaintenanceCost,
    },
    'charts': {
      'revenue_by_period': _chartContext(report.revenueByPeriod),
      'revenue_vs_maintenance': _chartContext(report.revenueVsMaintenance),
      'outstanding_by_age': _chartContext(report.outstandingByAge),
      'revenue_by_category': _chartContext(report.revenueByCategory),
    },
  };

  Map<String, Object?> _chartContext(ReportChartData chart) => {
    'title': chart.title,
    'labels': chart.labels,
    'series': [
      for (final series in chart.series)
        {'name': series.name, 'values': series.values},
    ],
    'note': chart.note,
    'subtitle': chart.subtitle,
  };

  AssistantReplyLayout? _parseLayout(Object? value) {
    if (value is! Map) return null;
    final title = _string(value['title']);
    final rawCards = value['cards'];
    if (title.isEmpty || rawCards is! List) return null;

    final cards = <AssistantReplyCard>[];
    for (final item in rawCards.take(8)) {
      if (item is! Map) continue;
      final cardTitle = _string(item['title']);
      if (cardTitle.isEmpty) continue;
      final rawAmount = item['money_amount'];
      final moneyAmount = rawAmount is num && rawAmount.isFinite
          ? rawAmount.toDouble()
          : null;
      final formattedAmount = moneyAmount == null
          ? null
          : _formatRinggit(moneyAmount);
      cards.add(
        AssistantReplyCard(
          title: cardTitle,
          subtitle: _optionalString(item['subtitle']),
          detail: _optionalString(item['detail']),
          trailing: item['is_money'] == true && formattedAmount != null
              ? formattedAmount
              : _optionalString(item['trailing']),
          trailingColor: _toneColor(_string(item['tone'])),
          entityType: _entityType(_string(item['entity_type'])),
          entityKey: _optionalString(item['entity_key']) ?? '',
        ),
      );
    }
    return AssistantReplyLayout(
      title: title,
      intro: _optionalString(value['intro']),
      icon: _icon(_string(value['icon'])),
      cards: cards,
    );
  }

  String _string(Object? value) => value is String ? value.trim() : '';

  String? _optionalString(Object? value) {
    final text = _string(value);
    return text.isEmpty ? null : text;
  }

  String _entityType(String value) =>
      const {'vehicle', 'invoice', 'payment', 'deposit'}.contains(value)
      ? value
      : 'none';

  Color _toneColor(String tone) => switch (tone) {
    'success' => RentEasyTheme.onSuccessContainer,
    'warning' => RentEasyTheme.onWarningContainer,
    'error' => RentEasyTheme.error,
    'info' => RentEasyTheme.primary,
    _ => RentEasyTheme.muted,
  };

  IconData _icon(String value) => switch (value) {
    'car' => Icons.directions_car_outlined,
    'maintenance' => Icons.build_outlined,
    'insurance' => Icons.policy_outlined,
    'warning' => Icons.warning_amber_rounded,
    'finance' => Icons.account_balance_wallet_outlined,
    'report' => Icons.bar_chart_outlined,
    _ => Icons.auto_awesome_outlined,
  };

  /// Releases the underlying HTTP connection pool.
  void close() => _client.close();
}

/// Text and optional validated card layout returned by the assistant API.
class AssistantApiReply {
  /// Creates a reply with its optional card layout.
  const AssistantApiReply({required this.text, this.layout});

  final String text;
  final AssistantReplyLayout? layout;
}

/// A safe, user-facing AI request error.
class AssistantApiException implements Exception {
  /// Creates an error safe to display in the assistant conversation.
  const AssistantApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
