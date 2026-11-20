class SyncStateModel {
  final DateTime? lastSyncDate;
  final DateTime? lastDeleteSyncDate;
  final String? status;
  final DateTime? updatedAt;

  SyncStateModel({
    this.lastSyncDate,
    this.lastDeleteSyncDate,
    this.status,
    this.updatedAt,
  });

  factory SyncStateModel.fromJson(Map<String, dynamic> json) {
    return SyncStateModel(
      lastSyncDate: _parseDate(json['lastSyncDate']),
      lastDeleteSyncDate: _parseDate(json['lastDeleteSyncDate']),
      status: json['status']?.toString(),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}

class SyncLogFile {
  final String name;
  final String? date;
  final int size;
  final DateTime? modifiedAt;
  final String status;
  final DateTime? startedAt;
  final bool hasError;
  final Map<String, dynamic>? summary;

  SyncLogFile({
    required this.name,
    this.date,
    required this.size,
    this.modifiedAt,
    required this.status,
    this.startedAt,
    required this.hasError,
    this.summary,
  });

  factory SyncLogFile.fromJson(Map<String, dynamic> json) {
    final rawSummary = json['summary'];
    final rawSize = json['size'];

    return SyncLogFile(
      name: json['name']?.toString() ?? '',
      date: json['date']?.toString(),
      size: rawSize is int
          ? rawSize
          : int.tryParse(rawSize?.toString() ?? '') ?? 0,
      modifiedAt: SyncStateModel._parseDate(json['modifiedAt']),
      status: json['status']?.toString() ?? 'UNKNOWN',
      startedAt: SyncStateModel._parseDate(json['startedAt']),
      hasError: json['hasError'] == true,
      summary: rawSummary is Map ? Map<String, dynamic>.from(rawSummary) : null,
    );
  }

  String get displayStatus {
    if (hasError) return 'Failed';
    final normalized = status.toUpperCase();
    if (normalized == 'COMPLETE' || normalized == 'COMPLETED') return 'Success';
    if (normalized == 'RUNNING' || normalized == 'IN_PROGRESS') {
      return 'Running';
    }
    if (normalized == 'ERROR' || normalized == 'FAILED') return 'Failed';
    if (normalized == 'EMPTY') return 'Empty';
    if (normalized.isEmpty) return 'Unknown';
    return status[0].toUpperCase() + status.substring(1).toLowerCase();
  }

  bool get isFailure =>
      hasError || displayStatus == 'Failed' || displayStatus == 'Empty';

  String? summaryValue(String key) {
    final value = summary?[key];
    if (value == null) return null;
    return value.toString();
  }

  String get displaySize {
    if (size <= 0) return '—';
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class SyncLogPage {
  final String? date;
  final List<SyncLogFile> files;
  final SyncStateModel? syncState;

  SyncLogPage({this.date, required this.files, this.syncState});

  factory SyncLogPage.fromJson(Map<String, dynamic> json) {
    final rawFiles = json['files'];
    final rawSyncState = json['syncState'];

    return SyncLogPage(
      date: json['date']?.toString(),
      files: rawFiles is List
          ? rawFiles
                .whereType<Map>()
                .map((e) => SyncLogFile.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      syncState: rawSyncState is Map
          ? SyncStateModel.fromJson(Map<String, dynamic>.from(rawSyncState))
          : null,
    );
  }
}

class SyncLogContent {
  final String name;
  final int totalLinesRead;
  final bool truncated;
  final String content;

  SyncLogContent({
    required this.name,
    required this.totalLinesRead,
    required this.truncated,
    required this.content,
  });

  factory SyncLogContent.fromJson(Map<String, dynamic> json) {
    final rawLines = json['totalLinesRead'];

    return SyncLogContent(
      name: json['name']?.toString() ?? '',
      totalLinesRead: rawLines is int
          ? rawLines
          : int.tryParse(rawLines?.toString() ?? '') ?? 0,
      truncated: json['truncated'] == true,
      content: json['content']?.toString() ?? '',
    );
  }
}
