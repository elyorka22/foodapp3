import 'working_hour_model.dart';

class RestaurantModel {
  const RestaurantModel({
    required this.id,
    required this.name,
    this.kind = 'RESTAURANT',
    this.phone,
    this.branchAddress,
    this.isActive = true,
    this.description,
    this.logoUrl,
    this.coverUrl,
    this.latitude,
    this.longitude,
    this.ownerLogin,
    this.ownerPassword,
    this.ownerFullName,
    this.workingHours,
    this.businessTypeSlug,
  });

  final String id;
  final String name;
  final String kind;
  final String? phone;
  final String? branchAddress;
  final bool isActive;
  final String? description;
  final String? logoUrl;
  final String? coverUrl;
  final double? latitude;
  final double? longitude;
  final String? ownerLogin;
  final String? ownerPassword;
  final String? ownerFullName;
  final List<WorkingHourModel>? workingHours;
  final String? businessTypeSlug;

  bool get isStore => kind == 'STORE';

  bool get isLocalShop => (businessTypeSlug ?? '').toLowerCase() == 'local';

  RestaurantModel copyWith({
    String? id,
    String? name,
    String? kind,
    String? phone,
    String? branchAddress,
    bool? isActive,
    String? description,
    String? logoUrl,
    String? coverUrl,
    double? latitude,
    double? longitude,
    String? ownerLogin,
    String? ownerPassword,
    String? ownerFullName,
    List<WorkingHourModel>? workingHours,
    String? businessTypeSlug,
  }) {
    return RestaurantModel(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      phone: phone ?? this.phone,
      branchAddress: branchAddress ?? this.branchAddress,
      isActive: isActive ?? this.isActive,
      description: description ?? this.description,
      logoUrl: logoUrl ?? this.logoUrl,
      coverUrl: coverUrl ?? this.coverUrl,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      ownerLogin: ownerLogin ?? this.ownerLogin,
      ownerPassword: ownerPassword ?? this.ownerPassword,
      ownerFullName: ownerFullName ?? this.ownerFullName,
      workingHours: workingHours ?? this.workingHours,
      businessTypeSlug: businessTypeSlug ?? this.businessTypeSlug,
    );
  }

  factory RestaurantModel.fromJson(Map<String, dynamic> json) {
    final branch = json['branch'] as Map<String, dynamic>?;
    final businessType = json['businessType'];
    String? businessTypeSlug;
    if (businessType is Map) {
      businessTypeSlug = businessType['slug'] as String?;
    }
    return RestaurantModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      kind: json['kind'] as String? ?? 'RESTAURANT',
      businessTypeSlug: businessTypeSlug,
      phone: json['phone'] as String?,
      branchAddress: branch?['address'] as String? ?? json['branchAddress'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      description: json['description'] as String?,
      logoUrl: json['logoUrl'] as String?,
      coverUrl: json['coverUrl'] as String?,
      latitude: _toDouble(branch?['latitude'] ?? json['latitude']),
      longitude: _toDouble(branch?['longitude'] ?? json['longitude']),
      ownerLogin: json['ownerLogin'] as String?,
      ownerFullName: json['ownerFullName'] as String?,
      ownerPassword: json['ownerPassword'] as String?,
    );
  }

  Map<String, dynamic> toCreateJson() => {
        'name': name,
        'kind': kind,
        if (phone != null && phone!.isNotEmpty) 'phone': phone,
        if (branchAddress != null && branchAddress!.isNotEmpty) 'branchAddress': branchAddress,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        'isActive': isActive,
        if (description != null && description!.isNotEmpty) 'description': description,
        if (ownerLogin != null && ownerLogin!.isNotEmpty) 'ownerLogin': ownerLogin,
        if (ownerPassword != null && ownerPassword!.isNotEmpty) 'ownerPassword': ownerPassword,
        if (ownerFullName != null && ownerFullName!.isNotEmpty) 'ownerFullName': ownerFullName,
        if (workingHours != null && workingHours!.isNotEmpty)
          'workingHours': workingHours!.map((h) => h.toJson()).toList(),
      };

  Map<String, dynamic> toUpdateJson() => {
        'name': name,
        if (phone != null) 'phone': phone,
        if (branchAddress != null) 'branchAddress': branchAddress,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        'isActive': isActive,
        if (description != null) 'description': description,
        if (workingHours != null && workingHours!.isNotEmpty)
          'workingHours': workingHours!.map((h) => h.toJson()).toList(),
      };
}

double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}
