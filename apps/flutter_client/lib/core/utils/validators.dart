class Validators {
  Validators._();

  static String? required(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email is required';
    final regex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!regex.hasMatch(value.trim())) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Password must be at least 8 characters';
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Password must contain at least one uppercase letter';
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Password must contain at least one number';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'Please confirm your password';
    if (value != original) return 'Passwords do not match';
    return null;
  }

  static String? minLength(String? value, int min,
      {String fieldName = 'This field'}) {
    if (value == null || value.isEmpty) return '$fieldName is required';
    if (value.length < min) {
      return '$fieldName must be at least $min characters';
    }
    return null;
  }

  static String? maxLength(String? value, int max,
      {String fieldName = 'This field'}) {
    if (value != null && value.length > max) {
      return '$fieldName must be at most $max characters';
    }
    return null;
  }

  static String? positiveNumber(String? value, {String fieldName = 'Amount'}) {
    if (value == null || value.isEmpty) return '$fieldName is required';
    final n = double.tryParse(value);
    if (n == null) return '$fieldName must be a valid number';
    if (n <= 0) return '$fieldName must be greater than 0';
    return null;
  }

  static String? url(String? value) {
    if (value == null || value.isEmpty) return null; // URL is optional
    final regex = RegExp(
      r'^https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)$',
    );
    if (!regex.hasMatch(value)) return 'Enter a valid URL (include https://)';
    return null;
  }

  static String? cnic(String? value) {
    if (value == null || value.trim().isEmpty) return 'CNIC is required';
    final regex = RegExp(r'^\d{5}-\d{7}-\d{1}$');
    if (!regex.hasMatch(value.trim())) {
      return 'Invalid CNIC format (XXXXX-XXXXXXX-X)';
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    // Basic phone validation
    if (value.trim().length < 10) return 'Invalid phone number';
    return null;
  }

  static String? ethAddress(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Wallet address is required';
    }
    final regex = RegExp(r'^0x[a-fA-F0-9]{40}$');
    if (!regex.hasMatch(value.trim())) return 'Enter a valid Ethereum address';
    return null;
  }

  static String? ethAddressOptional(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return ethAddress(value);
  }

  static String? range(String? value, num min, num max,
      {String fieldName = 'Value'}) {
    if (value == null || value.isEmpty) return '$fieldName is required';
    final n = num.tryParse(value);
    if (n == null) return '$fieldName must be a valid number';
    if (n < min) return '$fieldName must be at least $min';
    if (n > max) return '$fieldName must be at most $max';
    return null;
  }

  static String? year(String? value, {String fieldName = 'Year'}) {
    if (value == null || value.isEmpty) return '$fieldName is required';
    final n = int.tryParse(value);
    if (n == null) return '$fieldName must be a valid year';
    final currentYear = DateTime.now().year;
    if (n > currentYear) return '$fieldName cannot be in the future';
    if (n < currentYear - 20) {
      return '$fieldName cannot be more than 20 years ago';
    }
    return null;
  }

  static String? combine(List<String? Function()> validators) {
    for (final validator in validators) {
      final result = validator();
      if (result != null) return result;
    }
    return null;
  }
}
