import 'package:material_ui/material_ui.dart';

import '../models/invoice.dart';
import '../models/chat_message.dart';
import '../models/vehicle.dart';
import 'database_records.dart';

const assistantGreeting =
    'Hello! I am RentEasy\'s AI assistant. Ask about vehicle availability, '
    'insurance alerts, invoice summaries, overdue rentals, or maintenance.';

/// Mock replacement for a real AI call. Swap this for an API request later.
String buildAssistantReply(
  String question,
  List<VehicleData> vehicles, {
  List<InvoiceData> invoices = const [],
}) {
  final text = question.toLowerCase();
  final compact = text.replaceAll(' ', '');

  VehicleData? mentioned;
  for (final v in vehicles) {
    if (compact.contains(v.plateNumber.toLowerCase().replaceAll(' ', ''))) {
      mentioned = v;
      break;
    }
  }

  if (mentioned != null &&
      (text.contains('history') || text.contains('maintenance'))) {
    return _maintenanceReply(mentioned);
  }
  if (text.contains('insurance')) return _insuranceAlertsReply(vehicles);
  if (text.contains('financial') || text.contains('summary')) {
    return _financialSummaryReply(invoices);
  }
  if (text.contains('overdue')) return _overdueReply();
  if (text.contains('available')) return _availableReply(vehicles);
  if (mentioned != null) {
    return '${mentioned.plateNumber} - ${mentioned.name} is currently '
        '${mentioned.status.name}. Ask for its "history" to see maintenance '
        'records.';
  }
  return 'Sorry, I can only answer questions about vehicle availability, '
      'insurance alerts, financial summaries, overdue rentals and vehicle '
      'maintenance history for now.';
}

