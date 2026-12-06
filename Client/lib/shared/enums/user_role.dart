/// Track_me user roles matching the backend role definitions.
enum UserRole {
  admin,
  manager,
  employee;

  static UserRole fromString(String value) {
    return switch (value.toLowerCase()) {
      'admin' => UserRole.admin,
      'manager' => UserRole.manager,
      'employee' => UserRole.employee,
      _ => UserRole.employee,
    };
  }

  bool get isAdmin => this == UserRole.admin;
  bool get isManager => this == UserRole.manager;
  bool get isEmployee => this == UserRole.employee;

  /// Whether this role can manage other users
  bool get canManageUsers => this == UserRole.admin || this == UserRole.manager;
}
