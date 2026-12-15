import 'dart:async';
import 'dart:io';

import 'package:backend/features/payments/payments_service.dart';

/// Periodically advances deposits whose three-day checking period has ended.
class PaymentsScheduler {
  PaymentsScheduler._();

  static Timer? _timer;
  static Future<int>? _inFlight;

  /// Starts one scheduler per Dart Frog process and performs an initial scan.
  static void start() {
    if (_timer != null) return;
    _timer = Timer.periodic(const Duration(minutes: 15), (_) {
      unawaited(_runSafely());
    });
    unawaited(_runSafely());
  }

  /// Runs a catch-up scan, sharing work with an active timer scan.
  static Future<int> processDueNow() {
    final active = _inFlight;
    if (active != null) return active;
    final scan = const PaymentsService().processDueDeposits();
    _inFlight = scan;
    return scan.whenComplete(() {
      if (identical(_inFlight, scan)) _inFlight = null;
    });
  }

  static Future<void> _runSafely() async {
    try {
      await processDueNow();
    } catch (error, stackTrace) {
      stderr.writeln('Payments scheduler failed: $error\n$stackTrace');
    }
  }
}
