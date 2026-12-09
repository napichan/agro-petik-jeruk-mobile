import 'dart:typed_data';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/booking.dart';

/// Akses ke endpoint pemesanan pengguna.
class BookingService {
  BookingService._();

  static final BookingService instance = BookingService._();

  /// Katalog paket aktif (harga resmi dari server).
  Future<List<PackageOption>> getPackages() async {
    final response = await ApiClient.instance.getJson('/api/packages');
    final data = response['data'];

    if (data is! List) return const [];

    return data
        .whereType<Map<String, dynamic>>()
        .map(PackageOption.fromJson)
        .toList(growable: false);
  }

  Future<Booking> createBooking({
    required int packageId,
    required DateTime visitDate,
    required String session,
    required int adultCount,
    required int childCount,
    required String contactName,
    required String contactPhone,
    String paymentMethod = 'transfer',
  }) async {
    final response = await ApiClient.instance.postJson(
      '/api/user/bookings',
      body: {
        'package_id': packageId,
        'visit_date': formatApiDate(visitDate),
        'session': session,
        'adult_count': adultCount,
        'child_count': childCount,
        'contact_name': contactName.trim(),
        'contact_phone': contactPhone.trim(),
        'payment_method': paymentMethod,
      },
    );

    return _parseBooking(response);
  }

  Future<List<Booking>> getMyBookings() async {
    final response = await ApiClient.instance.getJson('/api/user/bookings');
    final data = response['data'];

    if (data is! List) return const [];

    return data
        .whereType<Map<String, dynamic>>()
        .map(Booking.fromJson)
        .toList(growable: false);
  }

  /// Membatalkan booking yang masih menunggu pembayaran.
  Future<void> cancelBooking(int bookingId) async {
    await ApiClient.instance.patchJson('/api/user/bookings/$bookingId/cancel');
  }

  /// Menyimpan metode bayar tanpa bukti (QRIS/tunai).
  Future<Booking> setPaymentMethod({
    required int bookingId,
    required String paymentMethod,
  }) async {
    final response = await ApiClient.instance.patchJson(
      '/api/user/bookings/$bookingId/payment-method',
      body: {'payment_method': paymentMethod},
    );

    return _parseBooking(response);
  }

  /// Mengunggah/mengganti bukti transfer untuk booking tertentu.
  Future<Booking> uploadPaymentProof({
    required int bookingId,
    required Uint8List bytes,
    required String filename,
    required String paymentMethod,
  }) async {
    final response = await ApiClient.instance.uploadFile(
      '/api/user/bookings/$bookingId/payment',
      field: 'proof',
      bytes: bytes,
      filename: filename,
      fields: {'payment_method': paymentMethod},
    );

    return _parseBooking(response);
  }

  Booking _parseBooking(Map<String, dynamic> response) {
    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw ApiException('Respons pemesanan tidak dikenali.');
    }

    return Booking.fromJson(data);
  }

  static String formatApiDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
