import '../../../../core/network/api_client.dart';
import '../../../../core/storage/offline_cache_service.dart';
import '../models/class_model.dart';
import '../models/class_roster_model.dart';
import '../models/team_model.dart';

abstract class IClassesRepository {
  Future<List<ClassModel>> getUserClasses();
  Future<ClassModel> joinClass(String code);
  Future<ClassModel> createClass(String name, String description);
  Future<bool> deleteClass(int classId);
  Future<List<TeamModel>> getUserTeams();
  Future<TeamModel> createTeam(String name, int classId);
  Future<bool> joinTeam(int teamId);
  Future<bool> leaveTeam(int teamId);
  Future<bool> deleteTeam(int teamId);
  Future<Map<String, dynamic>> getTeamById(int teamId);
  Future<bool> addTeamMember(int teamId, int userId, {String role = 'member'});
  Future<bool> removeTeamMember(int teamId, int userId);
  Future<List<Map<String, dynamic>>> searchUsers({String query = '', String? role, int? classId});
  Future<ClassRosterDetailModel> getClassRoster(int classId);
  Future<bool> removeStudentFromClass(int classId, int studentId);
}

class ClassesRepository implements IClassesRepository {
  final ApiClient apiClient;
  final IOfflineCacheService? cacheService;

  ClassesRepository({required this.apiClient, this.cacheService});

  @override
  Future<List<ClassModel>> getUserClasses() async {
    try {
      final response = await apiClient.get('/classes');
      final data = response.data;
      if (data is Map<String, dynamic> && data['data'] != null) {
        final list = data['data'] as List;
        final classes = list.map((item) => ClassModel.fromJson(item as Map<String, dynamic>)).toList();
        if (cacheService != null) {
          final jsonList = classes.map((c) => c.toJson()).toList();
          await cacheService!.cacheJsonList('cached_user_classes', jsonList);
        }
        return classes;
      }
    } catch (_) {
      if (cacheService != null) {
        final cached = await cacheService!.getCachedJsonList('cached_user_classes');
        if (cached != null && cached.isNotEmpty) {
          return cached.map((item) => ClassModel.fromJson(item)).toList();
        }
      }
      return [];
    }
    return [];
  }

  @override
  Future<ClassModel> joinClass(String code) async {
    final response = await apiClient.post(
      '/classes/join',
      data: {'code': code.trim().toUpperCase()},
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      return ClassModel.fromJson(data['data'] as Map<String, dynamic>);
    }
    throw Exception(data?['message'] ?? 'Failed to join class');
  }

  @override
  Future<ClassModel> createClass(String name, String description) async {
    final response = await apiClient.post(
      '/classes',
      data: {
        'name': name.trim(),
        'description': description.trim(),
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      return ClassModel.fromJson(data['data'] as Map<String, dynamic>);
    }
    throw Exception(data?['message'] ?? 'Failed to create class');
  }

  @override
  Future<bool> deleteClass(int classId) async {
    final response = await apiClient.delete('/classes/$classId');
    final data = response.data;
    if (data is Map<String, dynamic> && data['success'] == true) {
      return true;
    }
    return response.statusCode == 200;
  }

  @override
  Future<List<TeamModel>> getUserTeams() async {
    try {
      final response = await apiClient.get('/teams');
      final data = response.data;
      if (data is Map<String, dynamic> && data['data'] != null) {
        final list = data['data'] as List;
        final teams = list.map((item) => TeamModel.fromJson(item as Map<String, dynamic>)).toList();
        if (cacheService != null) {
          await cacheService!.cacheJsonList(
            'cached_user_teams',
            teams.map((t) => t.toJson()).toList(),
          );
        }
        return teams;
      }
    } catch (_) {
      if (cacheService != null) {
        final cached = await cacheService!.getCachedJsonList('cached_user_teams');
        if (cached != null && cached.isNotEmpty) {
          return cached.map((item) => TeamModel.fromJson(item)).toList();
        }
      }
    }
    return [];
  }

  @override
  Future<TeamModel> createTeam(String name, int classId) async {
    final response = await apiClient.post(
      '/teams',
      data: {
        'name': name.trim(),
        'classId': classId,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      return TeamModel.fromJson(data['data'] as Map<String, dynamic>);
    }
    throw Exception(data?['message'] ?? 'Failed to create team');
  }

  @override
  Future<bool> joinTeam(int teamId) async {
    final response = await apiClient.post('/teams/$teamId/join');
    final data = response.data;
    if (data is Map<String, dynamic> && data['success'] == true) {
      return true;
    }
    return response.statusCode == 200;
  }

  @override
  Future<bool> leaveTeam(int teamId) async {
    final response = await apiClient.post('/teams/$teamId/leave');
    final data = response.data;
    if (data is Map<String, dynamic> && data['success'] == true) {
      return true;
    }
    return response.statusCode == 200;
  }

  @override
  Future<bool> deleteTeam(int teamId) async {
    final response = await apiClient.delete('/teams/$teamId');
    final data = response.data;
    if (data is Map<String, dynamic> && data['success'] == true) {
      return true;
    }
    return response.statusCode == 200;
  }

  @override
  Future<Map<String, dynamic>> getTeamById(int teamId) async {
    final response = await apiClient.get('/teams/$teamId');
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>) {
      return data['data'] as Map<String, dynamic>;
    }
    throw Exception('Team not found');
  }

  @override
  Future<bool> addTeamMember(int teamId, int userId, {String role = 'member'}) async {
    final response = await apiClient.post(
      '/teams/$teamId/members',
      data: {'userId': userId, 'role': role},
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['success'] == true) {
      return true;
    }
    return response.statusCode == 200;
  }

  @override
  Future<bool> removeTeamMember(int teamId, int userId) async {
    final response = await apiClient.delete('/teams/$teamId/members/$userId');
    final data = response.data;
    if (data is Map<String, dynamic> && data['success'] == true) {
      return true;
    }
    return response.statusCode == 200;
  }

  @override
  Future<List<Map<String, dynamic>>> searchUsers({String query = '', String? role, int? classId}) async {
    final params = <String, dynamic>{};
    if (query.trim().isNotEmpty) params['q'] = query.trim();
    if (role != null && role.isNotEmpty) params['role'] = role;
    if (classId != null) params['classId'] = classId;

    final response = await apiClient.get('/users/search', queryParameters: params.isEmpty ? null : params);
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] is List) {
      return (data['data'] as List).whereType<Map<String, dynamic>>().toList();
    }
    return [];
  }

  @override
  Future<ClassRosterDetailModel> getClassRoster(int classId) async {
    final response = await apiClient.get('/classes/$classId');
    final data = response.data;
    if (data is Map<String, dynamic> && data['data'] != null) {
      return ClassRosterDetailModel.fromJson(data['data'] as Map<String, dynamic>);
    }
    throw Exception('Class not found');
  }

  @override
  Future<bool> removeStudentFromClass(int classId, int studentId) async {
    final response = await apiClient.delete('/classes/$classId/students/$studentId');
    final data = response.data;
    if (data is Map<String, dynamic> && data['success'] == true) {
      return true;
    }
    return false;
  }
}
