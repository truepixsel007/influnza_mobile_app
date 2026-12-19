import '../core/network/json.dart';
import 'user_role.dart';

/// The signed-in creator or brand, from `/auth/me` and `/auth/verify-otp`.
class AppUser {
  const AppUser({
    required this.id,
    required this.role,
    required this.name,
    this.phone,
    this.email,
  });

  factory AppUser.fromJson(Json json) => AppUser(
    id: json.text(['id', '_id']),
    role: UserRole.fromApi(json.str(['role'])) ?? UserRole.buyer,
    name: json.text(['name', 'fullName', 'displayName']),
    phone: json.str(['phone', 'mobile', 'mobileNumber', 'phoneNumber']),
    email: json.str(['email']),
  );

  final String id;
  final UserRole role;
  final String name;
  final String? phone;
  final String? email;

  /// How the account was identified, for the profile card.
  String get contact {
    final number = phone;
    if (number != null) {
      final digits = number.replaceAll(RegExp(r'\D'), '');
      final local = digits.length > 10
          ? digits.substring(digits.length - 10)
          : digits;
      return local.length == 10
          ? '+91 ${local.substring(0, 5)} ${local.substring(5)}'
          : number;
    }
    return email ?? '';
  }
}
