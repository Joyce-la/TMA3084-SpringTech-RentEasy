enum RentalStatus { active, onRental, returned, overdue, done }

enum PaymentStatus { unpaid, halfPay, paidFull }

class RentalData {
  const RentalData({
    required this.rentalId,
    required this.customerName,
    required this.icPassport,
    required this.phoneNumber,
    required this.emergencyContact,
    required this.vehicleName,
    required this.plateNumber,
    required this.rentalRatePerDay,
    required this.pickupDateTime,
    required this.returnDateTime,
    required this.deposit,
    required this.deliveryFee,
    this.outstationFee = 0,
    this.addOnsFee = 0,
    this.discount = 0,
    this.driverName,
    this.driverPhone,
    this.driverFee = 0,
    this.uploadedFileName,
    this.status = RentalStatus.active,
    this.paymentStatus = PaymentStatus.unpaid,
  });

  final String rentalId;
  final String customerName;
  final String icPassport;
  final String phoneNumber;
  final String emergencyContact;

  final String vehicleName;
  final String plateNumber;
  final double rentalRatePerDay; // Entered daily rate
  final DateTime pickupDateTime;
  final DateTime returnDateTime;
  final double deposit;
  final double deliveryFee;
  final double outstationFee;
  final double addOnsFee;
  final double discount;

  final String? driverName;
  final String? driverPhone;
  final double driverFee;

  final String? uploadedFileName;
  final RentalStatus status;
  final PaymentStatus paymentStatus;

  int get durationDays {
    final days = (returnDateTime.difference(pickupDateTime).inHours / 24)
        .ceil();
    return days < 1 ? 1 : days;
  }

  String get durationLabel =>
      '$durationDays ${durationDays == 1 ? 'day' : 'days'}';

  double get baseRentalFee => rentalRatePerDay * durationDays;

  double get totalRentalFee {
    final total =
        baseRentalFee + deliveryFee + outstationFee + addOnsFee - discount;
    return total < 0 ? 0 : total;
  }

  bool isActiveOnDate(DateTime date) {
    final startDate = DateTime(date.year, date.month, date.day);
    final endDate = startDate.add(const Duration(days: 1));
    return pickupDateTime.isBefore(endDate) &&
        returnDateTime.isAfter(startDate);
  }
}
