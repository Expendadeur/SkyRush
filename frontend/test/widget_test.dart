import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crash_game_fbu/core/utils/fbu_formatter.dart';
import 'package:crash_game_fbu/core/utils/multiplier_formatter.dart';

void main() {
  test('Formatage FBU et Multiplicateur', () {
    expect(FbuFormatter.format(100000).contains('FBU'), isTrue);
    expect(MultiplierFormatter.format(247), equals('2.47×'));
    expect(Colors.black, isNotNull);
  });
}
