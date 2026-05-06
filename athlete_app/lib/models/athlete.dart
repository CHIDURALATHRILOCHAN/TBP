class Athlete {
  final String id;
  final String userId;
  final String name;
  final int age;
  final String gender;
  final String state;
  final String district;
  final double height;
  final double weight;
  final String? phone;
  final String? profileImageUrl;
  final DateTime createdAt;

  Athlete({
    this.id = '',
    required this.userId,
    required this.name,
    required this.age,
    required this.gender,
    required this.state,
    required this.district,
    required this.height,
    required this.weight,
    this.phone,
    this.profileImageUrl,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory Athlete.fromJson(Map<String, dynamic> json) {
    final tsRaw = json['created_at'];
    return Athlete(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      age: (json['age'] as num?)?.toInt() ?? 0,
      gender: json['gender']?.toString() ?? 'Male',
      state: json['state']?.toString() ?? '',
      district: json['district']?.toString() ?? '',
      height: (json['height'] as num?)?.toDouble() ?? 0,
      weight: (json['weight'] as num?)?.toDouble() ?? 0,
      phone: json['phone']?.toString(),
      profileImageUrl: json['profile_image_url']?.toString(),
      createdAt: tsRaw != null
          ? DateTime.tryParse(tsRaw.toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    final map = {
      'user_id': userId,
      'name': name,
      'age': age,
      'gender': gender,
      'state': state,
      'district': district,
      'height': height,
      'weight': weight,
      'phone': phone,
      'profile_image_url': profileImageUrl,
      'created_at': createdAt.toIso8601String(),
    };
    if (id.isNotEmpty) {
      map['id'] = id;
    }
    return map;
  }
}
