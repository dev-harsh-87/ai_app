import 'package:formz/formz.dart';

enum PasswordValidationError { empty, tooShort }

class PasswordInput extends FormzInput<String, PasswordValidationError> {
  const PasswordInput.pure() : super.pure('');
  const PasswordInput.dirty([super.value = '']) : super.dirty();

  @override
  PasswordValidationError? validator(String? value) {
    if (value?.isEmpty ?? true) {
      return PasswordValidationError.empty;
    } else if (value!.length < 6) {
      return PasswordValidationError.tooShort;
    }
    return null;
  }
}

extension PasswordInputErrorText on PasswordValidationError {
  String get text {
    switch (this) {
      case PasswordValidationError.empty:
        return 'Please enter your password';
      case PasswordValidationError.tooShort:
        return 'Password must be at least 6 characters';
    }
  }
}
