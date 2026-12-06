extension StringExtensions on String {
  /// Returns true if the string is a valid Indian mobile number (10 digits)
  bool get isValidIndianPhone {
    return RegExp(r'^[6-9]\d{9}$').hasMatch(replaceAll(' ', ''));
  }

  bool get isValidEmail {
    return RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(this);
  }

  String get capitalised {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1).toLowerCase()}';
  }

  String get getInitials {
    final trimmed = trim();
    if (trimmed.isEmpty) return 'U';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts.last[0]).toUpperCase();
  }
}
