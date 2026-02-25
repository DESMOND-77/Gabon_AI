class UserModel {
  final String uId;
  final String id;
  final String email;
  final String fullName;
  final String? phoneNumber;
  final UserRole role;
  final String fcmToken;
  final DateTime tokenUpdatedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserModel({
    required this.uId,
    required this.id,
    required this.email,
    required this.fullName,
    this.phoneNumber,
    this.role = UserRole.user,
    this.fcmToken = '',
    required  this.tokenUpdatedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    'Uid': uId,
    'id': id,
    'email': email,
    'fullName': fullName,
    'phoneNumber': phoneNumber,
    'role': role.name,
    'fcmToken': fcmToken,
    'tokenUpdatedAt': tokenUpdatedAt.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    uId: json['Uid'] as String,
    id: json['id'] as String,
    email: json['email'] as String,
    fullName: json['fullName'] as String,
    phoneNumber: json['phoneNumber'] as String?,
    role: UserRole.values.firstWhere(
      (e) => e.name == json['role'],
      orElse: () => UserRole.user,
    ),
    fcmToken: json['fcmToken'] as String? ?? '',
    tokenUpdatedAt: DateTime.parse(json['tokenUpdatedAt'] as String),
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );

  UserModel copyWith({
    String? uId,
    String? id,
    String? email,
    String? fullName,
    String? phoneNumber,
    UserRole? role,
    String? fcmToken,
    DateTime? tokenUpdatedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => UserModel(
    uId: uId ?? this.uId,
    id: id ?? this.id,
    email: email ?? this.email,
    fullName: fullName ?? this.fullName,
    phoneNumber: phoneNumber ?? this.phoneNumber,
    role: role ?? this.role,
    fcmToken: fcmToken ?? this.fcmToken,
    tokenUpdatedAt: tokenUpdatedAt ?? this.tokenUpdatedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  bool get isAdmin => role == UserRole.admin;
}

enum UserRole {
  user,
  admin,
}

