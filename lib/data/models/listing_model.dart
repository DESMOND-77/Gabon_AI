class ListingModel {
  final String fId;
  final String id;
  final String title;
  final String description;
  final ListingCategory category;
  final String location;
  final double? price;
  final String contactInfo;
  final String creatorId;
  final String creatorName;
  final ListingStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  ListingModel({
    required this.fId,
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.location,
    this.price,
    required this.contactInfo,
    required this.creatorId,
    required this.creatorName,
    this.status = ListingStatus.pending,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category.name,
    'location': location,
    'price': price,
    'contactInfo': contactInfo,
    'creatorId': creatorId,
    'creatorName': creatorName,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory ListingModel.fromJson(Map<String, dynamic> json) => ListingModel(
    fId: json['Fid'] != null ? json['Fid'] as String : '',
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    category: ListingCategory.values.firstWhere(
      (e) => e.name == json['category'],
      orElse: () => ListingCategory.jobs,
    ),
    location: json['location'] as String,
    price: json['price'] != null ? (json['price'] as num).toDouble() : null,
    contactInfo: json['contactInfo'] as String,
    creatorId: json['creatorId'] as String,
    creatorName: json['creatorName'] as String,
    status: ListingStatus.values.firstWhere(
      (e) => e.name == json['status'],
      orElse: () => ListingStatus.pending,
    ),
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );

  ListingModel copyWith({
    String? fId,
    String? id,
    String? title,
    String? description,
    ListingCategory? category,
    String? location,
    double? price,
    String? contactInfo,
    String? creatorId,
    String? creatorName,
    ListingStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ListingModel(
    fId: fId ?? this.fId,
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    category: category ?? this.category,
    location: location ?? this.location,
    price: price ?? this.price,
    contactInfo: contactInfo ?? this.contactInfo,
    creatorId: creatorId ?? this.creatorId,
    creatorName: creatorName ?? this.creatorName,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

enum ListingCategory {
  jobs,
  internships,
  housing,
  services,
  sales,
}

enum ListingStatus {
  pending,
  approved,
  rejected,
}

extension ListingCategoryExtension on ListingCategory {
  String get displayName {
    switch (this) {
      case ListingCategory.jobs:
        return 'Emplois';
      case ListingCategory.internships:
        return 'Stages';
      case ListingCategory.housing:
        return 'Logement';
      case ListingCategory.services:
        return 'Services';
      case ListingCategory.sales:
        return 'Ventes';
    }
  }

  String get emoji {
    switch (this) {
      case ListingCategory.jobs:
        return '💼';
      case ListingCategory.internships:
        return '🎓';
      case ListingCategory.housing:
        return '🏠';
      case ListingCategory.services:
        return '🛠️';
      case ListingCategory.sales:
        return '🛒';
    }
  }
}

extension ListingStatusExtension on ListingStatus {
  String get displayName {
    switch (this) {
      case ListingStatus.pending:
        return 'En attente';
      case ListingStatus.approved:
        return 'Approuvée';
      case ListingStatus.rejected:
        return 'Rejetée';
    }
  }
}

