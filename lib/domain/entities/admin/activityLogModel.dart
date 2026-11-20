class ActivityLogChange {
  final String field;
  final String? from;
  final String? to;

  ActivityLogChange({required this.field, this.from, this.to});

  factory ActivityLogChange.fromJson(String field, dynamic json) {
    if (json is Map) {
      return ActivityLogChange(
        field: field,
        from: json['from']?.toString(),
        to: json['to']?.toString(),
      );
    }
    return ActivityLogChange(field: field, to: json?.toString());
  }

  Map<String, dynamic> toJson() {
    return {'field': field, 'from': from, 'to': to};
  }
}

class ActivityLogModel {
  final String id;
  final DateTime occurredAt;
  final String category;
  final String action;
  final String status;
  final String? actorId;
  final String actorName;
  final String? actorPartyName;
  final String actorRole;
  final String? actorPhone;
  final String? subjectId;
  final String? subjectName;
  final String? subjectPartyName;
  final String? subjectPhone;
  final String channel;
  final String summary;
  final List<ActivityLogChange> changes;
  final Map<String, dynamic>? metadata;
  final String? ip;
  final String? userAgent;
  final String? requestId;

  ActivityLogModel({
    required this.id,
    required this.occurredAt,
    required this.category,
    required this.action,
    required this.status,
    this.actorId,
    required this.actorName,
    this.actorPartyName,
    required this.actorRole,
    this.actorPhone,
    this.subjectId,
    this.subjectName,
    this.subjectPartyName,
    this.subjectPhone,
    required this.channel,
    required this.summary,
    required this.changes,
    this.metadata,
    this.ip,
    this.userAgent,
    this.requestId,
  });

  factory ActivityLogModel.fromJson(Map<String, dynamic> json) {
    final rawChanges = json['changes'];
    final changes = <ActivityLogChange>[];
    if (rawChanges is Map) {
      rawChanges.forEach((key, value) {
        if (key == null) return;
        changes.add(ActivityLogChange.fromJson(key.toString(), value));
      });
    }

    final rawMetadata = json['metadata'];

    return ActivityLogModel(
      id: json['id']?.toString() ?? '',
      occurredAt:
          DateTime.tryParse(json['occurredAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      category: json['category']?.toString() ?? 'AUTH',
      action: json['action']?.toString() ?? '',
      status: json['status']?.toString() ?? 'SUCCESS',
      actorId: json['actorId']?.toString(),
      actorName: json['actorName']?.toString() ?? '',
      actorPartyName: json['actorPartyName']?.toString(),
      actorRole: json['actorRole']?.toString() ?? '',
      actorPhone: json['actorPhone']?.toString(),
      subjectId: json['subjectId']?.toString(),
      subjectName: json['subjectName']?.toString(),
      subjectPartyName: json['subjectPartyName']?.toString(),
      subjectPhone: json['subjectPhone']?.toString(),
      channel: json['channel']?.toString() ?? 'APP',
      summary: json['summary']?.toString() ?? '',
      changes: changes,
      metadata: rawMetadata is Map
          ? Map<String, dynamic>.from(rawMetadata)
          : null,
      ip: json['ip']?.toString(),
      userAgent: json['userAgent']?.toString(),
      requestId: json['requestId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'occurredAt': occurredAt.toIso8601String(),
      'category': category,
      'action': action,
      'status': status,
      'actorId': actorId,
      'actorName': actorName,
      'actorPartyName': actorPartyName,
      'actorRole': actorRole,
      'actorPhone': actorPhone,
      'subjectId': subjectId,
      'subjectName': subjectName,
      'subjectPartyName': subjectPartyName,
      'subjectPhone': subjectPhone,
      'channel': channel,
      'summary': summary,
      'changes': {
        for (final change in changes)
          change.field: {'from': change.from, 'to': change.to},
      },
      'metadata': metadata,
      'ip': ip,
      'userAgent': userAgent,
      'requestId': requestId,
    };
  }

  DateTime get occurredAtIst =>
      occurredAt.toUtc().add(const Duration(hours: 5, minutes: 30));

  String get displayActorName {
    final name = actorName.trim();
    if (name.isNotEmpty) return name;
    final phone = actorPhone?.trim();
    if (phone != null && phone.isNotEmpty) return phone;
    return 'Unknown user';
  }

  String? get partyLabel {
    final party = actorPartyName?.trim();
    if (party == null || party.isEmpty) return null;
    if (party == actorName.trim()) return null;
    return party;
  }

  String? get subjectPartyLabel {
    final party = subjectPartyName?.trim();
    if (party == null || party.isEmpty) return null;
    if (party == (subjectName?.trim() ?? '')) return null;
    return party;
  }

  String get displaySubjectName {
    final party = subjectPartyName?.trim();
    if (party != null && party.isNotEmpty) return party;
    final name = subjectName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return 'Unknown user';
  }

  String get displayIdentityName {
    final party = actorPartyName?.trim();
    if (party != null && party.isNotEmpty) return party;
    final person = actorName.trim();
    if (person.isNotEmpty) return person;
    final subject = subjectName?.trim();
    if (subject != null && subject.isNotEmpty) return subject;
    return 'System';
  }

  String get displayAction => action
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1).toLowerCase())
      .join(' ');

  String get filterUserId {
    final subject = subjectId?.trim();
    if (subject != null && subject.isNotEmpty) return subject;
    return actorId?.trim() ?? '';
  }

  String? get reason {
    final value = metadata?['reason'];
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static const Map<String, String> _reasonLabels = {
    'bad_password': 'Bad password',
    'device_mismatch': 'Device mismatch',
    'not_approved': 'Account not approved',
    'access_expired': 'Access expired',
    'access_rejected': 'Access rejected',
    'wrong_channel': 'Wrong app or channel',
    'unknown_account': 'Unknown account',
    'deactivated': 'Deactivated account',
    'unauthorized': 'Unauthorized',
    'TOKEN_MISMATCH': 'Session replaced by another login',
    'REFRESH_TOKEN_EXPIRED': 'Session expired',
    'invalid_token': 'Invalid token',
    'same_password': 'New password matches the old one',
    'wrong_current_password': 'Wrong current password',
    'superadmin_target_blocked': 'Target is a super admin',
    'self_target_blocked': 'Target is the signed-in admin',
    'admin_target_blocked': 'Target is an admin',
    'invalid': 'Invalid API key',
  };

  String? get displayReason {
    final code = reason;
    if (code == null) return null;
    final label = _reasonLabels[code];
    if (label != null) return label;
    final text = code.replaceAll('_', ' ').trim();
    if (text.isEmpty) return null;
    return text[0].toUpperCase() + text.substring(1);
  }

  bool get isSuccess => status.toUpperCase() == 'SUCCESS';
  bool get isFailure => status.toUpperCase() == 'FAILURE';
  bool get isDenied => status.toUpperCase() == 'DENIED';
}

class ActivityLogPage {
  final List<ActivityLogModel> items;
  final int total;
  final int totalPages;
  final int page;
  final Map<String, int> countsByCategory;
  final Map<String, int> countsByStatus;
  final Map<String, int> countsByAction;

  ActivityLogPage({
    required this.items,
    required this.total,
    required this.totalPages,
    required this.page,
    required this.countsByCategory,
    required this.countsByStatus,
    required this.countsByAction,
  });
}
