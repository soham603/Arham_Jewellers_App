import 'package:dio/dio.dart';
import 'package:ratnesh_gold_app/core/constants/ApiUrlConstants.dart';
import 'package:ratnesh_gold_app/data/repositories/base_repository.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/activityLogModel.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/syncLogModel.dart';
import 'package:ratnesh_gold_app/domain/entities/paginated_result.dart';
import 'package:ratnesh_gold_app/domain/repositories/i_activity_log_repository.dart';

class ActivityLogRepository extends BaseRepository
    implements IActivityLogRepository {
  @override
  Future<ActivityLogPage> fetchActivityLogs({
    Map<String, dynamic>? queryParams,
  }) async {
    final response = await dio.get(
      ApiUrlConstants.ACTIVITY_LOGS,
      queryParameters: queryParams,
      options: Options(extra: {'requiresAuth': true}),
    );
    final responseData = response.data;
    checkApiError(responseData);
    requireData(responseData);
    final data = responseData['data'];
    if (data is! Map) {
      throw ApiException('Unexpected response format', response: responseData);
    }
    final pageData = Map<String, dynamic>.from(data);
    final rawResults = pageData['results'] is List
        ? pageData['results'] as List
        : const [];
    final pagination = parsePagination(pageData);

    final result = PaginatedResult<ActivityLogModel>(
      items: rawResults
          .whereType<Map>()
          .map((e) => ActivityLogModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      total: pagination.total,
      totalPages: pagination.totalPages,
      currentPage: pagination.currentPage,
    );

    return ActivityLogPage(
      items: result.items,
      total: result.total,
      totalPages: result.totalPages,
      page: result.currentPage,
      countsByCategory: _parseCounts(pageData['countsByCategory']),
      countsByStatus: _parseCounts(pageData['countsByStatus']),
      countsByAction: _parseCounts(pageData['countsByAction']),
    );
  }

  @override
  Future<ActivityLogModel> fetchActivityLog(String id) async {
    final response = await dio.get(
      ApiUrlConstants.activityLogDetail(id),
      options: Options(extra: {'requiresAuth': true}),
    );
    final responseData = response.data;
    checkApiError(responseData);
    requireData(responseData);
    final data = responseData['data'];
    if (data is! Map) {
      throw ApiException('Unexpected response format', response: responseData);
    }
    return ActivityLogModel.fromJson(Map<String, dynamic>.from(data));
  }

  @override
  Future<SyncLogPage> fetchSyncLogs({String? date}) async {
    final response = await dio.get(
      ApiUrlConstants.SYNC_LOGS,
      queryParameters: {if (date != null && date.isNotEmpty) 'date': date},
      options: Options(extra: {'requiresAuth': true}),
    );
    final responseData = response.data;
    checkApiError(responseData);
    requireData(responseData);
    final data = responseData['data'];
    if (data is! Map) {
      throw ApiException('Unexpected response format', response: responseData);
    }
    return SyncLogPage.fromJson(Map<String, dynamic>.from(data));
  }

  @override
  Future<SyncLogContent> fetchSyncLogContent(String name, {int? tail}) async {
    final queryParameters = <String, dynamic>{};
    if (tail != null) {
      queryParameters['tail'] = tail;
    }
    final response = await dio.get(
      ApiUrlConstants.syncLogFile(name),
      queryParameters: queryParameters,
      options: Options(extra: {'requiresAuth': true}),
    );
    final responseData = response.data;
    checkApiError(responseData);
    requireData(responseData);
    final data = responseData['data'];
    if (data is! Map) {
      throw ApiException('Unexpected response format', response: responseData);
    }
    return SyncLogContent.fromJson(Map<String, dynamic>.from(data));
  }

  Map<String, int> _parseCounts(dynamic raw) {
    if (raw is! Map) return const {};
    final counts = <String, int>{};
    raw.forEach((key, value) {
      if (key == null) return;
      final parsed = value is int
          ? value
          : int.tryParse(value?.toString() ?? '') ?? 0;
      counts[key.toString()] = parsed;
    });
    return counts;
  }
}
