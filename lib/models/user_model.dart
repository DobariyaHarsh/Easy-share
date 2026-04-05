/// =============================================================================
/// USER MODEL
/// =============================================================================
/// 
/// This model represents a User object in the application.
/// 
/// PURPOSE:
/// - Define the structure of user data
/// - Convert JSON data from API to Dart objects
/// - Convert Dart objects back to JSON for storage
/// 
/// USAGE IN VIVA:
/// Q: Why use a Model class instead of directly using JSON?
/// A: Models provide type safety, code completion, and make the code
///    more readable and maintainable. They also validate data structure.
/// =============================================================================
library;

class User {
  final String id;
  final String name;
  final String email;
  final DateTime createdAt;

  /// Constructor with required fields
  User({
    required this.id,
    required this.name,
    required this.email,
    required this.createdAt,
  });

  /// Factory constructor to create User from JSON
  /// 
  /// This is used when receiving data from the API.
  /// The API sends data in JSON format, which needs to be
  /// converted to a Dart object for use in the app.
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
    );
  }

  /// Convert User object to JSON
  /// 
  /// This is used when sending data to the API or
  /// storing user data locally.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Create a copy of User with modified fields
  User copyWith({
    String? id,
    String? name,
    String? email,
    DateTime? createdAt,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'User(id: $id, name: $name, email: $email)';
  }
}
