import 'dart:async';

import 'package:get/get.dart' hide Response;
import 'package:intl/intl.dart';
import 'package:ratnesh_gold_app/data/repositories/activity_log_repository.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/activityLogModel.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/syncLogModel.dart';
import 'package:ratnesh_gold_app/utils/Enums.dart';

enum ActivityRangePreset { all, today, last7Days, last30Days, custom }

class ActivityLogController extends GetxController {
  static ActivityLogController get instance => Get.find();

  final _repo = ActivityLogRepository();

  static const int _pageLimit = 20;
  static const String _syncCategory = 'SYNC';

  final _items = <ActivityLogModel>[].obs;
  List<ActivityLogModel> get items => _items;

  final _state = CurrentAppState.INITIAL.obs;
  CurrentAppState get state => _state.value;

  final _error = ''.obs;
  String get error => _error.value;

  final _total = 0.obs;
  int get total => _total.value;

  int _page = 1;
  bool _hasMore = true;
  bool get hasMore => _hasMore;

  final _countsByCategory = <String, int>{}.obs;
  Map<String, int> get countsByCategory => _countsByCategory;

  final _countsByStatus = <String, int>{}.obs;
  Map<String, int> get countsByStatus => _countsByStatus;

  final _activeCategory = 'ALL'.obs;
  String get activeCategory => _activeCategory.value;

  final _activeStatus = 'ALL'.obs;
  String get activeStatus => _activeStatus.value;

  final _searchQuery = ''.obs;
  String get searchQuery => _searchQuery.value;

  final _subjectId = ''.obs;
  String get subjectId => _subjectId.value;

  final _subjectName = ''.obs;
  String get subjectName => _subjectName.value;

  final _rangePreset = ActivityRangePreset.all.obs;
  ActivityRangePreset get rangePreset => _rangePreset.value;

  final _rangeLabel = ''.obs;
  String get rangeLabel => _rangeLabel.value;

  final _syncListState = CurrentAppState.INITIAL.obs;
  CurrentAppState get syncListState => _syncListState.value;

  final _syncError = ''.obs;
  String get syncError => _syncError.value;

  final _syncFiles = <SyncLogFile>[].obs;
  List<SyncLogFile> get syncFiles => _syncFiles;

  final _syncWatermark = Rxn<SyncStateModel>();
  SyncStateModel? get syncWatermark => _syncWatermark.value;

  final _syncDate = RxnString();
  String? get syncDate => _syncDate.value;

  Timer? _debounce;
  int _requestSeq = 0;
  int _syncRequestSeq = 0;
  DateTime? _from;
  DateTime? _to;

  bool get isSyncView => _activeCategory.value == _syncCategory;

  DateTime? get rangeStart => _from;
  DateTime? get rangeEnd => _to;

  String get rangeDisplayLabel {
    switch (_rangePreset.value) {
      case ActivityRangePreset.all:
        return 'All time';
      case ActivityRangePreset.today:
        return 'Today';
      case ActivityRangePreset.last7Days:
        return '7 days';
      case ActivityRangePreset.last30Days:
        return '30 days';
      case ActivityRangePreset.custom:
        return _rangeLabel.value.isEmpty ? 'Custom' : _rangeLabel.value;
    }
  }

  int get filterActiveCount {
    var count = 0;
    if (_rangePreset.value != ActivityRangePreset.all) count++;
    if (_activeCategory.value != 'ALL') count++;
    if (_activeStatus.value != 'ALL') count++;
    return count;
  }

  bool get hasActiveFilters =>
      _activeCategory.value != 'ALL' ||
      _activeStatus.value != 'ALL' ||
      _rangePreset.value != ActivityRangePreset.all ||
      _searchQuery.value.trim().isNotEmpty ||
      _subjectId.value.isNotEmpty;

  int countForCategory(String category) {
    if (category == 'ALL') {
      final sum = _countsByCategory.values.fold<int>(
        0,
        (total, value) => total + value,
      );
      return sum > 0 ? sum : _total.value;
    }
    return _countsByCategory[category] ?? 0;
  }

