/// Paket wisata dari `GET /api/packages`.
class PackageOption {
  const PackageOption({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
  });

  final int id;
  final String name;
  final String description;
  final int price;

  /// Satuan harga mengikuti jenis tiket di aplikasi.
  String get unit {
    if (name.toLowerCase().contains('wawancara')) return 'sesi';
    if (name.toLowerCase().contains('penelitian')) return 'pkt';
    return 'orang';
  }

  bool get perPerson => unit == 'orang';

  factory PackageOption.fromJson(Map<String, dynamic> json) {
    return PackageOption(
      id: _asInt(json['id']),
      name: (json['name'] as String? ?? '').trim(),
      description: (json['description'] as String? ?? '').trim(),
      price: _asInt(json['price']),
    );
  }
}

/// Status pembayaran yang menempel pada sebuah booking.
class BookingPayment {
  const BookingPayment({
    required this.id,
    required this.method,
    required this.status,
    this.rejectionReason,
    this.proofUrl,
  });

  final int id;
  final String method;
  final String status;
  final String? rejectionReason;
  final String? proofUrl;

  String get statusLabel {
    switch (status) {
      case 'verified':
        return 'Lunas';
      case 'rejected':
        return 'Ditolak';
      default:
        return 'Menunggu Verifikasi';
    }
  }

  factory BookingPayment.fromJson(Map<String, dynamic> json) {
    return BookingPayment(
      id: _asInt(json['id']),
      method: (json['method'] as String? ?? '-').trim(),
      status: (json['status'] as String? ?? 'pending').trim(),
      rejectionReason: json['rejection_reason'] as String?,
      proofUrl: json['proof_url'] as String?,
    );
  }
}

/// Tiket yang sudah terbit untuk booking ini (jika pembayaran terverifikasi).
class BookingTicketRef {
  const BookingTicketRef({required this.ticketCode, required this.status});

  final String ticketCode;
  final String status;

  factory BookingTicketRef.fromJson(Map<String, dynamic> json) {
    return BookingTicketRef(
      ticketCode: (json['ticket_code'] as String? ?? '').trim(),
      status: (json['status'] as String? ?? 'active').trim(),
    );
  }
}

/// Satu pemesanan milik pengguna.
class Booking {
  const Booking({
    required this.id,
    required this.bookingCode,
    required this.packageName,
    required this.visitDate,
    required this.session,
    required this.visitorCount,
    required this.adultCount,
    required this.childCount,
    required this.totalAmount,
    required this.status,
    this.contactName,
    this.contactPhone,
    this.payment,
    this.ticket,
  });

  final int id;
  final String bookingCode;
  final String packageName;
  final DateTime visitDate;
  final String session;
  final int visitorCount;
  final int adultCount;
  final int childCount;
  final int totalAmount;
  final String status;
  final String? contactName;
  final String? contactPhone;
  final BookingPayment? payment;
  final BookingTicketRef? ticket;

  bool get isConfirmed => status == 'confirmed';
  bool get isCancelled => status == 'cancelled';
  bool get isPaid => payment?.status == 'verified';

  String get statusLabel {
    switch (status) {
      case 'confirmed':
        return 'Terkonfirmasi';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return 'Menunggu Pembayaran';
    }
  }

  factory Booking.fromJson(Map<String, dynamic> json) {
    final payment = json['payment'];
    final ticket = json['ticket'];

    return Booking(
      id: _asInt(json['id']),
      bookingCode: (json['booking_code'] as String? ?? '').trim(),
      packageName: (json['package_name'] as String? ?? '').trim(),
      visitDate:
          DateTime.tryParse(json['visit_date'] as String? ?? '') ??
          DateTime.now(),
      session: (json['session'] as String? ?? '').trim(),
      visitorCount: _asInt(json['visitor_count']),
      adultCount: _asInt(json['adult_count']),
      childCount: _asInt(json['child_count']),
      totalAmount: _asInt(json['total_amount']),
      status: (json['status'] as String? ?? 'pending').trim(),
      contactName: json['contact_name'] as String?,
      contactPhone: json['contact_phone'] as String?,
      payment: payment is Map<String, dynamic>
          ? BookingPayment.fromJson(payment)
          : null,
      ticket: ticket is Map<String, dynamic>
          ? BookingTicketRef.fromJson(ticket)
          : null,
    );
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse('${value ?? ''}'.split('.').first) ?? 0;
}
