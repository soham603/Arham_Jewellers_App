import 'package:ratnesh_gold_app/utils/ToastUtil.dart';
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;
import 'package:ratnesh_gold_app/data/repositories/admin_access_repository.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/adminAccessModel.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/userSearchModel.dart';
import 'package:ratnesh_gold_app/utils/Enums.dart';

class AdminUserController extends GetxController {
  static AdminUserController get instance => Get.find();

  final _adminAccessRepo = AdminAccessRepository();

  static const int _pageLimit = 10;

  final _requests = <AccessRequestModel>[].obs;
  List<AccessRequestModel> get requests => _requests;

  final _state = CurrentAppState.INITIAL.obs;
  CurrentAppState get state => _state.value;

  final _total = 0.obs;
  int get total => _total.value;

  int _page = 1;
  int _requestSeq = 0;
  bool _hasMore = true;
  bool get hasMore => _hasMore;

  final _activeFilter = 'PENDING'.obs;
  String get activeFilter => _activeFilter.value;

  final _actionState = CurrentAppState.INITIAL.obs;
  CurrentAppState get actionState => _actionState.value;

  final _actioningId = ''.obs;
  String get actioningId => _actioningId.value;

  final _error = ''.obs;
  String get error => _error.value;

  final _searchMode = SearchMode.PHONE.obs;
  SearchMode get searchMode => _searchMode.value;

  final _searchQuery = ''.obs;
  String get searchQuery => _searchQuery.value;

  final _searchResults = <UserSearchModel>[].obs;
  List<UserSearchModel> get searchResults => _searchResults;

  final _searchState = CurrentAppState.INITIAL.obs;
  CurrentAppState get searchState => _searchState.value;

  final _selectedUserId = Rxn<String>();
  String? get selectedUserId => _selectedUserId.value;

  Timer? _debounce;

  @override
  void onInit() {
    super.onInit();
    fetchRequests();
  }

  @override
  void onClose() {
    _debounce?.cancel();
    super.onClose();
  }

  Future<void> fetchRequests({
    bool isPagination = false,
    bool force = false,
  }) async {
    if (!_hasMore && isPagination) return;
    if (!force && _state.value == CurrentAppState.LOADING) return;

    final requestSeq = ++_requestSeq;

    if (!isPagination) {
      _state.value = CurrentAppState.LOADING;
      _page = 1;
      _hasMore = true;
    }

    try {
      final queryParams = <String, dynamic>{
        'page': _page,
        'limit': _pageLimit,
        'status': _activeFilter.value,
      };

      if (_searchQuery.value.trim().isNotEmpty &&
          _searchMode.value == SearchMode.PHONE) {
        queryParams['phoneNumbers'] = _searchQuery.value.trim();
      } else if (_selectedUserId.value != null) {
        queryParams['userId'] = _selectedUserId.value;
      }

      final result = await _adminAccessRepo.fetchAccessRequests(
        queryParams: queryParams,
      );

      if (requestSeq != _requestSeq) return;

      if (isPagination) {
        _requests.addAll(result.items);
      } else {
        _requests.value = result.items;
      }

      _total.value = result.total;

      if (result.items.length < _pageLimit) {
        _hasMore = false;
      } else {
        _page++;
      }

      _state.value = CurrentAppState.SUCCESS;
    } catch (e, st) {
      if (requestSeq == _requestSeq) {
        _state.value = CurrentAppState.ERROR;
        _error.value = e.toString();
      }
    }
  }

  void setFilter(String status) {
    if (_activeFilter.value == status) return;
    _activeFilter.value = status;
    fetchRequests();
  }

  Future<void> loadMore() async {
    if (!_hasMore || _state.value == CurrentAppState.LOADING) return;
    await fetchRequests(isPagination: true);
  }

  @override
  Future<void> refresh() async {
    _page = 1;
    _hasMore = true;
    await fetchRequests();
  }

  void toggleSearchMode() {
    _searchMode.value = _searchMode.value == SearchMode.PHONE
        ? SearchMode.USER
        : SearchMode.PHONE;
    _searchQuery.value = '';
    _searchResults.clear();
    _selectedUserId.value = null;
    _searchState.value = CurrentAppState.INITIAL;
    fetchRequests();
  }

  void onSearchTextChanged(String query) {
    _searchQuery.value = query;

    if (_searchMode.value == SearchMode.PHONE) {
      _debounce?.cancel();
      if (query.trim().isEmpty) {
        fetchRequests();
      } else {
        _debounce = Timer(const Duration(milliseconds: 300), () {
          fetchRequests();
        });
      }
    } else {
      if (query.trim().isEmpty) {
        _searchResults.clear();
        _searchState.value = CurrentAppState.INITIAL;
      } else {
        _searchUsers(query);
      }
    }
  }

  Future<void> _searchUsers(String query) async {
    _searchState.value = CurrentAppState.LOADING;

    try {
      final result = await _adminAccessRepo.fetchUsers(
        queryParams: {'name': query.trim()},
      );

      _searchResults.value = result.items;
      _searchState.value = CurrentAppState.SUCCESS;
    } catch (e, st) {
      _searchState.value = CurrentAppState.ERROR;
      _searchResults.clear();
    }
  }

  void selectUser(UserSearchModel user) {
    _selectedUserId.value = user.id;
    _searchQuery.value = '';
    _searchResults.clear();
    _searchState.value = CurrentAppState.INITIAL;
    _page = 1;
    _hasMore = true;
    fetchRequests();
  }

