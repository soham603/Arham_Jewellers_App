import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:ratnesh_gold_app/core/theme/app_colors.dart';
import 'package:ratnesh_gold_app/core/widgets/date_range_picker_sheet.dart';
import 'package:ratnesh_gold_app/core/widgets/search_bar_widget.dart';
import 'package:ratnesh_gold_app/core/widgets/status_border_card.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/activityLogModel.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/syncLogModel.dart';
import 'package:ratnesh_gold_app/presentation/controllers/admin/ActivityLogController.dart';
import 'package:ratnesh_gold_app/presentation/pages/admin/sync_log_viewer_page.dart';
import 'package:ratnesh_gold_app/utils/ContextExtensions.dart';
import 'package:ratnesh_gold_app/utils/Enums.dart';
import 'package:ratnesh_gold_app/utils/ToastUtil.dart';

const List<(String, String)> _activityCategories = [
  ('ALL', 'All'),
  ('AUTH', 'Authentication'),
  ('ACCESS', 'Access & People'),
  ('RATES', 'Gold Rate'),
  ('SYNC', 'Sync'),
  ('SECURITY', 'Security'),
];

const List<(String, String)> _activityStatuses = [
  ('ALL', 'All'),
  ('SUCCESS', 'Success'),
  ('FAILURE', 'Failed'),
  ('DENIED', 'Blocked'),
];

class ActivityLogsScreen extends StatefulWidget {
  const ActivityLogsScreen({super.key});

  @override
  State<ActivityLogsScreen> createState() => _ActivityLogsScreenState();
}

