class Validators {
  static String? validateMobile(String? value) {
    final input = value?.trim() ?? '';

    if (input.isEmpty) {
      return 'Mobile number is required';
    }
    if (!RegExp(r'^\d+$').hasMatch(input)) {
      return 'Only numbers are allowed';
    }
    if (input.length < 10) {
      return 'Mobile number must be exactly 10 digits';
    }
    if (input.length > 10) {
      return 'Mobile number cannot exceed 10 digits';
    }
    return null;
  }

  static String? validateOtp(String? value) {
    final input = value?.trim() ?? '';

    if (input.isEmpty) {
      return 'OTP is required';
    }
    if (!RegExp(r'^\d{6}$').hasMatch(input)) {
      return 'OTP must be exactly 6 digits';
    }
    return null;
  }
}
