class Bookclub {
  final String id;
  final String name;
  final String? bio;
  final String? imageUrl;
  final String ownerId;
  final DateTime? createdAt;
  final bool onlyOneActiveBook;
  final bool rulesEnabled;
  final List<String> rules;

  const Bookclub({
    required this.id,
    required this.name,
    this.bio,
    this.imageUrl,
    required this.ownerId,
    this.createdAt,
    this.onlyOneActiveBook = true,
    this.rulesEnabled = false,
    this.rules = const [],
  });

  Bookclub copyWith({
    String? id,
    String? name,
    String? bio,
    String? imageUrl,
    String? ownerId,
    DateTime? createdAt,
    bool? onlyOneActiveBook,
    bool? rulesEnabled,
    List<String>? rules,
  }) {
    return Bookclub(
      id: id ?? this.id,
      name: name ?? this.name,
      bio: bio ?? this.bio,
      imageUrl: imageUrl ?? this.imageUrl,
      ownerId: ownerId ?? this.ownerId,
      createdAt: createdAt ?? this.createdAt,
      onlyOneActiveBook: onlyOneActiveBook ?? this.onlyOneActiveBook,
      rulesEnabled: rulesEnabled ?? this.rulesEnabled,
      rules: rules ?? this.rules,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'bio': bio,
    'image_url': imageUrl,
    'owner_id': ownerId,
    'created_at': createdAt?.toIso8601String(),
    'only_one_active_book': onlyOneActiveBook,
    'rules_enabled': rulesEnabled,
    'rules': rules,
  };

  factory Bookclub.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['created_at'];
    final rawRules = json['rules'];

    return Bookclub(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Untitled Bookclub',
      bio: json['bio'] as String?,
      imageUrl: json['image_url'] as String?,
      ownerId: json['owner_id'] as String? ?? '',
      createdAt: rawCreatedAt is String
          ? DateTime.tryParse(rawCreatedAt)
          : null,
      onlyOneActiveBook: json['only_one_active_book'] as bool? ?? true,
      rulesEnabled: json['rules_enabled'] as bool? ?? false,
      rules: rawRules is List ? List<String>.from(rawRules) : const [],
    );
  }
}