class _ActivityLogsScreenState extends State<ActivityLogsScreen> {
  late final ActivityLogController controller;
  final ScrollController _scroll = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<ActivityLogController>()
        ? Get.find<ActivityLogController>()
        : Get.put(ActivityLogController());
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
        controller.loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _searchController.dispose();
    if (Get.isRegistered<ActivityLogController>()) {
      Get.delete<ActivityLogController>();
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
          'Activity Logs',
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
                    '${controller.total} events',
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
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.getResponsiveSize(4),
              context.heightPercent(1),
              context.getResponsiveSize(4),
              0,
            ),
            child: Obx(
              () => SearchBarWidget(
                controller: _searchController,
                onChanged: controller.onSearchChanged,
                onClear: () {
                  _searchController.clear();
                  controller.clearSearch();
                },
                hintText: 'Search actions, people, ids...',
                outerBackgroundColor: Colors.transparent,
                onFilterTap: () => _openFilters(context),
                filterActiveCount: controller.filterActiveCount,
              ),
            ),
          ),
          _activeFilterChips(context),
          _subjectFilterBar(context),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return Obx(() {
      if (controller.isSyncView) return _syncPanel(context);

      final list = controller.items;

      if (controller.state == CurrentAppState.LOADING && list.isEmpty) {
        return _shimmerList(context);
      }

      if (controller.state == CurrentAppState.ERROR && list.isEmpty) {
        return _errorView(
          context,
          message: controller.error,
          onRetry: controller.refresh,
        );
      }

      if (list.isEmpty) return _emptyView(context);

      final entries = _buildTimeline(list);

      return RefreshIndicator(
        onRefresh: controller.refresh,
        color: AppColors.primaryGold,
        child: ListView.builder(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            context.getResponsiveSize(4),
            context.heightPercent(1),
            context.getResponsiveSize(4),
            context.heightPercent(3),
          ),
          itemCount: entries.length + 1,
          itemBuilder: (context, index) {
            if (index == entries.length) return _listFooter(context);
            final entry = entries[index];
            final header = entry.dayLabel;
            if (header != null) {
              return _dayHeader(context, header, first: index == 0);
            }
            final log = entry.log!;
            return Padding(
              padding: EdgeInsets.only(bottom: context.heightPercent(1)),
              child: _ActivityRow(
                key: ValueKey(log.id),
                log: log,
                onTap: () => _showDetail(context, log),
              ),
            );
          },
        ),
      );
    });
  }

  Widget _activeFilterChips(BuildContext context) {
    return Obx(() {
      final chips = <Widget>[];

      if (controller.isSyncView) {
        chips.add(
          _activeFilterChip(
            context,
            label: 'Sync logs',
            icon: Icons.sync_rounded,
            onRemove: () => controller.setCategory('ALL'),
          ),
        );
      } else {
        if (controller.rangePreset != ActivityRangePreset.all) {
          chips.add(
            _activeFilterChip(
              context,
              label: controller.rangeDisplayLabel,
              icon: Icons.event_rounded,
              onRemove: () => controller.setRange(ActivityRangePreset.all),
            ),
          );
        }

        if (controller.activeCategory != 'ALL') {
          final visual = _categoryVisual(controller.activeCategory);
          chips.add(
            _activeFilterChip(
              context,
              label: _categoryLabel(controller.activeCategory),
              icon: visual.icon,
              onRemove: () => controller.setCategory('ALL'),
            ),
          );
        }

        if (controller.activeStatus != 'ALL') {
          final info = _activityStatusInfo(controller.activeStatus);
          chips.add(
            _activeFilterChip(
              context,
              label: info.label,
              icon: Icons.flag_rounded,
              accent: info.color,
              background: info.bgColor,
              onRemove: () => controller.setStatus('ALL'),
            ),
          );
        }
      }

      if (chips.isEmpty) return const SizedBox.shrink();

      return Padding(
        padding: EdgeInsets.fromLTRB(
          context.getResponsiveSize(4),
          context.heightPercent(0.8),
          context.getResponsiveSize(4),
          0,
        ),
        child: Wrap(
          spacing: context.getResponsiveSize(2),
          runSpacing: context.heightPercent(0.6),
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ...chips,
            if (chips.length > 1)
              GestureDetector(
                onTap: () {
                  _searchController.clear();
                  controller.clearFilters();
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.getResponsiveSize(1),
                    vertical: context.heightPercent(0.5),
                  ),
                  child: Text(
                    'Clear all',
                    style: TextStyle(
                      fontSize: context.getResponsiveSize(3),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _activeFilterChip(
    BuildContext context, {
    required String label,
    required IconData icon,
    required VoidCallback onRemove,
    Color? accent,
    Color? background,
  }) {
    final color = accent ?? AppColors.primaryGoldDark;

    return Container(
      constraints: BoxConstraints(maxWidth: context.widthPercent(64)),
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      decoration: BoxDecoration(
        color: background ?? AppColors.primaryGold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: context.getResponsiveSize(3.2), color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: context.getResponsiveSize(3),
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 2),
          GestureDetector(
            onTap: onRemove,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Icon(
                Icons.close_rounded,
                size: context.getResponsiveSize(3.4),
                color: color.withValues(alpha: 0.75),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _categoryLabel(String value) {
    for (final entry in _activityCategories) {
      if (entry.$1 == value) return entry.$2;
    }
    return value;
  }

  Future<void> _openFilters(BuildContext context) async {
    final result = await showModalBottomSheet<_ActivityFilterResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ActivityFilterSheet(
        category: controller.activeCategory,
        status: controller.activeStatus,
        range: controller.rangePreset,
        start: controller.rangeStart,
        end: controller.rangeEnd,
        rangeLabel: controller.rangeDisplayLabel,
        total: controller.total,
        countsByCategory: Map<String, int>.from(controller.countsByCategory),
        countsByStatus: Map<String, int>.from(controller.countsByStatus),
      ),
    );

    if (result == null) return;

    controller.applyFilters(
      category: result.category,
      status: result.status,
      range: result.range,
      start: result.start,
      end: result.end,
    );
  }

  Widget _subjectFilterBar(BuildContext context) {
    return Obx(() {
      if (controller.subjectId.isEmpty) return const SizedBox.shrink();
      final label = controller.subjectName.isNotEmpty
          ? controller.subjectName
          : 'Selected user';
      return Padding(
        padding: EdgeInsets.fromLTRB(
          context.getResponsiveSize(4),
          context.heightPercent(0.8),
          context.getResponsiveSize(4),
          0,
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.getResponsiveSize(2.5),
                  vertical: context.heightPercent(0.6),
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primaryGold.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.person_search_rounded,
                      size: context.getResponsiveSize(3.6),
                      color: AppColors.primaryGold,
                    ),
                    SizedBox(width: context.getResponsiveSize(1.5)),
                    Expanded(
                      child: Text(
                        'Events for $label',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: context.getResponsiveSize(3),
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryGoldDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            GestureDetector(
              onTap: controller.clearSubject,
              child: Padding(
                padding: EdgeInsets.only(left: context.getResponsiveSize(2)),
                child: Icon(
                  Icons.close_rounded,
                  size: context.getResponsiveSize(4.5),
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  List<_TimelineEntry> _buildTimeline(List<ActivityLogModel> logs) {
    final entries = <_TimelineEntry>[];
    String? lastKey;

    for (final log in logs) {
      final ist = log.occurredAtIst;
      final key = DateFormat('yyyy-MM-dd').format(ist);
      if (key != lastKey) {
        lastKey = key;
        entries.add(_TimelineEntry.section(_dayLabel(ist)));
      }
      entries.add(_TimelineEntry.row(log));
    }

    return entries;
  }

  Widget _dayHeader(BuildContext context, String label, {required bool first}) {
    return Padding(
      padding: EdgeInsets.only(
        top: first ? 0 : context.heightPercent(1.5),
        bottom: context.heightPercent(0.8),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: context.getResponsiveSize(3.3),
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
              letterSpacing: 0.6,
            ),
          ),
          SizedBox(width: context.getResponsiveSize(2)),
          Expanded(child: Divider(color: AppColors.divider, height: 1)),
        ],
      ),
    );
  }

  Widget _listFooter(BuildContext context) {
    return Obx(() {
      if (controller.state == CurrentAppState.LOADING &&
          controller.items.isNotEmpty) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: context.heightPercent(2)),
          child: Center(
            child: SizedBox(
              width: context.getResponsiveSize(6),
              height: context.getResponsiveSize(6),
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryGold,
              ),
            ),
          ),
        );
      }
      if (!controller.hasMore) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: context.heightPercent(2)),
          child: Center(
            child: Text(
              'All events loaded',
              style: TextStyle(
                fontSize: context.getResponsiveSize(3.1),
                color: AppColors.textMuted,
              ),
            ),
          ),
        );
      }
      return const SizedBox.shrink();
    });
  }

  Widget _shimmerList(BuildContext context) {
    return ListView.separated(
      padding: EdgeInsets.all(context.getResponsiveSize(4)),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 6,
      separatorBuilder: (_, _) => SizedBox(height: context.heightPercent(1)),
      itemBuilder: (_, _) => Container(
        height: context.heightPercent(9),
        decoration: BoxDecoration(
          color: AppColors.warmShimmerBase,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: EdgeInsets.all(context.getResponsiveSize(3.5)),
        child: Row(
          children: [
            Container(
              width: context.getResponsiveSize(9),
              height: context.getResponsiveSize(9),
              decoration: const BoxDecoration(
                color: AppColors.warmShimmerHighlight,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: context.getResponsiveSize(3)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: context.getResponsiveSize(45),
                    height: context.heightPercent(1.3),
                    decoration: BoxDecoration(
                      color: AppColors.warmShimmerHighlight,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  SizedBox(height: context.heightPercent(0.7)),
                  Container(
                    width: context.getResponsiveSize(28),
                    height: context.heightPercent(1.1),
                    decoration: BoxDecoration(
                      color: AppColors.warmShimmerHighlight,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorView(
    BuildContext context, {
    required String message,
    required Future<void> Function() onRetry,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(context.getResponsiveSize(4)),
      children: [
        SizedBox(height: context.heightPercent(8)),
        Container(
          padding: EdgeInsets.all(context.getResponsiveSize(5)),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
          ),
          child: Column(
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: context.getResponsiveSize(11),
                color: AppColors.danger,
              ),
              SizedBox(height: context.heightPercent(1.5)),
              Text(
                "Couldn't load this view",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.getResponsiveSize(4.2),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              SizedBox(height: context.heightPercent(0.6)),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.getResponsiveSize(3.1),
                  color: AppColors.textMuted,
                ),
              ),
              SizedBox(height: context.heightPercent(2)),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGold,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _emptyView(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(context.getResponsiveSize(4)),
      children: [
        SizedBox(height: context.heightPercent(12)),
        Icon(
          Icons.receipt_long_rounded,
          size: context.getResponsiveSize(16),
          color: AppColors.placeholderIcon,
        ),
        SizedBox(height: context.heightPercent(1.5)),
        Text(
          'No events match these filters',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: context.getResponsiveSize(4.3),
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        SizedBox(height: context.heightPercent(1)),
        Center(
          child: TextButton.icon(
            onPressed: () {
              _searchController.clear();
              controller.clearFilters();
            },
            icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
            label: const Text('Clear filters'),
            style: TextButton.styleFrom(foregroundColor: AppColors.primaryGold),
          ),
        ),
      ],
    );
  }

  Widget _syncPanel(BuildContext context) {
    final state = controller.syncListState;
    final files = controller.syncFiles;

    if (state == CurrentAppState.LOADING && files.isEmpty) {
      return _shimmerList(context);
    }

    if (state == CurrentAppState.ERROR && files.isEmpty) {
      return _errorView(
        context,
        message: controller.syncError,
        onRetry: controller.loadSyncLogs,
      );
    }

    return RefreshIndicator(
      onRefresh: controller.loadSyncLogs,
      color: AppColors.primaryGold,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          context.getResponsiveSize(4),
          context.heightPercent(1.5),
          context.getResponsiveSize(4),
          context.heightPercent(3),
        ),
        children: [
          _watermarkCard(context),
          SizedBox(height: context.heightPercent(1.5)),
          _syncDateBar(context),
          SizedBox(height: context.heightPercent(1.5)),
          if (files.isEmpty)
            Container(
              padding: EdgeInsets.symmetric(
                vertical: context.heightPercent(6),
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
                    Icons.folder_off_rounded,
                    size: context.getResponsiveSize(12),
                    color: AppColors.placeholderIcon,
                  ),
                  SizedBox(height: context.heightPercent(1.2)),
                  Text(
                    'No sync runs for this date',
                    style: TextStyle(
                      fontSize: context.getResponsiveSize(3.8),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            )
          else
            ...files.map(
              (file) => Padding(
                padding: EdgeInsets.only(bottom: context.heightPercent(1)),
                child: _SyncRunCard(
                  file: file,
                  onTap: () => Get.to(() => SyncLogViewerPage(file: file)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _watermarkCard(BuildContext context) {
    final watermark = controller.syncWatermark;

    return Container(
      padding: EdgeInsets.all(context.getResponsiveSize(4)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.timeline_rounded,
                size: context.getResponsiveSize(4.4),
                color: AppColors.primaryGold,
              ),
              SizedBox(width: context.getResponsiveSize(1.5)),
              Text(
                'Sync watermark',
                style: TextStyle(
                  fontSize: context.getResponsiveSize(3.8),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          SizedBox(height: context.heightPercent(1.2)),
          if (watermark == null)
            Text(
              'No sync state recorded',
              style: TextStyle(
                fontSize: context.getResponsiveSize(3.1),
                color: AppColors.textMuted,
              ),
            )
          else ...[
            _watermarkRow(
              context,
              'Products synced',
              _formatIstDateTime(watermark.lastSyncDate),
            ),
            _watermarkRow(
              context,
              'Deletions synced',
              _formatIstDateTime(watermark.lastDeleteSyncDate),
            ),
            _watermarkRow(context, 'Status', watermark.status ?? '—'),
            _watermarkRow(
              context,
              'Updated',
              _formatIstDateTime(watermark.updatedAt),
            ),
          ],
        ],
      ),
    );
  }

  Widget _watermarkRow(BuildContext context, String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.heightPercent(0.6)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: context.getResponsiveSize(26),
            child: Text(
              label,
              style: TextStyle(
                fontSize: context.getResponsiveSize(3),
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: context.getResponsiveSize(3),
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _syncDateBar(BuildContext context) {
    return Obx(() {
      final date = controller.syncDate;
      return Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _pickSyncDate(context),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.getResponsiveSize(3),
                  vertical: context.heightPercent(1),
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: context.getResponsiveSize(3.8),
                      color: AppColors.primaryGold,
                    ),
                    SizedBox(width: context.getResponsiveSize(2)),
                    Expanded(
                      child: Text(
                        date ?? 'Latest runs',
                        style: TextStyle(
                          fontSize: context.getResponsiveSize(3.2),
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_drop_down_rounded,
                      size: context.getResponsiveSize(4.6),
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (date != null)
            GestureDetector(
              onTap: () => controller.selectSyncDate(null),
              child: Padding(
                padding: EdgeInsets.only(left: context.getResponsiveSize(2)),
                child: Container(
                  padding: EdgeInsets.all(context.getResponsiveSize(2)),
                  decoration: BoxDecoration(
                    color: AppColors.tileBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    size: context.getResponsiveSize(4),
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }

  Future<void> _pickSyncDate(BuildContext context) async {
    final current = controller.syncDate;
    final parsed = current == null ? null : DateTime.tryParse(current);
    final picked = await showDatePicker(
      context: context,
      initialDate: parsed ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primaryGold,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: AppColors.textDark,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      await controller.selectSyncDate(picked);
    }
  }

  Future<void> _showDetail(BuildContext context, ActivityLogModel log) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: 0.7,
        child: _ActivityDetailSheet(
          log: log,
          onSeeAll: () {
            Navigator.of(sheetContext).pop();
            _searchController.clear();
            controller.selectSubject(
              log.subjectId ?? log.actorId,
              log.subjectPartyLabel ??
                  log.subjectName ??
                  log.partyLabel ??
                  log.displayActorName,
            );
          },
        ),
      ),
    );
  }
}

class _TimelineEntry {
  final String? dayLabel;
  final ActivityLogModel? log;

  const _TimelineEntry.section(this.dayLabel) : log = null;
  const _TimelineEntry.row(this.log) : dayLabel = null;
}

class _ActivityRow extends StatelessWidget {
  final ActivityLogModel log;
  final VoidCallback onTap;

  const _ActivityRow({super.key, required this.log, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final statusInfo = _activityStatusInfo(log.status);
    final reason = log.displayReason;
    final phone = _maskPhone(log.actorPhone);
    final summary = log.summary.trim().isEmpty
        ? log.displayAction
        : log.summary.trim();
    final time = DateFormat('hh:mm a').format(log.occurredAtIst);
    final meta = [?phone, _channelLabel(log.channel)].join('  ·  ');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: EdgeInsets.all(context.getResponsiveSize(3.4)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log.displayIdentityName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: context.getResponsiveSize(2.7),
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                          color: AppColors.textMuted,
                        ),
                      ),
                      SizedBox(height: context.heightPercent(0.2)),
                      Text(
                        summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: context.getResponsiveSize(3.5),
                          color: AppColors.textDark,
                          height: 1.35,
                        ),
                      ),
                      if (reason != null) ...[
                        SizedBox(height: context.heightPercent(0.4)),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: context.getResponsiveSize(3.2),
                              color: AppColors.danger,
                            ),
                            SizedBox(width: context.getResponsiveSize(1)),
                            Expanded(
                              child: Text(
                                reason,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: context.getResponsiveSize(2.9),
                                  color: AppColors.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      SizedBox(height: context.heightPercent(0.5)),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: context.getResponsiveSize(2.8),
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: context.getResponsiveSize(2)),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StatusBadge(
                      label: statusInfo.label,
                      color: statusInfo.color,
                      bgColor: statusInfo.bgColor,
                    ),
                    SizedBox(height: context.heightPercent(0.6)),
                    Text(
                      time,
                      style: TextStyle(
                        fontSize: context.getResponsiveSize(2.7),
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SyncRunCard extends StatelessWidget {
  final SyncLogFile file;
  final VoidCallback onTap;

  const _SyncRunCard({required this.file, required this.onTap});

  static const List<(String, String)> _summaryKeys = [
    ('created', 'Created'),
    ('updated', 'Updated'),
    ('deletedTags', 'Deleted tags'),
    ('imageQueued', 'Images queued'),
    ('imageSuccess', 'Images ok'),
    ('imageFailed', 'Images failed'),
    ('duration', 'Duration'),
  ];

  @override
  Widget build(BuildContext context) {
    final statusInfo = _syncStatusInfo(file);
    final values = _summaryKeys
        .where((entry) => file.summaryValue(entry.$1) != null)
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: EdgeInsets.all(context.getResponsiveSize(3.6)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.description_rounded,
                      size: context.getResponsiveSize(4.4),
                      color: AppColors.primaryGold,
                    ),
                    SizedBox(width: context.getResponsiveSize(1.8)),
                    Expanded(
                      child: Text(
                        file.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: context.getResponsiveSize(3.4),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    SizedBox(width: context.getResponsiveSize(1.5)),
                    StatusBadge(
                      label: statusInfo.label,
                      color: statusInfo.color,
                      bgColor: statusInfo.bgColor,
                    ),
                  ],
                ),
                SizedBox(height: context.heightPercent(0.7)),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: context.getResponsiveSize(3),
                      color: AppColors.textMuted,
                    ),
                    SizedBox(width: context.getResponsiveSize(1)),
                    Text(
                      _formatIstDateTime(file.startedAt ?? file.modifiedAt),
                      style: TextStyle(
                        fontSize: context.getResponsiveSize(2.8),
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      '  ·  ',
                      style: TextStyle(
                        fontSize: context.getResponsiveSize(2.8),
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      file.displaySize,
                      style: TextStyle(
                        fontSize: context.getResponsiveSize(2.8),
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                if (values.isNotEmpty) ...[
                  SizedBox(height: context.heightPercent(1)),
                  Wrap(
                    spacing: context.getResponsiveSize(1.5),
                    runSpacing: context.heightPercent(0.6),
                    children: values.map((entry) {
                      return Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.getResponsiveSize(2),
                          vertical: context.heightPercent(0.4),
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warmBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${entry.$2} ${file.summaryValue(entry.$1)}',
                          style: TextStyle(
                            fontSize: context.getResponsiveSize(2.7),
                            fontWeight: FontWeight.w600,
                            color: AppColors.espressoMuted,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityDetailSheet extends StatelessWidget {
  final ActivityLogModel log;
  final VoidCallback onSeeAll;

  const _ActivityDetailSheet({required this.log, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final visual = _categoryVisual(log.category);
    final statusInfo = _activityStatusInfo(log.status);
    final hasSubject =
        log.subjectId != null ||
        log.subjectName != null ||
        log.subjectPhone != null;
    final subjectIsActor =
        log.subjectId != null && log.subjectId == log.actorId;
    final reason = log.displayReason;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.pageBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Center(
            child: Container(
              margin: EdgeInsets.only(top: context.heightPercent(1.2)),
              width: context.getResponsiveSize(12),
              height: context.getResponsiveSize(1),
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.getResponsiveSize(4),
              context.heightPercent(1.5),
              context.getResponsiveSize(4),
              context.heightPercent(1),
            ),
            child: Row(
              children: [
                Container(
                  width: context.getResponsiveSize(10),
                  height: context.getResponsiveSize(10),
                  decoration: BoxDecoration(
                    color: visual.color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    visual.icon,
                    size: context.getResponsiveSize(5),
                    color: visual.color,
                  ),
                ),
                SizedBox(width: context.getResponsiveSize(2.5)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log.displayAction,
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
                        '${_formatIstDateTime(log.occurredAt)} · ${_channelLabel(log.channel)}',
                        style: TextStyle(
                          fontSize: context.getResponsiveSize(2.9),
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(
                  label: statusInfo.label,
                  color: statusInfo.color,
                  bgColor: statusInfo.bgColor,
                ),
                SizedBox(width: context.getResponsiveSize(1)),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Icon(
                    Icons.close_rounded,
                    size: context.getResponsiveSize(5),
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                context.getResponsiveSize(4),
                context.heightPercent(1.5),
                context.getResponsiveSize(4),
                context.heightPercent(3),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    log.summary.trim().isEmpty
                        ? log.displayAction
                        : log.summary,
                    style: TextStyle(
                      fontSize: context.getResponsiveSize(3.5),
                      height: 1.4,
                      color: AppColors.textDark,
                    ),
                  ),
                  SizedBox(height: context.heightPercent(1.8)),
                  _sectionLabel(context, 'Actor'),
                  if (log.partyLabel != null)
                    _detailRow(context, 'Party name', log.partyLabel!),
                  _detailRow(context, 'Name', log.displayActorName),
                  _detailRow(context, 'Phone', log.actorPhone ?? '—'),
                  _detailRow(
                    context,
                    'Role',
                    log.actorRole.isEmpty ? '—' : log.actorRole,
                  ),
                  if (hasSubject && !subjectIsActor) ...[
                    SizedBox(height: context.heightPercent(1.8)),
                    _sectionLabel(context, 'Subject'),
                    if (log.subjectPartyLabel != null)
                      _detailRow(context, 'Party name', log.subjectPartyLabel!),
                    _detailRow(context, 'Name', _subjectLabel(log)),
                  ],
                  if (reason != null) ...[
                    SizedBox(height: context.heightPercent(0.8)),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(context.getResponsiveSize(3)),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Reason: $reason',
                        style: TextStyle(
                          fontSize: context.getResponsiveSize(3),
                          fontWeight: FontWeight.w600,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                  if (log.changes.isNotEmpty) ...[
                    SizedBox(height: context.heightPercent(1.8)),
                    _sectionLabel(context, 'Changes'),
                    ...log.changes.map((change) => _changeRow(context, change)),
                  ],
                  _technicalDetails(context),
                  SizedBox(height: context.heightPercent(2)),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: log.filterUserId.isEmpty ? null : onSeeAll,
                      icon: const Icon(Icons.person_search_rounded, size: 18),
                      label: const Text('See all events for this user'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGold,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.tileBg,
                        disabledForegroundColor: AppColors.textMuted,
                        padding: EdgeInsets.symmetric(
                          vertical: context.heightPercent(1.4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _technicalDetails(BuildContext context) {
    final metadata = _extraMetadata(log);
    return Padding(
      padding: EdgeInsets.only(top: context.heightPercent(1.2)),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsets.only(bottom: context.heightPercent(0.6)),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          shape: const Border(),
          collapsedShape: const Border(),
          iconColor: AppColors.textMuted,
          collapsedIconColor: AppColors.textMuted,
          title: Text(
            'TECHNICAL DETAILS',
            style: TextStyle(
              fontSize: context.getResponsiveSize(2.7),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.textMuted,
            ),
          ),
          children: [
            _detailRow(context, 'Channel', _channelLabel(log.channel)),
            _detailRow(context, 'IP address', log.ip ?? '—'),
            _detailRow(
              context,
              'Request ID',
              log.requestId ?? '—',
              copyValue: log.requestId,
            ),
            _detailRow(
              context,
              'Actor ID',
              log.actorId ?? '—',
              copyValue: log.actorId,
            ),
            if (log.subjectId != null)
              _detailRow(
                context,
                'Subject ID',
                log.subjectId!,
                copyValue: log.subjectId,
              ),
            if (log.userAgent != null && log.userAgent!.trim().isNotEmpty)
              _detailRow(context, 'User agent', log.userAgent!),
            ...metadata.entries.map(
              (entry) => _detailRow(
                context,
                _humanize(entry.key),
                _displayValue(entry.value.toString()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String label) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.heightPercent(0.6)),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: context.getResponsiveSize(2.7),
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: AppColors.textMuted,
        ),
      ),
    );
  }

  Widget _detailRow(
    BuildContext context,
    String label,
    String value, {
    String? copyValue,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.heightPercent(0.5)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: context.getResponsiveSize(28),
            child: Text(
              label,
              style: TextStyle(
                fontSize: context.getResponsiveSize(3),
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: context.getResponsiveSize(3),
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
          if (copyValue != null && copyValue.isNotEmpty)
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: copyValue));
                ToastUtils.showSuccess('Copied');
              },
              child: Padding(
                padding: EdgeInsets.only(left: context.getResponsiveSize(1.5)),
                child: Icon(
                  Icons.copy_rounded,
                  size: context.getResponsiveSize(3.4),
                  color: AppColors.primaryGold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _changeRow(BuildContext context, ActivityLogChange change) {
    return Container(
      margin: EdgeInsets.only(bottom: context.heightPercent(0.8)),
      padding: EdgeInsets.all(context.getResponsiveSize(3)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _humanize(change.field),
            style: TextStyle(
              fontSize: context.getResponsiveSize(2.9),
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
          SizedBox(height: context.heightPercent(0.5)),
          Row(
            children: [
              Expanded(
                child: Text(
                  _displayValue(change.from),
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(3),
                    color: AppColors.textMuted,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.getResponsiveSize(1.5),
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: context.getResponsiveSize(3.4),
                  color: AppColors.primaryGold,
                ),
              ),
              Expanded(
                child: Text(
                  _displayValue(change.to),
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(3),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _subjectLabel(ActivityLogModel log) {
    final name = log.subjectName?.trim() ?? '';
    final phone = log.subjectPhone?.trim() ?? '';
    if (name.isNotEmpty && phone.isNotEmpty) return '$name · $phone';
    if (name.isNotEmpty) return name;
    if (phone.isNotEmpty) return phone;
    return log.subjectId ?? '—';
  }

  Map<String, dynamic> _extraMetadata(ActivityLogModel log) {
    final metadata = log.metadata;
    if (metadata == null) return const {};
    return {
      for (final entry in metadata.entries)
        if (entry.key != 'reason' && entry.value != null)
          entry.key: entry.value,
    };
  }
}

({IconData icon, Color color}) _categoryVisual(String category) {
  switch (category.toUpperCase()) {
    case 'AUTH':
      return (icon: Icons.login_rounded, color: const Color(0xFF3B82F6));
    case 'ACCESS':
      return (
        icon: Icons.person_add_alt_1_rounded,
        color: const Color(0xFF8B5CF6),
      );
    case 'RATES':
      return (icon: Icons.trending_up_rounded, color: AppColors.primaryGold);
    case 'SECURITY':
      return (icon: Icons.shield_rounded, color: AppColors.danger);
    default:
      return (icon: Icons.receipt_long_rounded, color: AppColors.textMuted);
  }
}

StatusInfo _activityStatusInfo(String status) {
  switch (status.toUpperCase()) {
    case 'SUCCESS':
      return const StatusInfo(
        label: 'Success',
        color: AppColors.success,
        bgColor: Color(0xFFE6F7EE),
      );
    case 'FAILURE':
      return const StatusInfo(
        label: 'Failed',
        color: Color(0xFFDC2626),
        bgColor: Color(0xFFFEE2E2),
      );
    case 'DENIED':
      return const StatusInfo(
        label: 'Blocked',
        color: Color(0xFFB45309),
        bgColor: Color(0xFFFFF4E0),
      );
    default:
      return getStatusInfo(status);
  }
}

StatusInfo _syncStatusInfo(SyncLogFile file) {
  if (file.isFailure) {
    return StatusInfo(
      label: file.displayStatus,
      color: const Color(0xFFDC2626),
      bgColor: const Color(0xFFFEE2E2),
    );
  }
  if (file.displayStatus == 'Success') {
    return const StatusInfo(
      label: 'Success',
      color: AppColors.success,
      bgColor: Color(0xFFE6F7EE),
    );
  }
  if (file.displayStatus == 'Running') {
    return const StatusInfo(
      label: 'Running',
      color: Color(0xFFB45309),
      bgColor: Color(0xFFFFF4E0),
    );
  }
  return getStatusInfo(file.displayStatus);
}

String _channelLabel(String channel) {
  switch (channel.toUpperCase()) {
    case 'APP':
      return 'App';
    case 'WEB':
      return 'Web';
    case 'ADMIN_WEB':
      return 'Admin web';
    case 'SYSTEM':
      return 'System';
    default:
      return channel.isEmpty ? 'Unknown' : channel;
  }
}

String _dayLabel(DateTime ist) {
  final now = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(ist.year, ist.month, ist.day);
  final difference = today.difference(day).inDays;
  if (difference == 0) return 'Today';
  if (difference == 1) return 'Yesterday';
  return DateFormat('d MMM').format(day);
}

String _formatIstDateTime(DateTime? value) {
  if (value == null) return '—';
  final ist = value.toUtc().add(const Duration(hours: 5, minutes: 30));
  return DateFormat('d MMM yyyy, hh:mm a').format(ist);
}

String? _maskPhone(String? value) {
  final phone = value?.trim();
  if (phone == null || phone.isEmpty) return null;
  if (phone.length < 7) return '••••';
  if (phone.length <= 8) {
    return '${phone.substring(0, 2)}•••${phone.substring(phone.length - 2)}';
  }
  return '${phone.substring(0, 5)}•••${phone.substring(phone.length - 4)}';
}

final RegExp _isoDatePattern = RegExp(
  r'^\d{4}-\d{2}-\d{2}([T ]\d{2}:\d{2}(:\d{2}(\.\d+)?)?(Z|[+-]\d{2}:?\d{2})?)?$',
);

String _displayValue(String? raw) {
  final text = raw?.trim() ?? '';
  if (text.isEmpty || text.toLowerCase() == 'null') return '—';
  if (!_isoDatePattern.hasMatch(text)) return text;
  final parsed = DateTime.tryParse(text);
  if (parsed == null) return text;
  final ist = parsed.toUtc().add(const Duration(hours: 5, minutes: 30));
  return DateFormat('d MMM yyyy').format(ist);
}

String _humanize(String value) {
  final spaced = value
      .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'),
        (match) => '${match[1]} ${match[2]}',
      )
      .replaceAll('_', ' ')
      .trim();
  if (spaced.isEmpty) return value;
  return spaced
      .split(' ')
      .where((word) => word.isNotEmpty)
      .map((word) => word[0].toUpperCase() + word.substring(1))
      .join(' ');
}

class _ActivityFilterResult {
  final String category;
  final String status;
  final ActivityRangePreset range;
  final DateTime? start;
  final DateTime? end;

  const _ActivityFilterResult({
    required this.category,
    required this.status,
    required this.range,
    this.start,
    this.end,
  });
}

class _ActivityFilterSheet extends StatefulWidget {
  final String category;
  final String status;
  final ActivityRangePreset range;
  final DateTime? start;
  final DateTime? end;
  final String rangeLabel;
  final int total;
  final Map<String, int> countsByCategory;
  final Map<String, int> countsByStatus;

  const _ActivityFilterSheet({
    required this.category,
    required this.status,
    required this.range,
    required this.rangeLabel,
    required this.total,
    required this.countsByCategory,
    required this.countsByStatus,
    this.start,
    this.end,
  });

  @override
  State<_ActivityFilterSheet> createState() => _ActivityFilterSheetState();
}

class _ActivityFilterSheetState extends State<_ActivityFilterSheet> {
  static const List<(ActivityRangePreset, String, IconData)> _presets = [
    (ActivityRangePreset.all, 'All time', Icons.all_inclusive_rounded),
    (ActivityRangePreset.today, 'Today', Icons.today_rounded),
    (ActivityRangePreset.last7Days, '7 days', Icons.date_range_rounded),
    (ActivityRangePreset.last30Days, '30 days', Icons.calendar_month_rounded),
  ];

  late String _category;
  late String _status;
  late ActivityRangePreset _range;
  late String _rangeLabel;
  DateTime? _start;
  DateTime? _end;

  @override
  void initState() {
    super.initState();
    _category = widget.category;
    _status = widget.status;
    _range = widget.range;
    _rangeLabel = widget.rangeLabel;
    _start = widget.start;
    _end = widget.end;
  }

  bool get _isSync => _category == 'SYNC';

  String get _customLabel =>
      _range == ActivityRangePreset.custom && _rangeLabel.isNotEmpty
      ? _rangeLabel
      : 'Custom';

  Future<void> _selectRange(ActivityRangePreset preset) async {
    if (preset == ActivityRangePreset.custom) {
      final result = await DateRangePickerSheet.show(
        context,
        initialStartDate: _start,
        initialEndDate: _end,
      );
      if (result == null || !mounted) return;
      setState(() {
        _range = ActivityRangePreset.custom;
        _start = result.startDate;
        _end = result.endDate;
        _rangeLabel = result.label;
      });
      return;
    }

    setState(() {
      _range = preset;
      _start = null;
      _end = null;
      _rangeLabel = '';
    });
  }

  void _selectCategory(String value) {
    setState(() {
      _category = value;
      if (value == 'SYNC') {
        _status = 'ALL';
        _range = ActivityRangePreset.all;
        _start = null;
        _end = null;
        _rangeLabel = '';
      }
    });
  }

  void _reset() {
    Navigator.of(context).pop(
      const _ActivityFilterResult(
        category: 'ALL',
        status: 'ALL',
        range: ActivityRangePreset.all,
      ),
    );
  }

  void _apply() {
    final isSync = _isSync;
    Navigator.of(context).pop(
      _ActivityFilterResult(
        category: _category,
        status: isSync ? 'ALL' : _status,
        range: isSync ? ActivityRangePreset.all : _range,
        start: isSync ? null : _start,
        end: isSync ? null : _end,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.getResponsiveSize(5)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHandle(context),
          _buildHeader(context),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isSync) _buildSyncNote(context),
                  _buildTimeSection(context),
                  _buildCategorySection(context),
                  _buildStatusSection(context),
                  SizedBox(height: context.heightPercent(1)),
                ],
              ),
            ),
          ),
          _buildFooter(context),
        ],
      ),
    );
  }

  Widget _buildHandle(BuildContext context) {
    return Center(
      child: Container(
        margin: EdgeInsets.only(top: context.heightPercent(1.2)),
        width: context.getResponsiveSize(10),
        height: context.getResponsiveSize(1),
        decoration: BoxDecoration(
          color: AppColors.divider,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.getResponsiveSize(4),
        context.heightPercent(1.5),
        context.getResponsiveSize(4),
        0,
      ),
      child: Row(
        children: [
          Icon(
            Icons.tune_rounded,
            color: AppColors.primaryGold,
            size: context.getResponsiveSize(4.8),
          ),
          SizedBox(width: context.getResponsiveSize(2)),
          Expanded(
            child: Text(
              'Filter activity',
              style: TextStyle(
                fontSize: context.getResponsiveSize(4.2),
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Padding(
              padding: EdgeInsets.all(context.getResponsiveSize(1)),
              child: Icon(
                Icons.close_rounded,
                size: context.getResponsiveSize(4.6),
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncNote(BuildContext context) {
    return Container(
      margin: EdgeInsets.fromLTRB(
        context.getResponsiveSize(4),
        context.heightPercent(1.2),
        context.getResponsiveSize(4),
        0,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: context.getResponsiveSize(3),
        vertical: context.heightPercent(0.8),
      ),
      decoration: BoxDecoration(
        color: AppColors.tileBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: context.getResponsiveSize(3.6),
            color: AppColors.textMuted,
          ),
          SizedBox(width: context.getResponsiveSize(1.5)),
          Expanded(
            child: Text(
              'Sync logs have their own date picker, so time and status do not apply.',
              style: TextStyle(
                fontSize: context.getResponsiveSize(2.9),
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeSection(BuildContext context) {
    return _section(
      context,
      title: 'Time',
      child: _dimmed(
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final preset in _presets)
                _choiceChip(
                  context,
                  label: preset.$2,
                  icon: preset.$3,
                  active: _range == preset.$1,
                  onTap: () => _selectRange(preset.$1),
                ),
              _choiceChip(
                context,
                label: _customLabel,
                icon: Icons.edit_calendar_rounded,
                active: _range == ActivityRangePreset.custom,
                onTap: () => _selectRange(ActivityRangePreset.custom),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategorySection(BuildContext context) {
    return _section(
      context,
      title: 'Category',
      child: Wrap(
        children: _activityCategories.map((entry) {
          final value = entry.$1;
          final active = _category == value;
          final count = value == 'ALL'
              ? _totalCount()
              : (widget.countsByCategory[value] ?? 0);

          return GestureDetector(
            onTap: () => _selectCategory(value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.only(
                right: context.getResponsiveSize(2),
                bottom: context.getResponsiveSize(2),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: context.getResponsiveSize(3),
                vertical: context.heightPercent(0.8),
              ),
              decoration: BoxDecoration(
                color: active ? AppColors.textDark : AppColors.tileBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: active ? AppColors.textDark : AppColors.divider,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    entry.$2,
                    style: TextStyle(
                      fontSize: context.getResponsiveSize(3),
                      fontWeight: FontWeight.w600,
                      color: active ? Colors.white : AppColors.textDark,
                    ),
                  ),
                  if (count > 0) ...[
                    SizedBox(width: context.getResponsiveSize(1.2)),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.getResponsiveSize(1.4),
                        vertical: context.heightPercent(0.15),
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? Colors.white.withValues(alpha: 0.2)
                            : AppColors.primaryGold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: context.getResponsiveSize(2.7),
                          fontWeight: FontWeight.w700,
                          color: active
                              ? Colors.white
                              : AppColors.primaryGoldDark,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  int _totalCount() {
    final sum = widget.countsByCategory.values.fold<int>(
      0,
      (total, value) => total + value,
    );
    return sum > 0 ? sum : widget.total;
  }

  Widget _buildStatusSection(BuildContext context) {
    return _section(
      context,
      title: 'Status',
      child: _dimmed(
        Row(
          children: _activityStatuses.map((entry) {
            final value = entry.$1;
            final info = value == 'ALL' ? null : _activityStatusInfo(value);
            final color = info?.color ?? AppColors.primaryGold;
            final active = _status == value;
            final count = value == 'ALL'
                ? 0
                : (widget.countsByStatus[value] ?? 0);

            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _status = value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: EdgeInsets.symmetric(
                    vertical: context.heightPercent(0.8),
                  ),
                  decoration: BoxDecoration(
                    color: active ? color : color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        entry.$2,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: context.getResponsiveSize(2.9),
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : color,
                        ),
                      ),
                      if (count > 0)
                        Text(
                          '$count',
                          style: TextStyle(
                            fontSize: context.getResponsiveSize(2.5),
                            fontWeight: FontWeight.w600,
                            color: active
                                ? Colors.white.withValues(alpha: 0.85)
                                : color.withValues(alpha: 0.75),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _section(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.getResponsiveSize(4),
            context.heightPercent(1.6),
            context.getResponsiveSize(4),
            0,
          ),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: context.getResponsiveSize(2.8),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.textMuted,
            ),
          ),
        ),
        SizedBox(height: context.heightPercent(0.8)),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.getResponsiveSize(4),
          ),
          child: child,
        ),
      ],
    );
  }

  Widget _dimmed(Widget child) {
    if (!_isSync) return child;
    return IgnorePointer(child: Opacity(opacity: 0.4, child: child));
  }

  Widget _choiceChip(
    BuildContext context, {
    required String label,
    required bool active,
    required VoidCallback onTap,
    IconData? icon,
    Color? accent,
  }) {
    final activeColor = accent ?? AppColors.primaryGold;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: EdgeInsets.only(right: context.getResponsiveSize(2)),
        padding: EdgeInsets.symmetric(
          horizontal: context.getResponsiveSize(3),
          vertical: context.heightPercent(0.7),
        ),
        decoration: BoxDecoration(
          color: active ? activeColor : AppColors.tileBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? activeColor : AppColors.divider),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: context.getResponsiveSize(3.4),
                color: active ? Colors.white : AppColors.textMuted,
              ),
              SizedBox(width: context.getResponsiveSize(1.2)),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: context.getResponsiveSize(3.1),
                fontWeight: FontWeight.w600,
                color: active ? Colors.white : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        context.getResponsiveSize(4),
        context.heightPercent(1.2),
        context.getResponsiveSize(4),
        context.heightPercent(1.2),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.divider.withValues(alpha: 0.5)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _reset,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.divider),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: EdgeInsets.symmetric(
                    vertical: context.getResponsiveSize(3.5),
                  ),
                ),
                child: Text(
                  'Reset',
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(3.5),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
            SizedBox(width: context.getResponsiveSize(3)),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _apply,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGold,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: EdgeInsets.symmetric(
                    vertical: context.getResponsiveSize(3.5),
                  ),
                ),
                child: Text(
                  'Apply filters',
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(3.7),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