/// Builds the display content and optional cards for a known assistant topic.
AssistantReplyLayout? buildAssistantReplyLayout(
  String question,
  List<VehicleData> vehicles, {
  List<InvoiceData> invoices = const [],
}) {
  final text = question.toLowerCase();
  final compact = text.replaceAll(' ', '');
  VehicleData? mentioned;
  for (final vehicle in vehicles) {
    if (compact.contains(
      vehicle.plateNumber.toLowerCase().replaceAll(' ', ''),
    )) {
      mentioned = vehicle;
      break;
    }
  }

  if (mentioned != null &&
      (text.contains('history') || text.contains('maintenance'))) {
    final records = mentioned.maintenanceRecords;
    if (records.isEmpty) {
      return AssistantReplyLayout(
        title: 'Maintenance history',
        intro: '${mentioned.name} · ${mentioned.plateNumber}',
        cards: const [],
        icon: Icons.build_outlined,
      );
    }
    return AssistantReplyLayout(
      title: 'Maintenance history',
      intro: '${mentioned.name} · ${mentioned.plateNumber}',
      icon: Icons.build_outlined,
      cards: [
        for (final record in records)
          AssistantReplyCard(
            title: record.serviceType,
            subtitle: '${record.startDate} · ${record.workshop}',
            detail: record.description.isEmpty ? null : record.description,
            trailing: 'RM ${record.cost.toStringAsFixed(2)}',
            trailingColor: const Color(0xFFB54708),
            entityType: 'vehicle',
            entityKey: mentioned.plateNumber,
          ),
      ],
    );
  }

  if (text.contains('insurance')) {
    final today = _dateOnly(DateTime.now());
    final alerts =
        vehicles.where((vehicle) {
            final expiry = vehicle.insuranceExpiry;
            return expiry != null &&
                _dateOnly(expiry).difference(today).inDays <= 30;
          }).toList()
          ..sort((a, b) => a.insuranceExpiry!.compareTo(b.insuranceExpiry!));
    return AssistantReplyLayout(
      title: 'Insurance alerts',
      intro: 'Expired or due to expire within 30 days',
      icon: Icons.policy_outlined,
      cards: [
        for (final vehicle in alerts)
          AssistantReplyCard(
            title: '${vehicle.name} · ${vehicle.plateNumber}',
            subtitle: 'Policy ${vehicle.insuranceNumber}',
            trailing: _expiryDescription(
              _dateOnly(vehicle.insuranceExpiry!),
              today,
            ),
            detail:
                'Expires ${_formatDate(_dateOnly(vehicle.insuranceExpiry!))}',
            trailingColor: const Color(0xFFB42318),
            entityType: 'vehicle',
            entityKey: vehicle.plateNumber,
          ),
      ],
    );
  }

  if (text.contains('financial') || text.contains('summary')) {
    final invoiced = invoices.fold<double>(
      0,
      (sum, item) => sum + item.totalAmount,
    );
    final received = invoices.fold<double>(
      0,
      (sum, item) => sum + item.paidAmount,
    );
    final outstanding = invoices.fold<double>(
      0,
      (sum, item) => sum + item.balance.clamp(0, double.infinity).toDouble(),
    );
    return AssistantReplyLayout(
      title: 'Financial summary',
      intro: 'Based on current invoice data · ${invoices.length} invoices',
      icon: Icons.account_balance_wallet_outlined,
      cards: [
        AssistantReplyCard(
          title: 'Total invoiced',
          trailing: 'RM ${invoiced.toStringAsFixed(2)}',
        ),
        AssistantReplyCard(
          title: 'Payments received',
          trailing: 'RM ${received.toStringAsFixed(2)}',
        ),
        AssistantReplyCard(
          title: 'Outstanding balance',
          subtitle:
              '${invoices.where((item) => item.balance > 0).length} unpaid invoice(s)',
          trailing: 'RM ${outstanding.toStringAsFixed(2)}',
          trailingColor: const Color(0xFFB42318),
        ),
      ],
    );
  }

  if (text.contains('available')) {
    final available = vehicles
        .where((v) => v.status == VehicleStatus.available)
        .toList();
    return AssistantReplyLayout(
      title: 'Available vehicles',
      intro: '${available.length} vehicle(s) ready today',
      icon: Icons.directions_car_outlined,
      cards: [
        for (final vehicle in available)
          AssistantReplyCard(
            title: vehicle.plateNumber,
            subtitle: '${vehicle.name} · ${vehicle.type}',
            trailing: 'Available',
            trailingColor: const Color(0xFF008A62),
            entityType: 'vehicle',
            entityKey: vehicle.plateNumber,
          ),
      ],
    );
  }

  if (text.contains('overdue')) {
    final overdue = mockDatabase['Rental']!.where((rental) {
      return rental['status'] == 'ongoing' &&
          DateTime.parse(rental['returnDateTime'] as String)
              .isBefore(DateTime.now());
    }).toList();
    return AssistantReplyLayout(
      title: 'Overdue rentals',
      intro: '${overdue.length} rental(s) past their return time',
      icon: Icons.warning_amber_rounded,
      cards: [for (final rental in overdue) _overdueCard(rental)],
    );
  }
  return null;
}

AssistantReplyCard _overdueCard(Map<String, dynamic> rental) {
  final vehicle = mockDatabase['Vehicle']!.firstWhere(
    (item) => item['vehicleId'] == rental['vehicleId'],
  );
  final user = mockDatabase['User']!.firstWhere(
    (item) => item['userId'] == rental['userId'],
  );
  final due = DateTime.parse(rental['returnDateTime'] as String);
  return AssistantReplyCard(
    title: user['name'] as String,
    subtitle: 'Vehicle: ${vehicle['plateNo']} · Rental #${rental['rentalId']}',
    detail: 'Due ${_formatDate(due)}',
    trailing: 'Overdue',
    trailingColor: const Color(0xFFB42318),
  );
}

