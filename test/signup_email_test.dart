import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opportunet/signup.dart';

void main() {
  test('the sign-up field keeps every character of a valid email', () {
    final formatter = FilteringTextInputFormatter.allow(kEmailCharacters);
    String typed(String text) => formatter
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text))
        .text;

    expect(typed('nino+school@gmail.com'), 'nino+school@gmail.com');
    expect(typed("o'neil_1%a@mail.example.org"), "o'neil_1%a@mail.example.org");
    expect(typed('nino @gmail.com'), 'nino@gmail.com');
  });
}
