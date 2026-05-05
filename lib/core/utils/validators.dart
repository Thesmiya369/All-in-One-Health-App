class Validators {
  static String? email(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Email is required.';
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(trimmed)) return 'Enter a valid email.';
    return null;
  }

  static String? password(String value) {
    if (value.isEmpty) return 'Password is required.';
    if (value.length < 6) return 'Password must be at least 6 characters.';
    return null;
  }

  static String? name(String value) {
    if (value.trim().isEmpty) return 'Full name is required.';
    return null;
  }

  static String? phone(String value) {
    if (value.trim().isEmpty) return 'Phone number is required.';
    if (value.trim().length < 7) return 'Enter a valid phone number.';
    return null;
  }
}
