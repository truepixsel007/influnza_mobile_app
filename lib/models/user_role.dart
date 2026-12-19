enum UserRole {
  creator('Creator', 'creator'),
  buyer('Brand', 'buyer');

  const UserRole(this.label, this.apiValue);

  final String label;

  /// The `role` the API uses.
  final String apiValue;

  /// Reads the API's role. Brands are buyers in the app.
  static UserRole? fromApi(String? value) => switch (value) {
    'creator' => creator,
    'buyer' || 'brand' => buyer,
    _ => null,
  };
}
