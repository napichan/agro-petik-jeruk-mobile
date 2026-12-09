import '../../../../core/network/api_client.dart';
import '../../domain/entities/app_notification.dart';
import 'notification_local_data_source.dart';

/// Sumber data notifikasi pengguna dari backend (`/api/user/notifications`).
class NotificationRemoteDataSource implements NotificationDataSource {
  NotificationRemoteDataSource();

  @override
  Future<List<AppNotification>> getNotifications() async {
    final response = await ApiClient.instance.getJson('/api/user/notifications');
    final data = response['data'];

    if (data is! List) return const [];

    return data
        .whereType<Map<String, dynamic>>()
        .map(_fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> markAsRead(String id) async {
    await ApiClient.instance.patchJson(
      '/api/user/notifications/${Uri.encodeComponent(id)}/read',
    );
  }

  @override
  Future<void> markAllAsRead() async {
    await ApiClient.instance.patchJson('/api/user/notifications/read-all');
  }

  @override
  Future<void> deleteNotification(String id) async {
    await ApiClient.instance.deleteJson(
      '/api/user/notifications/${Uri.encodeComponent(id)}',
    );
  }

  @override
  Future<void> deleteAll() async {
    await ApiClient.instance.deleteJson('/api/user/notifications');
  }

  AppNotification _fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.tryParse(json['created_at'] as String? ?? '');
    return AppNotification(
      id: '${json['id'] ?? ''}',
      type: _parseType(json['type'] as String? ?? ''),
      title: (json['title'] as String? ?? '').trim(),
      description: (json['description'] as String? ?? '').trim(),
      timeLabel: _formatRelativeTime(createdAt),
      isRead: json['is_read'] == true || json['is_read'] == 1,
    );
  }

  static NotificationType _parseType(String raw) {
    return switch (raw.toLowerCase()) {
      'harvest' => NotificationType.harvest,
      'payment' => NotificationType.payment,
      'voucher' => NotificationType.voucher,
      _ => NotificationType.ticket,
    };
  }

  static String _formatRelativeTime(DateTime? dateTime) {
    if (dateTime == null) return 'Baru saja';

    final local = dateTime.toLocal();
    final diff = DateTime.now().difference(local);

    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays == 1) return 'Kemarin';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }
}
