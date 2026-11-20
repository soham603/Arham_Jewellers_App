class SuperAdminResetUserModel {
  final String id;
  final String name;
  final String phoneNumber;
  final bool isDeveloperSuperAdmin;

  SuperAdminResetUserModel({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.isDeveloperSuperAdmin,
  });

  String get displayName {
    if (name.trim().isNotEmpty) return name.trim();
    if (phoneNumber.trim().isNotEmpty) return phoneNumber.trim();
    return 'Unknown Super Admin';
  }

  factory SuperAdminResetUserModel.fromJson(Map<String, dynamic> json) {
    return SuperAdminResetUserModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      isDeveloperSuperAdmin: json['isDeveloperSuperAdmin'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phoneNumber': phoneNumber,
      'isDeveloperSuperAdmin': isDeveloperSuperAdmin,
    };
  }
}

class SuperAdminResetResolverModel {
  final String id;
  final String name;

  SuperAdminResetResolverModel({required this.id, required this.name});

  String get displayName => name.trim().isEmpty ? 'Super Admin' : name.trim();

  factory SuperAdminResetResolverModel.fromJson(Map<String, dynamic> json) {
    return SuperAdminResetResolverModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name};
  }
}

class SuperAdminResetRequestModel {
  final String id;
  final String status;
  final String? reason;
  final DateTime? requestedAt;
  final DateTime? resolvedAt;
  final bool canApprove;
  final SuperAdminResetUserModel user;
  final SuperAdminResetResolverModel? resolvedBy;

  SuperAdminResetRequestModel({
    required this.id,
    required this.status,
    this.reason,
    this.requestedAt,
    this.resolvedAt,
    this.canApprove = false,
    required this.user,
    this.resolvedBy,
  });

  bool get isPending => status.toUpperCase() == 'PENDING';

  bool get isApproved => status.toUpperCase() == 'APPROVED';

  bool get isRejected => status.toUpperCase() == 'REJECTED';

  bool get isActionable => canApprove && isPending;

  factory SuperAdminResetRequestModel.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    final rawResolver = json['resolvedBy'];

    return SuperAdminResetRequestModel(
      id: json['id'] ?? '',
      status: json['status'] ?? 'PENDING',
      reason: json['reason'],
      requestedAt: _parseDate(json['requestedAt']),
      resolvedAt: _parseDate(json['resolvedAt']),
      canApprove: json['canApprove'] == true,
      user: SuperAdminResetUserModel.fromJson(
        rawUser is Map ? Map<String, dynamic>.from(rawUser) : const {},
      ),
      resolvedBy: rawResolver is Map
          ? SuperAdminResetResolverModel.fromJson(
              Map<String, dynamic>.from(rawResolver),
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'status': status,
      'reason': reason,
      'requestedAt': requestedAt?.toIso8601String(),
      'resolvedAt': resolvedAt?.toIso8601String(),
      'canApprove': canApprove,
      'user': user.toJson(),
      'resolvedBy': resolvedBy?.toJson(),
    };
  }

  SuperAdminResetRequestModel copyWith({
    String? id,
    String? status,
    String? reason,
    DateTime? requestedAt,
    DateTime? resolvedAt,
    bool? canApprove,
    SuperAdminResetUserModel? user,
    SuperAdminResetResolverModel? resolvedBy,
  }) {
    return SuperAdminResetRequestModel(
      id: id ?? this.id,
      status: status ?? this.status,
      reason: reason ?? this.reason,
      requestedAt: requestedAt ?? this.requestedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      canApprove: canApprove ?? this.canApprove,
      user: user ?? this.user,
      resolvedBy: resolvedBy ?? this.resolvedBy,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}
