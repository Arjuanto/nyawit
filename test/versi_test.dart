import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyawit/screens/lainnya_screen.dart';

void main() {
  test('the version shown in the app matches pubspec.yaml', () {
    final versi = RegExp(r'^version: ([\d.]+)', multiLine: true).firstMatch(File('pubspec.yaml').readAsStringSync());
    expect(versiNyawit, versi!.group(1));
  });
}
