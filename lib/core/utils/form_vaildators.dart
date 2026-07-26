class FormValidators {
  static String? required(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter $fieldName';
    }

    return null;
  }

  static String? positiveDouble(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }

    final num = double.tryParse(value.trim());

    if (num == null || num <= 0) {
      return 'Invalid $fieldName';
    }

    return null;
  }

  static String? positiveInt(String? value, String fieldName) {
    final req = required(value, fieldName);

    if (req != null) {
      return req;
    }

    final num = int.tryParse(value!.trim());

    if (num == null || num <= 0) {
      return 'Enter a valid number';
    }

    return null;
  }
}
