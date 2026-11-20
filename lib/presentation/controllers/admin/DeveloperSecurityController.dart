import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;
import 'package:ratnesh_gold_app/core/utils/dio_error_helper.dart';
import 'package:ratnesh_gold_app/data/repositories/base_repository.dart';
import 'package:ratnesh_gold_app/data/repositories/security_repository.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/developerSessionModel.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/superAdminResetRequestModel.dart';
import 'package:ratnesh_gold_app/utils/Enums.dart';
import 'package:ratnesh_gold_app/utils/ToastUtil.dart';

class DeveloperSecurityController extends GetxController {
  static DeveloperSecurityController get instance => Get.find();

  final _repo = SecurityRepository();

  static const int _requestPageLimit = 20;

  final _sessions = <DeveloperSessionModel>[].obs;
  List<DeveloperSessionModel> get sessions => _sessions;

  final _developer = Rxn<DeveloperAccountModel>();
  DeveloperAccountModel? get developer => _developer.value;

  final _state = CurrentAppState.INITIAL.obs;
  CurrentAppState get state => _state.value;

  final _error = ''.obs;
  String get error => _error.value;

  final _actionState = CurrentAppState.INITIAL.obs;
  CurrentAppState get actionState => _actionState.value;

  final _actioningId = ''.obs;
  String get actioningId => _actioningId.value;

  bool get isAccountStatusLoading =>
      _actionState.value == CurrentAppState.LOADING &&
      _actioningId.value == _statusActionKey;

  static const String _statusActionKey = '__account_status__';

  final _requests = <SuperAdminResetRequestModel>[].obs;
  List<SuperAdminResetRequestModel> get requests => _requests;

  final _requestState = CurrentAppState.INITIAL.obs;
  CurrentAppState get requestState => _requestState.value;

  final _requestError = ''.obs;
  String get requestError => _requestError.value;

  final _requestTotal = 0.obs;
  int get requestTotal => _requestTotal.value;

  final _requestFilter = 'PENDING'.obs;
  String get requestFilter => _requestFilter.value;

  final _requestActionState = CurrentAppState.INITIAL.obs;
  CurrentAppState get requestActionState => _requestActionState.value;

  final _actioningRequestId = ''.obs;
  String get actioningRequestId => _actioningRequestId.value;

  int _requestPage = 1;
  bool _requestsHasMore = true;
  bool get requestsHasMore => _requestsHasMore;

  int _requestSeq = 0;

  @override
  void onInit() {
    super.onInit();
    load();
    loadRequests();
  }

  Future<void> load() async {
    if (_state.value == CurrentAppState.LOADING) return;
    _state.value = CurrentAppState.LOADING;
    _error.value = '';

    try {
      final result = await _repo.fetchDeveloperSessions();
      _developer.value = result.developer;
      _sessions.value = result.sessions;
      _state.value = CurrentAppState.SUCCESS;
    } on DioException catch (e) {
      _state.value = CurrentAppState.ERROR;
      _error.value = DioErrorHelper.getMessage(e);
    } catch (e) {
      _state.value = CurrentAppState.ERROR;
      _error.value = e.toString();
    }
  }

  @override
  Future<void> refresh() async {
    await load();
    await loadRequests();
  }

  Future<bool> revokeOne(String sessionId) {
    return _runAccountAction(
      actioningId: sessionId,
      successMessage: 'Device logged out',
      action: () async {
        final revoked = await _repo.revokeDeveloperSession(sessionId);
        if (!revoked) {
          throw ApiException('Unable to log out this device');
        }
        await load();
      },
    );
  }

  Future<bool> revokeAll() {
    return _runAccountAction(
      actioningId: '',
      successMessage: 'All developer devices logged out',
      action: () async {
        await _repo.revokeAllDeveloperSessions();
        await load();
      },
    );
  }

  Future<bool> setStatus(String action) {
    final isDisable = action.toUpperCase() == 'DISABLE';
    return _runAccountAction(
      actioningId: _statusActionKey,
      successMessage: isDisable
          ? 'Developer account disabled'
          : 'Developer account enabled',
      action: () async {
        final status = await _repo.setDeveloperAccountStatus(action);
        final current = _developer.value;
        if (current != null) {
          _developer.value = current.copyWith(userActivationStatus: status);
        }
        await load();
      },
    );
  }

