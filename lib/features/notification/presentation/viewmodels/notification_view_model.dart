import 'package:flutter/foundation.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../domain/usecases/get_notifications.dart';
import '../../domain/usecases/mark_all_notifications_read.dart';

class NotificationViewModel extends ChangeNotifier {
  NotificationViewModel(
    this._getNotifications,
    this._markAllAsRead, {
    this.repository,
  });

  final GetNotifications _getNotifications;
  final MarkAllNotificationsRead _markAllAsRead;
  final NotificationRepository? repository;

  List<AppNotification> _notifications = const [];
  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;

  List<AppNotification> get notifications => _notifications;
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _notifications = await _getNotifications();
    } catch (_) {
      _errorMessage = 'Gagal memuat notifikasi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> markAsRead(String id) async {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index < 0 || _notifications[index].isRead) return;

    final previous = _notifications;
    _notifications = [
      for (final item in _notifications)
        item.id == id ? item.copyWith(isRead: true) : item,
    ];
    notifyListeners();

    try {
      await repository?.markAsRead(id);
    } catch (_) {
      _notifications = previous;
      _errorMessage = 'Gagal memperbarui status notifikasi.';
      notifyListeners();
    }
  }

  Future<void> markAllAsRead() async {
    if (_isMutating || unreadCount == 0) return;

    _isMutating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _markAllAsRead();
      _notifications = _notifications
          .map((item) => item.copyWith(isRead: true))
          .toList(growable: false);
    } catch (_) {
      _errorMessage = 'Gagal menandai semua notifikasi.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<bool> deleteNotification(String id) async {
    if (_isMutating) return false;

    final previous = _notifications;
    _notifications = _notifications
        .where((item) => item.id != id)
        .toList(growable: false);
    _errorMessage = null;
    notifyListeners();

    try {
      await repository?.deleteNotification(id);
      return true;
    } catch (_) {
      _notifications = previous;
      _errorMessage = 'Gagal menghapus notifikasi.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAll() async {
    if (_isMutating || _notifications.isEmpty) return false;

    _isMutating = true;
    final previous = _notifications;
    _notifications = const [];
    _errorMessage = null;
    notifyListeners();

    try {
      await repository?.deleteAll();
      return true;
    } catch (_) {
      _notifications = previous;
      _errorMessage = 'Gagal menghapus semua notifikasi.';
      return false;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }
}
