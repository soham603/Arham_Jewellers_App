class AccessRequestUser {
  final String id;
  final String? name;
  final String? email;
  final String? phoneNumber;
  final String? companyName;
  final String role;

  String get displayName {
    final party = companyName?.trim();
    return (party != null && party.isNotEmpty) ? party : (name ?? 'Unknown User');
  }

  bool get hasPartyName {
    final party = companyName?.trim();
    final person = name?.trim();
    return party != null &&
        party.isNotEmpty &&
        person != null &&
        person.isNotEmpty &&
        party != person;
  }

  AccessRequestUser({
    required this.id,
    this.name,
    this.email,
    this.phoneNumber,
    this.companyName,
    required this.role,
  });

  factory AccessRequestUser.fromJson(Map<String, dynamic> json) {
    return AccessRequestUser(
      id: json['id'] ?? '',
      name: json['name'],
      email: json['email'],
      phoneNumber: json['phoneNumber'],
      companyName: json['companyName'],
      role: json['role'] ?? 'USER',
    );
  }
}

class AccessRequestModel {
  final String id;
  final String userId;
  final String status; 
  final DateTime requestedAt;
  final DateTime? approvedTill;
  final DateTime createdAt;
  final DateTime updatedAt;
  final AccessRequestUser? user;
  final bool isRetailer;

  AccessRequestModel({
    required this.id,
    required this.userId,
    required this.status,
    required this.requestedAt,
    this.approvedTill,
    required this.createdAt,
    required this.updatedAt,
    this.user,
    this.isRetailer = false,
  });

  factory AccessRequestModel.fromJson(Map<String, dynamic> json) {
    return AccessRequestModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      status: json['status'] ?? 'PENDING',
      requestedAt: DateTime.tryParse(json['requestedAt'] ?? '') ?? DateTime.now(),
      approvedTill: json['approvedTill'] != null
          ? DateTime.tryParse(json['approvedTill'])
          : null,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] ?? '') ?? DateTime.now(),
      user: json['user'] != null
          ? AccessRequestUser.fromJson(json['user'])
          : null,
      isRetailer: json['retailUser'] ?? json['user']?['retailUser'] ?? false,
    );
  }

  AccessRequestModel copyWith({String? status, DateTime? approvedTill, bool clearApprovedTill = false, bool? isRetailer}) {
    return AccessRequestModel(
      id: id,
      userId: userId,
      status: status ?? this.status,
      requestedAt: requestedAt,
      approvedTill: clearApprovedTill ? null : (approvedTill ?? this.approvedTill),
      createdAt: createdAt,
      updatedAt: updatedAt,
      user: user,
      isRetailer: isRetailer ?? this.isRetailer,
    );
  }
}