  Future<bool> _runAccountAction({
    required String actioningId,
    required Future<void> Function() action,
    String? successMessage,
  }) async {
    if (_actionState.value == CurrentAppState.LOADING) return false;
    _actionState.value = CurrentAppState.LOADING;
    _actioningId.value = actioningId;
    _error.value = '';

    try {
      await action();
      _actionState.value = CurrentAppState.SUCCESS;
      if (successMessage != null) {
        ToastUtils.showSuccess(successMessage);
      }
      return true;
    } on DioException catch (e) {
      final message = DioErrorHelper.getMessage(e);
      _actionState.value = CurrentAppState.ERROR;
      _error.value = message;
      ToastUtils.showError(message);
      return false;
    } catch (e) {
      final message = e is ApiException ? e.message : e.toString();
      _actionState.value = CurrentAppState.ERROR;
      _error.value = message;
      ToastUtils.showError(message);
      return false;
    } finally {
      _actioningId.value = '';
    }
  }

  void setRequestFilter(String filter) {
    if (_requestFilter.value == filter) return;
    _requestFilter.value = filter;
    loadRequests();
  }

  Future<void> loadRequests({bool isPagination = false}) async {
    if (isPagination && !_requestsHasMore) return;
    if (isPagination && _requestState.value == CurrentAppState.LOADING) return;

    final requestSeq = ++_requestSeq;

    if (!isPagination) {
      _requestPage = 1;
      _requestsHasMore = true;
      _requests.clear();
    }

    _requestState.value = CurrentAppState.LOADING;
    _requestError.value = '';

    try {
      final filter = _requestFilter.value;
      final result = await _repo.fetchResetRequests(
        status: filter == 'ALL' ? null : filter,
        page: _requestPage,
        limit: _requestPageLimit,
      );

      if (requestSeq != _requestSeq) return;

      if (isPagination) {
        _requests.addAll(result.items);
      } else {
        _requests.value = result.items;
      }

      _requestTotal.value = result.total;

      if (result.items.length < _requestPageLimit) {
        _requestsHasMore = false;
      } else {
        _requestPage++;
      }

      _requestState.value = CurrentAppState.SUCCESS;
    } on DioException catch (e) {
      if (requestSeq != _requestSeq) return;
      _requestState.value = CurrentAppState.ERROR;
      _requestError.value = DioErrorHelper.getMessage(e);
    } catch (e) {
      if (requestSeq != _requestSeq) return;
      _requestState.value = CurrentAppState.ERROR;
      _requestError.value = e.toString();
    }
  }

  Future<void> loadMoreRequests() async {
    if (!_requestsHasMore || _requestState.value == CurrentAppState.LOADING) {
      return;
    }
    await loadRequests(isPagination: true);
  }

  Future<bool> approveRequest({
    required String requestId,
    required String adminPassword,
    required String newPassword,
  }) {
    return _runRequestAction(
      requestId: requestId,
      action: 'APPROVE',
      adminPassword: adminPassword,
      newPassword: newPassword,
      successMessage: 'Password reset approved',
    );
  }

  Future<bool> rejectRequest({
    required String requestId,
    required String adminPassword,
    required String reason,
  }) {
    return _runRequestAction(
      requestId: requestId,
      action: 'REJECT',
      adminPassword: adminPassword,
      reason: reason,
      successMessage: 'Password reset request rejected',
    );
  }

  Future<bool> _runRequestAction({
    required String requestId,
    required String action,
    required String adminPassword,
    String? newPassword,
    String? reason,
    String? successMessage,
  }) async {
    if (_requestActionState.value == CurrentAppState.LOADING) return false;
    _requestActionState.value = CurrentAppState.LOADING;
    _actioningRequestId.value = requestId;
    _requestError.value = '';

    try {
      await _repo.actOnResetRequest(
        requestId: requestId,
        action: action,
        adminPassword: adminPassword,
        newPassword: newPassword,
        reason: reason,
      );
      _requestActionState.value = CurrentAppState.SUCCESS;
      if (successMessage != null) {
        ToastUtils.showSuccess(successMessage);
      }
      await loadRequests();
      return true;
    } on DioException catch (e) {
      final message = DioErrorHelper.getMessage(e);
      _requestActionState.value = CurrentAppState.ERROR;
      _requestError.value = message;
      ToastUtils.showError(message);
      return false;
    } catch (e) {
      final message = e is ApiException ? e.message : e.toString();
      _requestActionState.value = CurrentAppState.ERROR;
      _requestError.value = message;
      ToastUtils.showError(message);
      return false;
    } finally {
      _actioningRequestId.value = '';
    }
  }
}
