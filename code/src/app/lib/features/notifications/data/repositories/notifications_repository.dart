import '../../../../core/network/api_client.dart';
import '../models/notification_model.dart';

abstract class INotificationsRepository {
  Future<List<NotificationModel>> getNotifications({bool unreadOnly = false, int limit = 50});
  Future<bool> markAsRead(int notificationId);
  Future<bool> markAllAsRead();
  Future<bool> deleteNotification(int notificationId);
  Future<int> runChecks();
}

class NotificationsRepository implements INotificationsRepository {
  final ApiClient apiClient;

  NotificationsRepository({required this.apiClient});

  @override
  Future<List<NotificationModel>> getNotifications({bool unreadOnly = false, int limit = 50}) async {
    final response = await apiClient.get(
      '/notifications',
      queryParameters: {
        'unreadOnly': unreadOnly,
        'limit': limit,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      final inner = data['data'];
      final List rawList;
      if (inner is Map && inner['items'] is List) {
        // Backend returns { data: { items: [...], unreadCount: N } }
        rawList = inner['items'] as List;
      } else if (inner is List) {
        rawList = inner;
      } else {
        return [];
      }
      return rawList
          .whereType<Map>()
          .map((item) => NotificationModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }
    return [];
  }

  @override
  Future<bool> markAsRead(int notificationId) async {
    final response = await apiClient.put('/notifications/$notificationId/read');
    return response.statusCode == 200;
  }

  @override
  Future<bool> markAllAsRead() async {
    final response = await apiClient.put('/notifications/read-all');
    return response.statusCode == 200;
  }

  @override
  Future<bool> deleteNotification(int notificationId) async {
    final response = await apiClient.delete('/notifications/$notificationId');
    return response.statusCode == 200;
  }

  @override
  Future<int> runChecks() async {
    final response = await apiClient.post('/notifications/run-checks');
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] is Map) {
      final inner = data['data'] as Map;
      final generated = inner['generated'] ?? inner['count'] ?? 0;
      return generated is int ? generated : (int.tryParse(generated.toString()) ?? 0);
    }
    return 0;
  }
}
