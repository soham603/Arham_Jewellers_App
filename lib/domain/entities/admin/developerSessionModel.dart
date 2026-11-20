class DeveloperAccountModel {
  final String id;
  final String name;
  final String phoneNumber;
  final String userActivationStatus;
  final bool isDeveloperSuperAdmin;

  DeveloperAccountModel({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.userActivationStatus,
    required this.isDeveloperSuperAdmin,
  });

  bool get isDeactivated => userActivationStatus.toUpperCase() == 'DEACTIVATED';

  bool get isActive => userActivationStatus.toUpperCase() == 'ACTIVE';

  String get statusLabel {
    switch (userActivationStatus.toUpperCase()) {
      case 'ACTIVE':
        return 'Active';
      case 'DEACTIVATED':
        return 'Disabled';
      default:
        return userActivationStatus.isEmpty ? 'Unknown' : userActivationStatus;
    }
  }

  factory DeveloperAccountModel.fromJson(Map<String, dynamic> json) {
    return DeveloperAccountModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      userActivationStatus: json['userActivationStatus'] ?? '',
      isDeveloperSuperAdmin: json['isDeveloperSuperAdmin'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phoneNumber': phoneNumber,
      'userActivationStatus': userActivationStatus,
      'isDeveloperSuperAdmin': isDeveloperSuperAdmin,
    };
  }

  DeveloperAccountModel copyWith({
    String? id,
    String? name,
    String? phoneNumber,
    String? userActivationStatus,
    bool? isDeveloperSuperAdmin,
  }) {
    return DeveloperAccountModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      userActivationStatus: userActivationStatus ?? this.userActivationStatus,
      isDeveloperSuperAdmin:
          isDeveloperSuperAdmin ?? this.isDeveloperSuperAdmin,
    );
  }
}

class DeveloperSessionModel {
  final String id;
  final String channel;
  final String? deviceId;
  final String? uuid;
  final String? deviceName;
  final String? platform;
  final String? ip;
  final String? userAgent;
  final DateTime? createdAt;
  final DateTime? lastUsedAt;
  final bool isCurrent;

  DeveloperSessionModel({
    required this.id,
    this.channel = 'DEVICE',
    this.deviceId,
    this.uuid,
    this.deviceName,
    this.platform,
    this.ip,
    this.userAgent,
    this.createdAt,
    this.lastUsedAt,
    this.isCurrent = false,
  });

  bool get isBrowser => channel.toUpperCase() == 'BROWSER';

  String get channelLabel => isBrowser ? 'Browser' : 'App';

  String get identifier {
    final value = isBrowser ? (uuid ?? deviceId) : (deviceId ?? uuid);
    return value ?? '';
  }

  String get displayName {
    if (deviceName != null && deviceName!.trim().isNotEmpty) {
      return deviceName!.trim();
    }
    if (platform != null && platform!.trim().isNotEmpty) {
      return platform!.trim();
    }
    return isBrowser ? 'Unknown browser' : 'Unknown device';
  }

  String get platformLabel {
    if (platform != null && platform!.trim().isNotEmpty) {
      return platform!.trim();
    }
    return isBrowser ? 'Web browser' : 'Mobile app';
  }

  factory DeveloperSessionModel.fromJson(Map<String, dynamic> json) {
    return DeveloperSessionModel(
      id: json['id'] ?? '',
      channel: json['channel'] ?? 'DEVICE',
      deviceId: json['deviceId'],
      uuid: json['uuid'],
      deviceName: json['deviceName'],
      platform: json['platform'],
      ip: json['ip'],
      userAgent: json['userAgent'],
      createdAt: _parseDate(json['createdAt']),
      lastUsedAt: _parseDate(json['lastUsedAt']),
      isCurrent: json['isCurrent'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'channel': channel,
      'deviceId': deviceId,
      'uuid': uuid,
      'deviceName': deviceName,
      'platform': platform,
      'ip': ip,
      'userAgent': userAgent,
      'createdAt': createdAt?.toIso8601String(),
      'lastUsedAt': lastUsedAt?.toIso8601String(),
      'isCurrent': isCurrent,
    };
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}
