/// Tiket masuk yang sudah diterbitkan setelah pembayaran diverifikasi admin.
class Ticket {
  const Ticket({
    required this.ticketCode,
    required this.status,
    required this.packageName,
    required this.visitDate,
    required this.session,
    required this.visitorCount,
    required this.adultCount,
    required this.childCount,
    required this.totalAmount,
    required this.bookingStatus,
    this.contactName,
    this.qrToken,
  });

  final String ticketCode;
  final String status;
  final String packageName;
  final DateTime visitDate;
  final String session;
  final int visitorCount;
  final int adultCount;
  final int childCount;
  final int totalAmount;
  final String bookingStatus;
  final String? contactName;

  /// Token mentah yang discan admin di pintu masuk.
  final String? qrToken;

  bool get isActive => status == 'active';

  String get statusLabel {
    switch (status) {
      case 'used':
        return 'Sudah Dipakai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return 'Tiket Aktif';
    }
  }

  factory Ticket.fromJson(Map<String, dynamic> json) {
    return Ticket(
      ticketCode: (json['ticket_code'] as String? ?? '').trim(),
      status: (json['status'] as String? ?? 'active').trim(),
      packageName: (json['package_name'] as String? ?? '').trim(),
      visitDate:
          DateTime.tryParse(json['visit_date'] as String? ?? '') ??
          DateTime.now(),
      session: (json['session'] as String? ?? '').trim(),
      visitorCount: _toInt(json['visitor_count']),
      adultCount: _toInt(json['adult_count']),
      childCount: _toInt(json['child_count']),
      totalAmount: _toInt(json['total_amount']),
      bookingStatus: (json['booking_status'] as String? ?? '').trim(),
      contactName: json['contact_name'] as String?,
      qrToken: json['qr_token'] as String?,
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse('${value ?? ''}'.split('.').first) ?? 0;
}
