import 'package:dio/dio.dart';
import 'package:ratnesh_gold_app/core/constants/ApiUrlConstants.dart';
import 'package:ratnesh_gold_app/data/repositories/base_repository.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/developerSessionModel.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/superAdminResetRequestModel.dart';
import 'package:ratnesh_gold_app/domain/entities/paginated_result.dart';
import 'package:ratnesh_gold_app/domain/repositories/i_security_repository.dart';

class SecurityRepository extends BaseRepository implements ISecurityRepository {
  @override
  Future<
    ({DeveloperAccountModel developer, List<DeveloperSessionModel> sessions})
  >
  fetchDeveloperSessions() async {
    final response = await dio.get(
      ApiUrlConstants.DEVELOPER_SESSIONS,
      options: Options(extra: {'requiresAuth': true}),
    );
    final responseData = response.data as Map<String, dynamic>;
    checkApiError(responseData);
    requireData(responseData);
    final data = responseData['data'];
    if (data is! Map) {
      throw ApiException('Unexpected response format', response: responseData);
    }
    final pageData = Map<String, dynamic>.from(data);
    final rawDeveloper = pageData['developer'];
    final rawSessions = pageData['sessions'];

    return (
      developer: DeveloperAccountModel.fromJson(
        rawDeveloper is Map
            ? Map<String, dynamic>.from(rawDeveloper)
            : const {},
      ),
      sessions: rawSessions is List
          ? rawSessions
                .whereType<Map>()
                .map(
                  (e) => DeveloperSessionModel.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const <DeveloperSessionModel>[],
    );
  }

  @override
  Future<bool> revokeDeveloperSession(String sessionId) async {
    final response = await dio.delete(
      '${ApiUrlConstants.DEVELOPER_SESSIONS}/$sessionId',
      options: Options(extra: {'requiresAuth': true}),
    );
    final responseData = response.data as Map<String, dynamic>;
    checkApiError(responseData);
    return _readBool(_resolvePayload(responseData), 'revoked');
  }

  @override
  Future<int> revokeAllDeveloperSessions() async {
    final response = await dio.delete(
      ApiUrlConstants.DEVELOPER_SESSIONS,
      options: Options(extra: {'requiresAuth': true}),
    );
    final responseData = response.data as Map<String, dynamic>;
    checkApiError(responseData);
    return _readInt(_resolvePayload(responseData), 'revokedCount');
  }

  @override
  Future<String> setDeveloperAccountStatus(String action) async {
    final response = await dio.patch(
      ApiUrlConstants.DEVELOPER_ACCOUNT,
      data: {'action': action},
      options: Options(extra: {'requiresAuth': true}),
    );
    final responseData = response.data as Map<String, dynamic>;
    checkApiError(responseData);
    final payload = _resolvePayload(responseData);
    final status = payload['userActivationStatus'];
    if (status is String) return status;
    throw ApiException('Unexpected response format', response: responseData);
  }

  @override
  Future<PaginatedResult<SuperAdminResetRequestModel>> fetchResetRequests({
    String? status,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await dio.get(
      ApiUrlConstants.PASSWORD_RESET_REQUESTS,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != null && status.isNotEmpty) 'status': status,
      },
      options: Options(extra: {'requiresAuth': true}),
    );
    final responseData = response.data as Map<String, dynamic>;
    checkApiError(responseData);
    requireData(responseData);
    final data = responseData['data'];
    if (data is! Map) {
      throw ApiException('Unexpected response format', response: responseData);
    }
    final pageData = Map<String, dynamic>.from(data);
    final rawRequests = pageData['requests'];
    final rawPagination = pageData['pagination'];
    final pagination = parsePagination(
      rawPagination is Map
          ? Map<String, dynamic>.from(rawPagination)
          : pageData,
    );

    return PaginatedResult(
      items: rawRequests is List
          ? rawRequests
                .whereType<Map>()
                .map(
                  (e) => SuperAdminResetRequestModel.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const <SuperAdminResetRequestModel>[],
      total: pagination.total,
      totalPages: pagination.totalPages,
      currentPage: pagination.currentPage,
    );
  }

  @override
  Future<SuperAdminResetRequestModel> actOnResetRequest({
    required String requestId,
    required String action,
    required String adminPassword,
    String? newPassword,
    String? reason,
  }) async {
    final response = await dio.patch(
      ApiUrlConstants.PASSWORD_RESET_REQUEST_ACTION,
      data: {
        'requestId': requestId,
        'action': action,
        'adminPassword': adminPassword,
        if (newPassword != null && newPassword.isNotEmpty)
          'newPassword': newPassword,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
      options: Options(extra: {'requiresAuth': true}),
    );
    final responseData = response.data as Map<String, dynamic>;
    checkApiError(responseData);
    requireData(responseData);
    final data = responseData['data'];
    if (data is! Map) {
      throw ApiException('Unexpected response format', response: responseData);
    }
    return SuperAdminResetRequestModel.fromJson(
      Map<String, dynamic>.from(data),
    );
  }

  Map<String, dynamic> _resolvePayload(Map<String, dynamic> responseData) {
    final data = responseData['data'];
    return data is Map ? Map<String, dynamic>.from(data) : responseData;
  }

  bool _readBool(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    return value == true;
  }

  int _readInt(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
