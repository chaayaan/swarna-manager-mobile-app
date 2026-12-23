import '../core/api_response.dart';

class User {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? address;
  final String role;
  final String? profileImageUrl;
  final String? createdAt;

  const User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.address,
    this.role = '',
    this.profileImageUrl,
    this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> m) => User(
        id: J.integer(m['id']),
        name: J.str(m['name']),
        email: J.str(m['email']),
        phone: J.strOrNull(m['phone']),
        address: J.strOrNull(m['address']),
        role: J.str(m['role']),
        profileImageUrl: J.strOrNull(m['profile_image_url']),
        createdAt: J.strOrNull(m['created_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'role': role,
        'profile_image_url': profileImageUrl,
        'created_at': createdAt,
      };

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
