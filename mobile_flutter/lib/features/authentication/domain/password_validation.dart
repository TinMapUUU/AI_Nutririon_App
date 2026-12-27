/// Exact port of `mobile/lib/password-validation.ts` and backend phone regex
/// (`backend/app/schemas/user.py::PHONE_PATTERN`).
const int kMinNewPasswordLength = 8;

final RegExp _vietnamPhonePattern = RegExp(r'^(0\d{9,10}|\+84\d{9,10})$');

final RegExp _basicEmailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

enum NewPasswordIssue { tooShort, mismatch }

NewPasswordIssue? validateNewPassword(String password, [String? confirmation]) {
  if (password.length < kMinNewPasswordLength) {
    return NewPasswordIssue.tooShort;
  }
  if (confirmation != null && password != confirmation) {
    return NewPasswordIssue.mismatch;
  }
  return null;
}

String normalizePhoneNumber(String value) {
  return value.trim().replaceAll(' ', '').replaceAll('-', '');
}

bool isValidVietnamPhone(String value) {
  return _vietnamPhonePattern.hasMatch(normalizePhoneNumber(value));
}

bool isValidEmail(String value) {
  return _basicEmailPattern.hasMatch(value.trim());
}
