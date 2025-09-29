import 'package:formz/formz.dart';

enum EmailValidationError { empty, invalid }

class EmailInput extends FormzInput<String, EmailValidationError> {
  const EmailInput.pure() : super.pure('');
  const EmailInput.dirty([super.value = '']) : super.dirty();

  static final RegExp _emailRegExp = RegExp(
    r'^[a-zA-Z0-9.!#$%&\*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)*$',
  );

  @override
  EmailValidationError? validator(String? value) {
    if (value?.isEmpty ?? true) {
      return EmailValidationError.empty;
    } else if (!_emailRegExp.hasMatch(value!)) {
      return EmailValidationError.invalid;
    }
    return null;
  }
}

extension EmailInputErrorText on EmailValidationError {
  String get text {
    switch (this) {
      case EmailValidationError.empty:
        return 'Please enter your email';
      case EmailValidationError.invalid:
        return 'Please enter a valid email';
    }
  }
}
