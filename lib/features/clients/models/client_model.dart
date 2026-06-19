class ClientModel {
  final String id;
  final String name;
  final String phone;
  final String? notes;
  final String? photoPath;
  final String gender;
  final String? detectedSize;
  final DateTime createdAt;
  final Map<String, dynamic>? measurements;

  const ClientModel({
    required this.id,
    required this.name,
    required this.phone,
    this.notes,
    this.photoPath,
    required this.gender,
    this.detectedSize,
    required this.createdAt,
    this.measurements,
  });

  // From Supabase
  factory ClientModel.fromMap(
      Map<String, dynamic> map, String id) {
    return ClientModel(
      id: map['id'] ?? id,
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      notes: map['notes'],
      photoPath: map['photo_path'],
      gender: map['gender'] ?? 'female',
      detectedSize: map['detected_size'],
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at']) ??
          DateTime.now()
          : DateTime.now(),
      measurements: map['measurements'] != null
          ? Map<String, dynamic>.from(map['measurements'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'notes': notes,
      'photo_path': photoPath,
      'gender': gender,
      'detected_size': detectedSize,
      'measurements': measurements,
    };
  }

  ClientModel copyWith({
    String? name,
    String? phone,
    String? notes,
    String? photoPath,
    String? gender,
    String? detectedSize,
    Map<String, dynamic>? measurements,
  }) {
    return ClientModel(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      notes: notes ?? this.notes,
      photoPath: photoPath ?? this.photoPath,
      gender: gender ?? this.gender,
      detectedSize: detectedSize ?? this.detectedSize,
      createdAt: createdAt,
      measurements: measurements ?? this.measurements,
    );
  }
}