import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:ratnesh_gold_app/core/theme/app_colors.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/developerSessionModel.dart';
import 'package:ratnesh_gold_app/presentation/controllers/AuthController.dart';
import 'package:ratnesh_gold_app/presentation/controllers/admin/DeveloperSecurityController.dart';
import 'package:ratnesh_gold_app/utils/ContextExtensions.dart';
import 'package:ratnesh_gold_app/utils/Enums.dart';

class DeveloperDevicesScreen extends StatefulWidget {
  const DeveloperDevicesScreen({super.key});

  @override
  State<DeveloperDevicesScreen> createState() => _DeveloperDevicesScreenState();
}

class _DeveloperDevicesScreenState extends State<DeveloperDevicesScreen> {
  late final DeveloperSecurityController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<DeveloperSecurityController>()
        ? Get.find<DeveloperSecurityController>()
        : Get.put(DeveloperSecurityController());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.developer == null &&
          controller.state != CurrentAppState.LOADING) {
        controller.load();
      }
    });
  }

  @override
  void dispose() {
    if (Get.isRegistered<DeveloperSecurityController>()) {
      Get.delete<DeveloperSecurityController>();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authController = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>()
        : Get.put(AuthController());
    final isSelf = authController.user?.isDeveloperSuperAdmin == true;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        backgroundColor: AppColors.pageBg,
        elevation: 0,
        centerTitle: false,
        title: Text(
          'Developer Devices',
          style: TextStyle(
            fontSize: context.getResponsiveSize(5.5),
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: context.getResponsiveSize(4)),
            child: GestureDetector(
              onTap: controller.refresh,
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
      body: Obx(() {
        final developer = controller.developer;

        if (controller.state == CurrentAppState.LOADING && developer == null) {
          return Center(
            child: CircularProgressIndicator(color: AppColors.primaryGold),
          );
        }

        if (controller.state == CurrentAppState.ERROR && developer == null) {
          return _errorView(context);
        }

        return RefreshIndicator(
          onRefresh: controller.refresh,
          color: AppColors.primaryGold,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              context.getResponsiveSize(4),
              context.heightPercent(1.5),
              context.getResponsiveSize(4),
              context.heightPercent(4),
            ),
            children: [
              if (developer != null)
                _accountCard(context, developer, isSelf: isSelf),
              SizedBox(height: context.heightPercent(2.5)),
              _sessionsHeader(context),
              SizedBox(height: context.heightPercent(1.2)),
              if (controller.sessions.isEmpty)
                _emptySessionsCard(context)
              else
                ...controller.sessions.map(
                  (session) => Padding(
                    padding: EdgeInsets.only(
                      bottom: context.heightPercent(1.2),
                    ),
                    child: _sessionCard(context, session),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _accountCard(
    BuildContext context,
    DeveloperAccountModel developer, {
    required bool isSelf,
  }) {
    final isDisabled = developer.isDeactivated;
    final statusColor = isDisabled ? AppColors.danger : AppColors.success;

    return Container(
      padding: EdgeInsets.all(context.getResponsiveSize(4)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: context.getResponsiveSize(12),
                height: context.getResponsiveSize(12),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.shield_rounded,
                  color: AppColors.primaryGold,
                  size: context.getResponsiveSize(6),
                ),
              ),
              SizedBox(width: context.getResponsiveSize(3)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      developer.name.isEmpty
                          ? 'Developer account'
                          : developer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: context.getResponsiveSize(4.4),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: context.heightPercent(0.3)),
                    Text(
                      developer.phoneNumber.isEmpty
                          ? 'Developer Super Admin'
                          : developer.phoneNumber,
                      style: TextStyle(
                        fontSize: context.getResponsiveSize(3.2),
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
                  developer.statusLabel.toUpperCase(),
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
          SizedBox(height: context.heightPercent(1.5)),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: context.getResponsiveSize(3),
              vertical: context.heightPercent(0.9),
            ),
            decoration: BoxDecoration(
              color: AppColors.warmBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.devices_rounded,
                  size: context.getResponsiveSize(4),
                  color: AppColors.primaryGold,
                ),
                SizedBox(width: context.getResponsiveSize(2)),
                Expanded(
                  child: Text(
                    '${controller.sessions.length} active '
                    '${controller.sessions.length == 1 ? 'session' : 'sessions'}',
                    style: TextStyle(
                      fontSize: context.getResponsiveSize(3.2),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                Text(
                  'Developer Super Admin',
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(2.8),
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (!isSelf) ...[
            SizedBox(height: context.heightPercent(1.5)),
            Obx(() {
              final isLoading = controller.isAccountStatusLoading;
              return GestureDetector(
                onTap: isLoading
                    ? null
                    : () => _toggleAccountStatus(context, developer),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    vertical: context.heightPercent(1.1),
                  ),
                  decoration: BoxDecoration(
                    color: isDisabled
                        ? AppColors.primaryGold
                        : AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDisabled
                          ? AppColors.primaryGold
                          : AppColors.danger,
                    ),
                  ),
                  child: isLoading
                      ? Center(
                          child: SizedBox(
                            width: context.getResponsiveSize(4.5),
                            height: context.getResponsiveSize(4.5),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: isDisabled
                                  ? Colors.white
                                  : AppColors.danger,
                            ),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isDisabled
                                  ? Icons.lock_open_rounded
                                  : Icons.block_rounded,
                              size: context.getResponsiveSize(4),
                              color: isDisabled
                                  ? Colors.white
                                  : AppColors.danger,
                            ),
                            SizedBox(width: context.getResponsiveSize(1.5)),
                            Text(
                              isDisabled
                                  ? 'Enable developer account'
                                  : 'Disable developer account',
                              style: TextStyle(
                                fontSize: context.getResponsiveSize(3.5),
                                fontWeight: FontWeight.w600,
                                color: isDisabled
                                    ? Colors.white
                                    : AppColors.danger,
                              ),
                            ),
                          ],
                        ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _sessionsHeader(BuildContext context) {
    return Row(
      children: [
        Text(
          'Active Sessions',
          style: TextStyle(
            fontSize: context.getResponsiveSize(4.4),
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const Spacer(),
        if (controller.sessions.isNotEmpty)
          TextButton.icon(
            onPressed: () => _confirmRevokeAll(context),
            icon: Icon(
              Icons.logout_rounded,
              size: context.getResponsiveSize(4),
              color: AppColors.danger,
            ),
            label: Text(
              'Log out all',
              style: TextStyle(
                fontSize: context.getResponsiveSize(3.2),
                fontWeight: FontWeight.w600,
                color: AppColors.danger,
              ),
            ),
          ),
      ],
    );
  }

  Widget _sessionCard(BuildContext context, DeveloperSessionModel session) {
    return Container(
      padding: EdgeInsets.all(context.getResponsiveSize(3.5)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: session.isCurrent
              ? AppColors.primaryGold.withValues(alpha: 0.45)
              : AppColors.cardBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: context.getResponsiveSize(10),
            height: context.getResponsiveSize(10),
            decoration: BoxDecoration(
              color: AppColors.warmBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              session.isBrowser
                  ? Icons.language_rounded
                  : Icons.phone_android_rounded,
              color: AppColors.primaryGold,
              size: context.getResponsiveSize(5),
            ),
          ),
          SizedBox(width: context.getResponsiveSize(2.5)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        session.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: context.getResponsiveSize(3.8),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    SizedBox(width: context.getResponsiveSize(1.5)),
                    _badge(
                      context,
                      session.channelLabel,
                      AppColors.primaryGold,
                    ),
                    if (session.isCurrent) ...[
                      SizedBox(width: context.getResponsiveSize(1)),
                      _badge(context, 'This device', AppColors.success),
                    ],
                  ],
                ),
                SizedBox(height: context.heightPercent(0.4)),
                Text(
                  session.platformLabel,
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(3),
                    color: AppColors.textMuted,
                  ),
                ),
                SizedBox(height: context.heightPercent(0.4)),
                if (session.ip != null && session.ip!.isNotEmpty)
                  _metaRow(context, Icons.public_rounded, 'IP', session.ip!),
                if (session.lastUsedAt != null)
                  _metaRow(
                    context,
                    Icons.access_time_rounded,
                    'Last active',
                    DateFormat(
                      'dd MMM yyyy, hh:mm a',
                    ).format(session.lastUsedAt!.toLocal()),
                  ),
              ],
            ),
          ),
          SizedBox(width: context.getResponsiveSize(1)),
          Obx(() {
            final isLoading =
                controller.actionState == CurrentAppState.LOADING &&
                controller.actioningId == session.id;
            return IconButton(
              onPressed: isLoading
                  ? null
                  : () => _confirmRevokeSession(context, session),
              icon: isLoading
                  ? SizedBox(
                      width: context.getResponsiveSize(4.5),
                      height: context.getResponsiveSize(4.5),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.danger,
                      ),
                    )
                  : Icon(
                      Icons.logout_rounded,
                      size: context.getResponsiveSize(5),
                      color: AppColors.danger,
                    ),
              tooltip: 'Log out device',
            );
          }),
        ],
      ),
    );
  }

  Widget _badge(BuildContext context, String label, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.getResponsiveSize(1.8),
        vertical: context.heightPercent(0.25),
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: context.getResponsiveSize(2.6),
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _metaRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: EdgeInsets.only(top: context.heightPercent(0.25)),
      child: Row(
        children: [
          Icon(
            icon,
            size: context.getResponsiveSize(3.2),
            color: AppColors.textMuted,
          ),
          SizedBox(width: context.getResponsiveSize(1.2)),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: context.getResponsiveSize(2.8),
              color: AppColors.textMuted,
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: context.getResponsiveSize(2.8),
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptySessionsCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: context.heightPercent(5),
        horizontal: context.getResponsiveSize(4),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Icon(
            Icons.devices_other_rounded,
            size: context.getResponsiveSize(12),
            color: AppColors.textMuted,
          ),
          SizedBox(height: context.heightPercent(1)),
          Text(
            'No active sessions',
            style: TextStyle(
              fontSize: context.getResponsiveSize(4),
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          SizedBox(height: context.heightPercent(0.4)),
          Text(
            'Active developer logins will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: context.getResponsiveSize(3),
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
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
            'Failed to load devices',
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
              controller.error,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: context.getResponsiveSize(3.2),
                color: AppColors.textMuted,
              ),
            ),
          ),
          SizedBox(height: context.heightPercent(2)),
          ElevatedButton(
            onPressed: controller.load,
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

  Future<void> _toggleAccountStatus(
    BuildContext context,
    DeveloperAccountModel developer,
  ) async {
    final isDisable = !developer.isDeactivated;
    final confirmed = await _confirm(
      context,
      title: isDisable
          ? 'Disable developer account'
          : 'Enable developer account',
      message: isDisable
          ? 'The developer account will be blocked from signing in.'
          : 'The developer account will be allowed to sign in again.',
      confirmLabel: isDisable ? 'Disable' : 'Enable',
      confirmColor: isDisable ? AppColors.danger : AppColors.primaryGold,
    );
    if (!confirmed) return;
    await controller.setStatus(isDisable ? 'DISABLE' : 'ENABLE');
  }

  Future<void> _confirmRevokeSession(
    BuildContext context,
    DeveloperSessionModel session,
  ) async {
    final confirmed = await _confirm(
      context,
      title: 'Log out device',
      message: session.isCurrent
          ? 'This is your current device. Logging it out will end this session.'
          : 'Log out "${session.displayName}" from the developer account?',
      confirmLabel: 'Log out',
      confirmColor: AppColors.danger,
    );
    if (!confirmed) return;
    await controller.revokeOne(session.id);
  }

  Future<void> _confirmRevokeAll(BuildContext context) async {
    final confirmed = await _confirm(
      context,
      title: 'Log out all devices',
      message:
          'Every active developer session will be revoked, '
          'including this device if it belongs to the developer account.',
      confirmLabel: 'Log out all',
      confirmColor: AppColors.danger,
    );
    if (!confirmed) return;
    await controller.revokeAll();
  }

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required Color confirmColor,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.colorPalette.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: TextStyle(
            fontSize: context.getResponsiveSize(4.5),
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        content: Text(
          message,
          style: TextStyle(
            fontSize: context.getResponsiveSize(3.6),
            color: context.colorPalette.textColor,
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
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: confirmColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              confirmLabel,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}
