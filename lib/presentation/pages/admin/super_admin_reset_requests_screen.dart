import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:ratnesh_gold_app/core/theme/app_colors.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/superAdminResetRequestModel.dart';
import 'package:ratnesh_gold_app/presentation/controllers/admin/DeveloperSecurityController.dart';
import 'package:ratnesh_gold_app/utils/ContextExtensions.dart';
import 'package:ratnesh_gold_app/utils/Enums.dart';

class SuperAdminResetRequestsScreen extends StatefulWidget {
  const SuperAdminResetRequestsScreen({super.key});

  @override
  State<SuperAdminResetRequestsScreen> createState() =>
      _SuperAdminResetRequestsScreenState();
}

class _SuperAdminResetRequestsScreenState
    extends State<SuperAdminResetRequestsScreen> {
  static const List<(String, String)> _filters = [
    ('PENDING', 'Pending'),
    ('ALL', 'All'),
    ('APPROVED', 'Approved'),
    ('REJECTED', 'Rejected'),
  ];

  late final DeveloperSecurityController controller;
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<DeveloperSecurityController>()
        ? Get.find<DeveloperSecurityController>()
        : Get.put(DeveloperSecurityController());
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 250) {
        controller.loadMoreRequests();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.requests.isEmpty &&
          controller.requestState != CurrentAppState.LOADING) {
        controller.loadRequests();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    if (Get.isRegistered<DeveloperSecurityController>()) {
      Get.delete<DeveloperSecurityController>();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        backgroundColor: AppColors.pageBg,
        elevation: 0,
        centerTitle: false,
        title: Text(
          'Password Resets',
          style: TextStyle(
            fontSize: context.getResponsiveSize(5.5),
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        actions: [
          Obx(
            () => Padding(
              padding: EdgeInsets.only(right: context.getResponsiveSize(2)),
              child: Center(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.getResponsiveSize(2.5),
                    vertical: context.heightPercent(0.5),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${controller.requestTotal} total',
                    style: TextStyle(
                      fontSize: context.getResponsiveSize(3),
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryGoldDark,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(right: context.getResponsiveSize(4)),
            child: GestureDetector(
              onTap: controller.loadRequests,
              child: Container(
                padding: EdgeInsets.all(context.getResponsiveSize(2.5)),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.refresh_rounded,
                  size: context.getResponsiveSize(5),
                  color: AppColors.primaryGold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _filterBar(context),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _filterBar(BuildContext context) {
    return Obx(
      () => SizedBox(
        height: context.heightPercent(6),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(
            horizontal: context.getResponsiveSize(4),
            vertical: context.heightPercent(0.6),
          ),
          itemCount: _filters.length,
          separatorBuilder: (_, _) =>
              SizedBox(width: context.getResponsiveSize(2)),
          itemBuilder: (context, index) {
            final (value, label) = _filters[index];
            final isActive = controller.requestFilter == value;
            final color = _statusColor(value);
            return GestureDetector(
              onTap: () => controller.setRequestFilter(value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(
                  horizontal: context.getResponsiveSize(4),
                ),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isActive ? color : color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(3.2),
                    fontWeight: FontWeight.w700,
                    color: isActive ? Colors.white : color,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return Obx(() {
      final list = controller.requests;

      if (controller.requestState == CurrentAppState.LOADING && list.isEmpty) {
        return Center(
          child: CircularProgressIndicator(color: AppColors.primaryGold),
        );
      }

      if (controller.requestState == CurrentAppState.ERROR && list.isEmpty) {
        return _errorView(context);
      }

      if (list.isEmpty) return _emptyView(context);

      return RefreshIndicator(
        onRefresh: controller.loadRequests,
        color: AppColors.primaryGold,
        child: ListView.separated(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            context.getResponsiveSize(4),
            context.heightPercent(1),
            context.getResponsiveSize(4),
            context.heightPercent(3),
          ),
          itemCount: list.length + 1,
          separatorBuilder: (_, _) =>
              SizedBox(height: context.heightPercent(1.2)),
          itemBuilder: (context, index) {
            if (index == list.length) return _listFooter(context);
            return _requestCard(context, list[index]);
          },
        ),
      );
    });
  }

  Widget _requestCard(
    BuildContext context,
    SuperAdminResetRequestModel request,
  ) {
    final statusColor = _statusColor(request.status);
    final requester = request.user;

    return Container(
      padding: EdgeInsets.all(context.getResponsiveSize(4)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: request.isActionable
              ? AppColors.primaryGold.withValues(alpha: 0.45)
              : AppColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: context.getResponsiveSize(10),
                height: context.getResponsiveSize(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    requester.displayName.isNotEmpty
                        ? requester.displayName[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                      fontSize: context.getResponsiveSize(4.4),
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryGold,
                    ),
                  ),
                ),
              ),
              SizedBox(width: context.getResponsiveSize(3)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      requester.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: context.getResponsiveSize(4),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: context.heightPercent(0.3)),
                    Text(
                      requester.phoneNumber.isEmpty
                          ? 'Super Admin'
                          : requester.phoneNumber,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: context.getResponsiveSize(3),
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.getResponsiveSize(2.5),
                  vertical: context.heightPercent(0.4),
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  request.status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: context.getResponsiveSize(2.8),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.heightPercent(1.2)),
          _metaRow(
            context,
            Icons.access_time_rounded,
            'Requested',
            request.requestedAt != null
                ? DateFormat(
                    'dd MMM yyyy, hh:mm a',
                  ).format(request.requestedAt!.toLocal())
                : '—',
          ),
          if (request.reason != null && request.reason!.trim().isNotEmpty) ...[
            SizedBox(height: context.heightPercent(0.8)),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(context.getResponsiveSize(2.5)),
              decoration: BoxDecoration(
                color: AppColors.warmBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                request.reason!.trim(),
                style: TextStyle(
                  fontSize: context.getResponsiveSize(3),
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
          if (!request.isPending &&
              (request.resolvedAt != null || request.resolvedBy != null)) ...[
            SizedBox(height: context.heightPercent(0.8)),
            _metaRow(
              context,
              Icons.verified_user_rounded,
              'Resolved',
              _resolvedLabel(request),
            ),
          ],
          if (request.isActionable) ...[
            SizedBox(height: context.heightPercent(1.2)),
            Obx(() {
              final isLoading =
                  controller.requestActionState == CurrentAppState.LOADING &&
                  controller.actioningRequestId == request.id;
              return Row(
                children: [
                  Expanded(
                    child: _actionButton(
                      context,
                      label: 'Approve',
                      icon: Icons.check_circle_rounded,
                      color: AppColors.primaryGold,
                      isLoading: isLoading,
                      onTap: () => _showApproveDialog(context, request),
                    ),
                  ),
                  SizedBox(width: context.getResponsiveSize(3)),
                  Expanded(
                    child: _actionButton(
                      context,
                      label: 'Reject',
                      icon: Icons.cancel_rounded,
                      color: AppColors.danger,
                      isLoading: isLoading,
                      onTap: () => _showRejectDialog(context, request),
                      outlined: true,
                    ),
                  ),
                ],
              );
            }),
          ],
        ],
      ),
    );
  }

  String _resolvedLabel(SuperAdminResetRequestModel request) {
    final actor = request.resolvedBy?.displayName ?? 'Super Admin';
    final when = request.resolvedAt != null
        ? DateFormat(
            'dd MMM yyyy, hh:mm a',
          ).format(request.resolvedAt!.toLocal())
        : '—';
    return '$actor • $when';
  }

  Widget _metaRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      children: [
        Icon(
          icon,
          size: context.getResponsiveSize(3.4),
          color: AppColors.textMuted,
        ),
        SizedBox(width: context.getResponsiveSize(1.5)),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: context.getResponsiveSize(3),
            color: AppColors.textMuted,
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: context.getResponsiveSize(3),
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    );
  }

  Widget _listFooter(BuildContext context) {
    return Obx(() {
      if (controller.requestState == CurrentAppState.LOADING &&
          controller.requests.isNotEmpty) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: context.heightPercent(2)),
          child: Center(
            child: SizedBox(
              width: context.getResponsiveSize(6),
              height: context.getResponsiveSize(6),
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryGold,
              ),
            ),
          ),
        );
      }
      if (!controller.requestsHasMore && controller.requests.isNotEmpty) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: context.heightPercent(2)),
          child: Center(
            child: Text(
              'All requests loaded',
              style: TextStyle(
                fontSize: context.getResponsiveSize(3),
                color: AppColors.textMuted,
              ),
            ),
          ),
        );
      }
      return const SizedBox.shrink();
    });
  }

  Widget _errorView(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.wifi_off_rounded,
            size: context.getResponsiveSize(14),
            color: AppColors.textMuted,
          ),
          SizedBox(height: context.heightPercent(1.5)),
          Text(
            'Failed to load requests',
            style: TextStyle(
              fontSize: context.getResponsiveSize(4.5),
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          SizedBox(height: context.heightPercent(0.5)),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.getResponsiveSize(8),
            ),
            child: Text(
              controller.requestError,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: context.getResponsiveSize(3.2),
                color: AppColors.textMuted,
              ),
            ),
          ),
          SizedBox(height: context.heightPercent(2)),
          ElevatedButton(
            onPressed: controller.loadRequests,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGold,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Retry', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _emptyView(BuildContext context) {
    final filter = controller.requestFilter.toLowerCase();
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_rounded,
            size: context.getResponsiveSize(16),
            color: AppColors.textMuted,
          ),
          SizedBox(height: context.heightPercent(1.5)),
          Text(
            filter == 'all'
                ? 'No password reset requests'
                : 'No $filter requests',
            style: TextStyle(
              fontSize: context.getResponsiveSize(4.5),
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'APPROVED':
        return AppColors.success;
      case 'REJECTED':
        return AppColors.danger;
      case 'ALL':
        return AppColors.primaryGoldDark;
      default:
        return AppColors.primaryGold;
    }
  }

  Widget _actionButton(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required bool isLoading,
    bool outlined = false,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: context.heightPercent(1.1)),
        decoration: BoxDecoration(
          color: outlined ? Colors.transparent : color,
          borderRadius: BorderRadius.circular(10),
          border: outlined ? Border.all(color: color) : null,
        ),
        child: isLoading
            ? Center(
                child: SizedBox(
                  width: context.getResponsiveSize(4.5),
                  height: context.getResponsiveSize(4.5),
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: outlined ? color : Colors.white,
                  ),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    color: outlined ? color : Colors.white,
                    size: context.getResponsiveSize(4),
                  ),
                  SizedBox(width: context.getResponsiveSize(1.5)),
                  Text(
                    label,
                    style: TextStyle(
                      color: outlined ? color : Colors.white,
                      fontSize: context.getResponsiveSize(3.5),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _showApproveDialog(
    BuildContext context,
    SuperAdminResetRequestModel request,
  ) async {
    final newPasswordController = TextEditingController();
    final adminPasswordController = TextEditingController();
    var obscureNew = true;
    var obscureAdmin = true;
    String? validationError;

    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: context.colorPalette.backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primaryGold,
                  size: 20,
                ),
              ),
              SizedBox(width: context.getResponsiveSize(2)),
              Expanded(
                child: Text(
                  'Approve reset',
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(4.5),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Set a new password for ${request.user.displayName}.',
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(3.6),
                    color: context.colorPalette.textColor,
                  ),
                ),
                SizedBox(height: context.heightPercent(1.5)),
                _passwordField(
                  context,
                  controller: newPasswordController,
                  label: 'New password',
                  hint: 'At least 8 characters',
                  obscure: obscureNew,
                  onToggle: () =>
                      setDialogState(() => obscureNew = !obscureNew),
                ),
                SizedBox(height: context.heightPercent(1.2)),
                _passwordField(
                  context,
                  controller: adminPasswordController,
                  label: 'Your admin password',
                  hint: 'Confirm with your password',
                  obscure: obscureAdmin,
                  onToggle: () =>
                      setDialogState(() => obscureAdmin = !obscureAdmin),
                ),
                if (validationError != null) ...[
                  SizedBox(height: context.heightPercent(1)),
                  Text(
                    validationError!,
                    style: TextStyle(
                      fontSize: context.getResponsiveSize(3),
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(color: context.colorPalette.subTitleColor),
              ),
            ),
            Obx(
              () => ElevatedButton(
                onPressed:
                    controller.requestActionState == CurrentAppState.LOADING
                    ? null
                    : () async {
                        final newPassword = newPasswordController.text.trim();
                        final adminPassword = adminPasswordController.text
                            .trim();
                        if (newPassword.length < 8) {
                          setDialogState(() {
                            validationError =
                                'New password must be at least 8 characters';
                          });
                          return;
                        }
                        if (adminPassword.isEmpty) {
                          setDialogState(() {
                            validationError = 'Enter your admin password';
                          });
                          return;
                        }
                        final success = await controller.approveRequest(
                          requestId: request.id,
                          adminPassword: adminPassword,
                          newPassword: newPassword,
                        );
                        if (success && dialogContext.mounted) {
                          Navigator.of(dialogContext).pop(true);
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGold,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: controller.requestActionState == CurrentAppState.LOADING
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Approve',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );

    newPasswordController.dispose();
    adminPasswordController.dispose();
  }

  Future<void> _showRejectDialog(
    BuildContext context,
    SuperAdminResetRequestModel request,
  ) async {
    final reasonController = TextEditingController();
    final adminPasswordController = TextEditingController();
    var obscureAdmin = true;
    String? validationError;

    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: context.colorPalette.backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.cancel_rounded,
                  color: AppColors.danger,
                  size: 20,
                ),
              ),
              SizedBox(width: context.getResponsiveSize(2)),
              Expanded(
                child: Text(
                  'Reject request',
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(4.5),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reject the password reset request from '
                  '${request.user.displayName}?',
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(3.6),
                    color: context.colorPalette.textColor,
                  ),
                ),
                SizedBox(height: context.heightPercent(1.5)),
                TextField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Reason for rejection',
                    hintStyle: TextStyle(
                      fontSize: context.getResponsiveSize(3.4),
                      color: AppColors.hint,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: EdgeInsets.all(
                      context.getResponsiveSize(3),
                    ),
                  ),
                ),
                SizedBox(height: context.heightPercent(1.2)),
                _passwordField(
                  context,
                  controller: adminPasswordController,
                  label: 'Your admin password',
                  hint: 'Confirm with your password',
                  obscure: obscureAdmin,
                  onToggle: () =>
                      setDialogState(() => obscureAdmin = !obscureAdmin),
                ),
                if (validationError != null) ...[
                  SizedBox(height: context.heightPercent(1)),
                  Text(
                    validationError!,
                    style: TextStyle(
                      fontSize: context.getResponsiveSize(3),
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(color: context.colorPalette.subTitleColor),
              ),
            ),
            Obx(
              () => ElevatedButton(
                onPressed:
                    controller.requestActionState == CurrentAppState.LOADING
                    ? null
                    : () async {
                        final reason = reasonController.text.trim();
                        final adminPassword = adminPasswordController.text
                            .trim();
                        if (reason.isEmpty) {
                          setDialogState(() {
                            validationError = 'A rejection reason is required';
                          });
                          return;
                        }
                        if (adminPassword.isEmpty) {
                          setDialogState(() {
                            validationError = 'Enter your admin password';
                          });
                          return;
                        }
                        final success = await controller.rejectRequest(
                          requestId: request.id,
                          adminPassword: adminPassword,
                          reason: reason,
                        );
                        if (success && dialogContext.mounted) {
                          Navigator.of(dialogContext).pop(true);
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: controller.requestActionState == CurrentAppState.LOADING
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Reject',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );

    reasonController.dispose();
    adminPasswordController.dispose();
  }

  Widget _passwordField(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(
          fontSize: context.getResponsiveSize(3.2),
          color: AppColors.hint,
        ),
        suffixIcon: IconButton(
          onPressed: onToggle,
          icon: Icon(
            obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
            size: context.getResponsiveSize(4.5),
            color: AppColors.textMuted,
          ),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: EdgeInsets.all(context.getResponsiveSize(3)),
      ),
    );
  }
}
