import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ratnesh_gold_app/core/services/share_service.dart';
import 'package:ratnesh_gold_app/core/theme/app_colors.dart';
import 'package:ratnesh_gold_app/data/repositories/activity_log_repository.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/syncLogModel.dart';
import 'package:ratnesh_gold_app/utils/ContextExtensions.dart';
import 'package:ratnesh_gold_app/utils/Enums.dart';
import 'package:ratnesh_gold_app/utils/ToastUtil.dart';
import 'package:share_plus/share_plus.dart';

class SyncLogViewerPage extends StatefulWidget {
  final SyncLogFile file;

  const SyncLogViewerPage({super.key, required this.file});

  @override
  State<SyncLogViewerPage> createState() => _SyncLogViewerPageState();
}

class _SyncLogViewerPageState extends State<SyncLogViewerPage> {
  final ActivityLogRepository _repo = ActivityLogRepository();
  final TextEditingController _searchController = TextEditingController();

  CurrentAppState _state = CurrentAppState.LOADING;
  String _error = '';
  SyncLogContent? _content;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _state = CurrentAppState.LOADING;
      _error = '';
    });

    try {
      final content = await _repo.fetchSyncLogContent(widget.file.name);
      if (!mounted) return;
      setState(() {
        _content = content;
        _state = CurrentAppState.SUCCESS;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _state = CurrentAppState.ERROR;
      });
    }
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
          'Sync Log',
          style: TextStyle(
            fontSize: context.getResponsiveSize(5),
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _content == null ? null : () => _share(context),
            icon: Icon(
              Icons.ios_share_rounded,
              size: context.getResponsiveSize(5),
              color: _content == null
                  ? AppColors.textMuted
                  : AppColors.primaryGold,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.getResponsiveSize(4),
              context.heightPercent(0.5),
              context.getResponsiveSize(4),
              context.heightPercent(0.5),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.file.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: context.getResponsiveSize(3.2),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.getResponsiveSize(4),
              context.heightPercent(1),
              context.getResponsiveSize(4),
              context.heightPercent(0.5),
            ),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.getResponsiveSize(3.5),
                vertical: context.heightPercent(0.3),
              ),
              decoration: BoxDecoration(
                color: AppColors.tileBg,
                borderRadius: BorderRadius.circular(50),
                border: Border.all(
                  color: AppColors.primaryGoldDark.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.search_rounded,
                    size: context.getResponsiveSize(4.4),
                    color: AppColors.primaryGoldDark,
                  ),
                  SizedBox(width: context.getResponsiveSize(2)),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      style: TextStyle(
                        fontSize: context.getResponsiveSize(3.5),
                        color: AppColors.textDark,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: 'Find in log...',
                        hintStyle: TextStyle(
                          fontSize: context.getResponsiveSize(3.4),
                          color: AppColors.hint,
                        ),
                      ),
                      onChanged: (value) => setState(() => _query = value),
                    ),
                  ),
                  if (_query.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      child: Icon(
                        Icons.close_rounded,
                        size: context.getResponsiveSize(4.4),
                        color: AppColors.primaryGoldDark,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_content != null) _statusStrip(context),
          Expanded(child: _buildContent(context)),
        ],
      ),
    );
  }

  Widget _statusStrip(BuildContext context) {
    final content = _content!;
    final matches = _query.trim().isEmpty ? 0 : _matchCount(content.content);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.getResponsiveSize(4),
        context.heightPercent(0.5),
        context.getResponsiveSize(4),
        context.heightPercent(0.5),
      ),
      child: Row(
        children: [
          Text(
            '${content.totalLinesRead} lines read',
            style: TextStyle(
              fontSize: context.getResponsiveSize(2.9),
              color: AppColors.textMuted,
            ),
          ),
          if (_query.trim().isNotEmpty) ...[
            Text(
              '  ·  ',
              style: TextStyle(
                fontSize: context.getResponsiveSize(2.9),
                color: AppColors.textMuted,
              ),
            ),
            Text(
              matches == 0
                  ? 'No matches'
                  : '$matches match${matches == 1 ? '' : 'es'}',
              style: TextStyle(
                fontSize: context.getResponsiveSize(2.9),
                fontWeight: FontWeight.w600,
                color: matches == 0 ? AppColors.danger : AppColors.primaryGold,
              ),
            ),
          ],
          const Spacer(),
          if (content.truncated)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.getResponsiveSize(2),
                vertical: context.heightPercent(0.3),
              ),
              decoration: BoxDecoration(
                color: AppColors.warmBgLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Truncated',
                style: TextStyle(
                  fontSize: context.getResponsiveSize(2.6),
                  fontWeight: FontWeight.w600,
                  color: AppColors.goldDeep,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_state == CurrentAppState.LOADING) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryGold),
      );
    }

    if (_state == CurrentAppState.ERROR) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(context.getResponsiveSize(5)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: context.getResponsiveSize(11),
                color: AppColors.danger,
              ),
              SizedBox(height: context.heightPercent(1.5)),
              Text(
                _error.isEmpty ? 'Could not load this log' : _error,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.getResponsiveSize(3.3),
                  color: AppColors.textMuted,
                ),
              ),
              SizedBox(height: context.heightPercent(2)),
              ElevatedButton.icon(
                onPressed: _load,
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
      );
    }

    final content = _content;
    if (content == null || content.content.isEmpty) {
      return Center(
        child: Text(
          'This log is empty',
          style: TextStyle(
            fontSize: context.getResponsiveSize(3.6),
            color: AppColors.textMuted,
          ),
        ),
      );
    }

    return Scrollbar(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          context.getResponsiveSize(4),
          0,
          context.getResponsiveSize(4),
          context.heightPercent(3),
        ),
        child: SelectableText.rich(
          TextSpan(children: _buildSpans(context, content.content)),
        ),
      ),
    );
  }

  List<TextSpan> _buildSpans(BuildContext context, String content) {
    final style = TextStyle(
      fontFamily: 'monospace',
      fontSize: context.getResponsiveSize(2.7),
      height: 1.55,
      color: AppColors.textDark,
    );
    final highlight = style.copyWith(
      backgroundColor: AppColors.goldGradientLight,
      color: AppColors.textDark,
      fontWeight: FontWeight.w700,
    );

    final needle = _query.trim().toLowerCase();
    if (needle.isEmpty) {
      return [TextSpan(text: content, style: style)];
    }

    final lower = content.toLowerCase();
    final spans = <TextSpan>[];
    var start = 0;
    var matches = 0;

    while (matches < 500) {
      final index = lower.indexOf(needle, start);
      if (index < 0) break;
      if (index > start) {
        spans.add(
          TextSpan(text: content.substring(start, index), style: style),
        );
      }
      spans.add(
        TextSpan(
          text: content.substring(index, index + needle.length),
          style: highlight,
        ),
      );
      start = index + needle.length;
      matches++;
    }

    if (start < content.length) {
      spans.add(TextSpan(text: content.substring(start), style: style));
    }

    return spans;
  }

  int _matchCount(String content) {
    final needle = _query.trim().toLowerCase();
    if (needle.isEmpty) return 0;
    final lower = content.toLowerCase();
    var start = 0;
    var matches = 0;
    while (true) {
      final index = lower.indexOf(needle, start);
      if (index < 0) break;
      matches++;
      start = index + needle.length;
    }
    return matches;
  }

  Future<void> _share(BuildContext context) async {
    final content = _content?.content;
    if (content == null || content.isEmpty) return;

    final origin = ShareService.shareOriginOf(context);
    final fileName = widget.file.name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

    try {
      if (kIsWeb) {
        await SharePlus.instance.share(
          ShareParams(
            text: content,
            subject: fileName,
            sharePositionOrigin: origin,
          ),
        );
        return;
      }

      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/$fileName');
      await file.writeAsString(content);
      await ShareService.shareFiles(
        [XFile(file.path, name: fileName, mimeType: 'text/plain')],
        subject: fileName,
        sharePositionOrigin: origin,
      );
    } catch (e) {
      ToastUtils.showError('Could not share this log');
    }
  }
}
