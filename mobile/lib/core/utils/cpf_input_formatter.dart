import 'package:flutter/services.dart';

import 'formatters.dart';

/// Máscara 000.000.000-00 a cada tecla, deixando o cursor no fim.
class CpfInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = Fmt.cpf(newValue.text);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
