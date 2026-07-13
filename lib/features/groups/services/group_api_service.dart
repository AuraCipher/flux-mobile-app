import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

class GroupMember {
  final String userId;
  final String role; // 'owner' | 'admin' | 'member'
  final String username;
  final String? displayName;
  final String? avatarUrl;

  const GroupMember({
    required this.userId,
    required this.role,
    required this.username,
    this.displayName,
    this.avatarUrl,
  });

  factory GroupMember.fromJson(Map<String, dynamic> j) {
    return GroupMember(
      userId: j['user_id'] as String,
      role: j['role'] as String? ?? 'member',
      username: j['username'] as String? ?? '',
      displayName: j['display_name'] as String?,
      avatarUrl: j['avatar_url'] as String?,
    );
  }

  String get displayOrUsername => displayName ?? username;
}

class GroupDetail {
  final String id;
  final String conversationId;
  final String ownerId;
  final String name;
  final String? description;
  final String? avatarUrl;
  final String messageMode; // 'everyone' | 'admin_only'
  final List<GroupMember> members;
  final String myRole;

  const GroupDetail({
    required this.id,
    required this.conversationId,
    required this.ownerId,
    required this.name,
    this.description,
    this.avatarUrl,
    required this.messageMode,
    required this.members,
    required this.myRole,
  });

  bool get canManage => myRole == 'owner' || myRole == 'admin';
  bool get isOwner => myRole == 'owner';
}

class GroupApiService {
  final Dio _dio;

  GroupApiService(this._dio);

  Future<({String groupId, String conversationId})> createGroup({
    required String name,
    String? description,
    required List<String> memberIds,
  }) async {
    final res = await _dio.post('/api/groups', data: {
      'name': name,
      if (description != null) 'description': description,
      'memberIds': memberIds,
    });
    final body = res.data as Map<String, dynamic>;
    if (body['success'] == true) {
      final data = body['data'] as Map<String, dynamic>;
      return (
        groupId: (data['group'] as Map)['id'] as String,
        conversationId: (data['conversation'] as Map)['id'] as String,
      );
    }
    throw ApiException(message: body['error'] as String? ?? 'Failed', statusCode: res.statusCode ?? 500);
  }

  Future<GroupDetail> getGroup(String groupId) async {
    final res = await _dio.get('/api/groups/$groupId');
    final body = res.data as Map<String, dynamic>;
    if (body['success'] == true) {
      final data = body['data'] as Map<String, dynamic>;
      final group = data['group'] as Map<String, dynamic>;
      final members = (data['members'] as List<dynamic>)
          .map((m) => GroupMember.fromJson(m as Map<String, dynamic>))
          .toList();
      return GroupDetail(
        id: group['id'] as String,
        conversationId: group['conversation_id'] as String,
        ownerId: group['owner_id'] as String,
        name: group['name'] as String,
        description: group['description'] as String?,
        avatarUrl: group['avatar_url'] as String?,
        messageMode: group['message_mode'] as String? ?? 'everyone',
        members: members,
        myRole: data['myRole'] as String? ?? 'member',
      );
    }
    throw ApiException(message: 'Failed to load group', statusCode: res.statusCode ?? 500);
  }

  Future<void> updateGroup(String groupId, {String? name, String? description, String? messageMode}) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (description != null) data['description'] = description;
    if (messageMode != null) data['messageMode'] = messageMode;
    await _dio.patch('/api/groups/$groupId', data: data);
  }

  Future<void> inviteMember(String groupId, String userId) async {
    final res = await _dio.post('/api/groups/$groupId/invite', data: {'userId': userId});
    final body = res.data as Map<String, dynamic>;
    if (body['success'] != true) {
      throw ApiException(message: body['error'] as String? ?? 'Failed', statusCode: res.statusCode ?? 500);
    }
  }

  Future<void> kickMember(String groupId, String userId) async {
    final res = await _dio.delete('/api/groups/$groupId/members/$userId');
    final body = res.data as Map<String, dynamic>;
    if (body['success'] != true) {
      throw ApiException(message: body['error'] as String? ?? 'Failed', statusCode: res.statusCode ?? 500);
    }
  }

  Future<void> changeMemberRole(String groupId, String userId, String role) async {
    final res = await _dio.patch('/api/groups/$groupId/members/$userId/role', data: {'role': role});
    final body = res.data as Map<String, dynamic>;
    if (body['success'] != true) {
      throw ApiException(message: body['error'] as String? ?? 'Failed', statusCode: res.statusCode ?? 500);
    }
  }

  Future<bool> leaveGroup(String groupId) async {
    final res = await _dio.delete('/api/groups/$groupId/leave');
    final body = res.data as Map<String, dynamic>;
    return (body['data'] as Map<String, dynamic>?)?['groupDeleted'] as bool? ?? false;
  }

  Future<void> deleteGroup(String groupId) async {
    await _dio.delete('/api/groups/$groupId');
  }
}

final groupApiServiceProvider = Provider<GroupApiService>((ref) {
  return GroupApiService(ref.watch(dioProvider));
});

// ─── Group detail provider ────────────────────────────────────────────────────

class GroupDetailNotifier extends FamilyAsyncNotifier<GroupDetail, String> {
  @override
  Future<GroupDetail> build(String groupId) async {
    return ref.read(groupApiServiceProvider).getGroup(groupId);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(groupApiServiceProvider).getGroup(arg));
  }

  Future<void> kickMember(String userId) async {
    await ref.read(groupApiServiceProvider).kickMember(arg, userId);
    await refresh();
  }

  Future<void> changeMemberRole(String userId, String role) async {
    await ref.read(groupApiServiceProvider).changeMemberRole(arg, userId, role);
    await refresh();
  }

  Future<void> toggleMessageMode() async {
    final current = state.valueOrNull;
    if (current == null) return;
    final newMode = current.messageMode == 'everyone' ? 'admin_only' : 'everyone';
    await ref.read(groupApiServiceProvider).updateGroup(arg, messageMode: newMode);
    await refresh();
  }
}

final groupDetailProvider =
    AsyncNotifierProviderFamily<GroupDetailNotifier, GroupDetail, String>(
  GroupDetailNotifier.new,
);