  void focusUser(UserSearchModel user) {
    _selectedUserId.value = user.id;
    _searchQuery.value = '';
    _searchResults.clear();
    _searchState.value = CurrentAppState.INITIAL;

    final latest = user.accessRequests?.isNotEmpty == true
        ? user.accessRequests!.first.status.toUpperCase()
        : 'PENDING';
    if (const {'PENDING', 'APPROVED', 'REJECTED'}.contains(latest)) {
      _activeFilter.value = latest;
    }

    _page = 1;
    _hasMore = true;
    fetchRequests(force: true);
  }

  void resetSelection() {
    _selectedUserId.value = null;
    _searchQuery.value = '';
    _searchResults.clear();
    _searchState.value = CurrentAppState.INITIAL;
    _activeFilter.value = 'PENDING';
  }

  void clearSearch() {
    _searchQuery.value = '';
    _searchResults.clear();
    _selectedUserId.value = null;
    _searchState.value = CurrentAppState.INITIAL;
    _page = 1;
    _hasMore = true;
    fetchRequests();
  }

  Future<bool> approveRequest({
    required String requestId,
    required DateTime approvedTillDate,
    bool isRetailer = false,
  }) async {
    return _handleAction(
      requestId: requestId,
      body: {
        'requestId': requestId,
        'action': 'APPROVED',
        'approvedTillDate': approvedTillDate.toIso8601String(),
        'retailUser': isRetailer,
      },
      onSuccess: (req) => req.copyWith(
        status: 'APPROVED',
        approvedTill: approvedTillDate,
        isRetailer: isRetailer,
      ),
    );
  }

  Future<bool> rejectRequest({required String requestId}) async {
    return _handleAction(
      requestId: requestId,
      body: {'requestId': requestId, 'action': 'REJECTED'},
      onSuccess: (req) =>
          req.copyWith(status: 'REJECTED', clearApprovedTill: true),
    );
  }

  Future<bool> updateRetailer({
    required String requestId,
    required bool isRetailer,
    required DateTime currentApprovedTill,
  }) async {
    try {
      _actionState.value = CurrentAppState.LOADING;
      _actioningId.value = requestId;
      _error.value = '';

      final response = await _adminAccessRepo.handleAccess(
        actionData: {
          'requestId': requestId,
          'action': 'APPROVED',
          'approvedTillDate': currentApprovedTill
              .add(const Duration(days: 1))
              .toIso8601String(),
          'retailUser': isRetailer,
        },
      );

      if (response['success'] != false) {
        final index = _requests.indexWhere((r) => r.id == requestId);
        if (index != -1) {
          _requests[index] = _requests[index].copyWith(isRetailer: isRetailer);
        }

        _actionState.value = CurrentAppState.SUCCESS;
        _actioningId.value = '';
        ToastUtils.showSuccess(response['message'] ?? "Retailer updated");
        return true;
      }

      final message =
          response['error']?['message'] ??
          response['message'] ??
          "Action failed";

      _actionState.value = CurrentAppState.ERROR;
      _error.value = message;
      ToastUtils.showError(message);
      return false;
    } on DioException catch (e, st) {
      String message =
          e.response?.data?["error"]?["message"] ??
          e.response?.data?["message"] ??
          e.message ??
          "Something went wrong";

      _actionState.value = CurrentAppState.ERROR;
      _error.value = message;
      ToastUtils.showError(message);
      return false;
    } catch (e, st) {
      _actionState.value = CurrentAppState.ERROR;
      _error.value = e.toString();
      ToastUtils.showError(e.toString());
      return false;
    } finally {
      _actioningId.value = '';
    }
  }

  Future<bool> _handleAction({
    required String requestId,
    required Map<String, dynamic> body,
    required AccessRequestModel Function(AccessRequestModel) onSuccess,
  }) async {
    try {
      _actionState.value = CurrentAppState.LOADING;
      _actioningId.value = requestId;
      _error.value = '';

      final response = await _adminAccessRepo.handleAccess(actionData: body);

      if (response['success'] != false) {
        final index = _requests.indexWhere((r) => r.id == requestId);

        if (index != -1) {
          final updated = onSuccess(_requests[index]);

          if (updated.status != _activeFilter.value) {
            _requests.removeAt(index);
            _total.value = (_total.value - 1).clamp(0, 999999);
          } else {
            _requests[index] = updated;
          }
        }

        _actionState.value = CurrentAppState.SUCCESS;
        _actioningId.value = '';
        ToastUtils.showSuccess(response['message'] ?? "Action completed");
        await refresh();
        return true;
      }

      final message =
          response['error']?['message'] ??
          response['message'] ??
          "Action failed";

      _actionState.value = CurrentAppState.ERROR;
      _error.value = message;
      ToastUtils.showError(message);
      return false;
    } on DioException catch (e, st) {
      String message =
          e.response?.data?["error"]?["message"] ??
          e.response?.data?["message"] ??
          e.message ??
          "Something went wrong";

      _actionState.value = CurrentAppState.ERROR;
      _error.value = message;
      ToastUtils.showError(message);
      return false;
    } catch (e, st) {
      _actionState.value = CurrentAppState.ERROR;
      _error.value = e.toString();
      ToastUtils.showError(e.toString());
      return false;
    } finally {
      _actioningId.value = '';
    }
  }
}

enum SearchMode { PHONE, USER }