  int countForStatus(String status) {
    if (status == 'ALL') {
      final sum = _countsByStatus.values.fold<int>(
        0,
        (total, value) => total + value,
      );
      return sum > 0 ? sum : _total.value;
    }
    return _countsByStatus[status] ?? 0;
  }

  @override
  void onInit() {
    super.onInit();
    fetchLogs();
  }

  @override
  void onClose() {
    _debounce?.cancel();
    super.onClose();
  }

  Future<void> fetchLogs({bool isPagination = false}) async {
    if (isSyncView) return;
    if (!_hasMore && isPagination) return;

    final requestSeq = ++_requestSeq;
    _state.value = CurrentAppState.LOADING;
    if (!isPagination) {
      _page = 1;
      _hasMore = true;
    }

    try {
      final queryParams = <String, dynamic>{'page': _page, 'limit': _pageLimit};

      if (_activeCategory.value != 'ALL') {
        queryParams['category'] = _activeCategory.value;
      }
      if (_activeStatus.value != 'ALL') {
        queryParams['status'] = _activeStatus.value;
      }
      if (_from != null) {
        queryParams['from'] = _from!.toUtc().toIso8601String();
      }
      if (_to != null) {
        queryParams['to'] = _to!.toUtc().toIso8601String();
      }
      if (_searchQuery.value.trim().isNotEmpty) {
        queryParams['q'] = _searchQuery.value.trim();
      }
      if (_subjectId.value.isNotEmpty) {
        queryParams['subjectId'] = _subjectId.value;
      }

      final result = await _repo.fetchActivityLogs(queryParams: queryParams);

      if (requestSeq != _requestSeq) return;

      if (isPagination) {
        _items.addAll(result.items);
      } else {
        _items.value = result.items;
      }

      _total.value = result.total;
      _countsByCategory.assignAll(result.countsByCategory);
      _countsByStatus.assignAll(result.countsByStatus);

      if (result.items.length < _pageLimit) {
        _hasMore = false;
      } else {
        _page++;
      }

      _state.value = CurrentAppState.SUCCESS;
    } catch (e) {
      if (requestSeq != _requestSeq) return;
      _state.value = CurrentAppState.ERROR;
      _error.value = e.toString();
    }
  }

  void setCategory(String category) {
    if (_activeCategory.value == category) return;
    _activeCategory.value = category;
    _debounce?.cancel();
    _items.clear();
    _requestSeq++;

    if (category == _syncCategory) {
      loadSyncLogs();
      return;
    }

    fetchLogs();
  }

  void setStatus(String status) {
    if (_activeStatus.value == status) return;
    _activeStatus.value = status;
    if (isSyncView) return;
    _debounce?.cancel();
    _items.clear();
    fetchLogs();
  }

  void setRange(ActivityRangePreset preset, {DateTime? start, DateTime? end}) {
    if (!_resolveRange(preset, start: start, end: end)) return;
    if (isSyncView) return;
    _items.clear();
    fetchLogs();
  }

  void applyFilters({
    required String category,
    required String status,
    required ActivityRangePreset range,
    DateTime? start,
    DateTime? end,
  }) {
    _debounce?.cancel();

    final isSync = category == _syncCategory;
    final nextStatus = isSync ? 'ALL' : status;
    final nextRange = isSync ? ActivityRangePreset.all : range;

    final categoryChanged = _activeCategory.value != category;
    final statusChanged = _activeStatus.value != nextStatus;
    final rangeChanged =
        _rangePreset.value != nextRange ||
        (nextRange == ActivityRangePreset.custom && !_isSameDay(_from, start));

    if (!categoryChanged && !statusChanged && !rangeChanged) return;
    if (!_resolveRange(nextRange, start: start, end: end)) return;

    _activeCategory.value = category;
    _activeStatus.value = nextStatus;
    _items.clear();
    _requestSeq++;

    if (isSync) {
      loadSyncLogs();
      return;
    }

    fetchLogs();
  }

