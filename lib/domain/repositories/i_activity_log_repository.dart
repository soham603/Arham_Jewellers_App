import 'package:ratnesh_gold_app/domain/entities/admin/activityLogModel.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/syncLogModel.dart';

abstract class IActivityLogRepository {
  Future<ActivityLogPage> fetchActivityLogs({
    Map<String, dynamic>? queryParams,
  });
  Future<ActivityLogModel> fetchActivityLog(String id);
  Future<SyncLogPage> fetchSyncLogs({String? date});
  Future<SyncLogContent> fetchSyncLogContent(String name, {int? tail});
}
