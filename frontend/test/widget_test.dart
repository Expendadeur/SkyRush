import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crash_game_fbu/core/utils/fbu_formatter.dart';
import 'package:crash_game_fbu/core/utils/multiplier_formatter.dart';
import 'package:crash_game_fbu/models/player_bet_model.dart';
import 'package:crash_game_fbu/models/round_model.dart';
import 'package:crash_game_fbu/models/session_model.dart';

void main() {
  test('Formatage FBU et Multiplicateur', () {
    expect(FbuFormatter.format(100000).contains('FBU'), isTrue);
    expect(MultiplierFormatter.format(247), equals('2.47×'));
    expect(Colors.black, isNotNull);
  });

  test('Parsing sûr des modèles avec BIGINT PostgreSQL en String', () {
    final session = SessionModel.fromJson({
      'id': '42',
      'round_id_chain': '11',
      'mise_interne': '50000',
      'cashout_x100': '247',
      'a_gagne': true,
      'gain_interne': '123500',
      'crash_point_x100': '310',
      'created_at': '2026-12-22T10:00:00.000Z',
    });
    expect(session.id, 42);
    expect(session.roundIdChain, 11);
    expect(session.miseInterne, 50000);
    expect(session.cashoutX100, 247);
    expect(session.gainInterne, 123500);
    expect(session.aGagne, isTrue);

    final bet = PlayerBetModel.fromJson({
      'wallet_address': '0x1234567890abcdef1234567890abcdef12345678',
      'mise_interne': '50000',
      'auto_cashout_x100': '200',
    });
    expect(bet.walletAnonymise, '0x1234...5678');
    expect(bet.miseInterne, 50000);

    final round = RoundModel.fromJson({
      'id': '7',
      'round_id_chain': '11',
      'status': 'crashed',
      'crash_point_x100': '154',
      'seed_hash': '0xabc',
      'nb_joueurs': '3',
    });
    expect(round.roundIdChain, 11);
    expect(round.crashPointX100, 154);
  });
}
