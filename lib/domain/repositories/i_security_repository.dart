import 'package:ratnesh_gold_app/domain/entities/admin/developerSessionModel.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/superAdminResetRequestModel.dart';
import 'package:ratnesh_gold_app/domain/entities/paginated_result.dart';

abstract class ISecurityRepository {
  Future<
    ({DeveloperAccountModel developer, List<DeveloperSessionModel> sessions})
  >
  fetchDeveloperSessions();
  Future<bool> revokeDeveloperSession(String sessionId);
  Future<int> revokeAllDeveloperSessions();
  Future<String> setDeveloperAccountStatus(String action);
  Future<PaginatedResult<SuperAdminResetRequestModel>> fetchResetRequests({
    String? status,
    int page,
    int limit,
  });
  Future<SuperAdminResetRequestModel> actOnResetRequest({
    required String requestId,
    required String action,
    required String adminPassword,
    String? newPassword,
    String? reason,
  });
}