  bool _resolveRange(
    ActivityRangePreset preset, {
    DateTime? start,
    DateTime? end,
  }) {
    final now = DateTime.now();
    DateTime dayStart(DateTime value) =>
        DateTime(value.year, value.month, value.day);

    switch (preset) {
      case ActivityRangePreset.all:
        _from = null;
        _to = null;
        _rangeLabel.value = 'All time';
        break;
      case ActivityRangePreset.today:
        _from = dayStart(now);
        _to = now;
        _rangeLabel.value = 'Today';
        break;
      case ActivityRangePreset.last7Days:
        _from = dayStart(now.subtract(const Duration(days: 6)));
        _to = now;
        _rangeLabel.value = '7 days';
        break;
      case ActivityRangePreset.last30Days:
        _from = dayStart(now.subtract(const Duration(days: 29)));
        _to = now;
        _rangeLabel.value = '30 days';
        break;
      case ActivityRangePreset.custom:
        final resolvedStart = start ?? _from;
        final resolvedEnd = end ?? _to;
        if (resolvedStart == null || resolvedEnd == null) return false;
        _from = dayStart(resolvedStart);
        _to = DateTime(
          resolvedEnd.year,
          resolvedEnd.month,
          resolvedEnd.day,
          23,
          59,
          59,
        );
        final formatter = DateFormat('d MMM');
        _rangeLabel.value =
            '${formatter.format(resolvedStart)} – ${formatter.format(resolvedEnd)}';
        break;
    }

    _rangePreset.value = preset;
    return true;
  }

  bool _isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return a == null && b == null;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void onSearchChanged(String query) {
    _searchQuery.value = query;
    _debounce?.cancel();
    if (isSyncView) return;
    if (query.trim().isEmpty) {
      fetchLogs();
    } else {
      _debounce = Timer(const Duration(milliseconds: 400), () {
        fetchLogs();
      });
    }
  }

  void clearSearch() {
    _searchQuery.value = '';
    _debounce?.cancel();
    if (isSyncView) return;
    fetchLogs();
  }

  void selectSubject(String? id, String? name) {
    _subjectId.value = id?.trim() ?? '';
    _subjectName.value = name?.trim() ?? '';
    _activeCategory.value = 'ALL';
    _items.clear();
    fetchLogs();
  }

  void clearSubject() {
    if (_subjectId.value.isEmpty) return;
    _subjectId.value = '';
    _subjectName.value = '';
    _items.clear();
    fetchLogs();
  }

  void clearFilters() {
    _debounce?.cancel();
    _activeCategory.value = 'ALL';
    _activeStatus.value = 'ALL';
    _rangePreset.value = ActivityRangePreset.all;
    _rangeLabel.value = 'All time';
    _searchQuery.value = '';
    _subjectId.value = '';
    _subjectName.value = '';
    _from = null;
    _to = null;
    _items.clear();
    fetchLogs();
  }

  Future<void> loadMore() async {
    if (isSyncView) return;
    if (!_hasMore || _state.value == CurrentAppState.LOADING) return;
    await fetchLogs(isPagination: true);
  }

  @override
  Future<void> refresh() async {
    if (isSyncView) {
      await loadSyncLogs();
      return;
    }
    _page = 1;
    _hasMore = true;
    await fetchLogs();
  }

  Future<void> loadSyncLogs() async {
    final requestSeq = ++_syncRequestSeq;
    _syncListState.value = CurrentAppState.LOADING;
    _syncError.value = '';

    try {
      final result = await _repo.fetchSyncLogs(date: _syncDate.value);

      if (requestSeq != _syncRequestSeq) return;

      _syncFiles.value = result.files;
      _syncWatermark.value = result.syncState;
      _syncListState.value = CurrentAppState.SUCCESS;
    } catch (e) {
      if (requestSeq != _syncRequestSeq) return;
      _syncListState.value = CurrentAppState.ERROR;
      _syncError.value = e.toString();
    }
  }

  Future<void> selectSyncDate(DateTime? date) async {
    _syncDate.value = date == null
        ? null
        : DateFormat('yyyy-MM-dd').format(date);
    await loadSyncLogs();
  }
}
