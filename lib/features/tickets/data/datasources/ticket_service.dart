import '../../../../core/network/api_client.dart';
import '../../domain/entities/ticket.dart';

/// Akses ke endpoint tiket milik pengguna.
class TicketService {
  TicketService._();

  static final TicketService instance = TicketService._();

  Future<List<Ticket>> getMyTickets() async {
    final response = await ApiClient.instance.getJson('/api/user/tickets');
    final data = response['data'];

    if (data is! List) return const [];

    return data
        .whereType<Map<String, dynamic>>()
        .map(Ticket.fromJson)
        .toList(growable: false);
  }

  Future<Ticket> getTicket(String ticketCode) async {
    final response = await ApiClient.instance.getJson(
      '/api/user/tickets/${Uri.encodeComponent(ticketCode)}',
    );
    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw ApiException('Respons tiket tidak dikenali.');
    }

    return Ticket.fromJson(data);
  }
}