String _insuranceAlertsReply(List<VehicleData> vehicles) {
  final today = _dateOnly(DateTime.now());
  final alerts = <MapEntry<VehicleData, DateTime>>[];
  for (final vehicle in vehicles) {
    final expiry = vehicle.insuranceExpiry;
    if (expiry == null) continue;
    final date = _dateOnly(expiry);
    if (date.difference(today).inDays <= 30) {
      alerts.add(MapEntry(vehicle, date));
    }
  }
  alerts.sort((a, b) => a.value.compareTo(b.value));

  if (alerts.isEmpty) {
    return 'No vehicle insurance policies are due to expire in the next 30 days.';
  }

  final lines = [
    for (final alert in alerts)
      '${alert.key.plateNumber} - ${alert.key.name}: '
          '${_expiryDescription(alert.value, today)} '
          '(${_formatDate(alert.value)})',
  ];
  return 'Insurance alerts (due within 30 days or already expired):\n'
      '${lines.join('\n')}';
}

String _financialSummaryReply(List<InvoiceData> invoices) {
  if (invoices.isEmpty) {
    return 'No invoice data is currently available for a financial summary.';
  }

  final invoiced = invoices.fold<double>(
    0,
    (total, invoice) => total + invoice.totalAmount,
  );
  final received = invoices.fold<double>(
    0,
    (total, invoice) => total + invoice.paidAmount,
  );
  final outstanding = invoices.fold<double>(
    0,
    (total, invoice) =>
        total + invoice.balance.clamp(0, double.infinity).toDouble(),
  );
  final unpaidCount = invoices.where((invoice) => invoice.balance > 0).length;

  return 'Financial summary (based on the app\'s current sample invoice data):\n'
      'Invoices: ${invoices.length}\n'
      'Total invoiced: RM ${invoiced.toStringAsFixed(2)}\n'
      'Payments received: RM ${received.toStringAsFixed(2)}\n'
      'Outstanding: RM ${outstanding.toStringAsFixed(2)} '
      'across $unpaidCount invoice(s).';
}

String _expiryDescription(DateTime expiry, DateTime today) {
  final days = expiry.difference(today).inDays;
  if (days < 0) return 'expired ${-days} day(s) ago';
  if (days == 0) return 'expires today';
  return 'expires in $days day(s)';
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String _availableReply(List<VehicleData> vehicles) {
  final available = vehicles
      .where((v) => v.status == VehicleStatus.available)
      .toList();
  if (available.isEmpty) return 'No vehicles are available right now.';

  final lines = [
    for (var i = 0; i < available.length; i++)
      '${i + 1}. ${available[i].plateNumber} - ${available[i].name}',
  ];
  return 'These vehicles are available today (I cannot check future dates '
      'yet):\n${lines.join('\n')}';
}

String _overdueReply() {
  final now = DateTime.now();
  final overdue = mockDatabase['Rental']!.where((rental) {
    if (rental['status'] != 'ongoing') return false;
    return DateTime.parse(rental['returnDateTime'] as String).isBefore(now);
  }).toList();

  if (overdue.isEmpty) return 'There are no overdue rentals.';

  final lines = <String>[];
  for (var i = 0; i < overdue.length; i++) {
    final rental = overdue[i];
    final vehicle = mockDatabase['Vehicle']!.firstWhere(
      (v) => v['vehicleId'] == rental['vehicleId'],
    );
    final user = mockDatabase['User']!.firstWhere(
      (u) => u['userId'] == rental['userId'],
    );
    final due = DateTime.parse(rental['returnDateTime'] as String);
    lines.add(
      '${i + 1}. ${vehicle['plateNo']} - ${user['name']} '
      '(due ${due.day}/${due.month}/${due.year})',
    );
  }
  return 'Overdue rentals:\n${lines.join('\n')}';
}

String _maintenanceReply(VehicleData vehicle) {
  final records = vehicle.maintenanceRecords;
  if (records.isEmpty) {
    return '${vehicle.plateNumber} has no maintenance records yet.';
  }
  final lines = [
    for (var i = 0; i < records.length; i++)
      '${i + 1}. ${records[i].serviceType} - ${records[i].startDate} - '
          'RM ${records[i].cost.toStringAsFixed(2)} (${records[i].workshop})',
  ];
  return 'Maintenance history for ${vehicle.plateNumber} '
      '(${vehicle.name}):\n${lines.join('\n')}';
}
