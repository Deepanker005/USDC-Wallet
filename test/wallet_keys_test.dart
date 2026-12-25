import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:usdc_wallet/services/chain_service.dart';
import 'package:usdc_wallet/services/wallet_service.dart';

void main() {
  // Well-known test phrase (Hardhat/Foundry default). Never use it for real funds.
  const testPhrase =
      'test test test test test test test test test test test junk';

  test('derives the standard first address for a known phrase', () {
    expect(WalletKeys.addressFromMnemonic(testPhrase),
        '0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266');
  });

  test('normalizes messy input before deriving', () {
    expect(
      WalletKeys.addressFromMnemonic(
          '  TEST test  test test test test test test test test test JUNK\n'),
      '0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266',
    );
  });

  test('generates valid 12-word phrases', () {
    final m = WalletKeys.generateMnemonic();
    expect(m.split(' ').length, 12);
    expect(WalletKeys.isValidMnemonic(m), isTrue);
  });

  test('rejects invalid phrases', () {
    expect(WalletKeys.isValidMnemonic('test test test'), isFalse);
    expect(
        WalletKeys.isValidMnemonic(
            'test test test test test test test test test test test test'),
        isFalse);
  });

  test('confirm positions are 3 distinct sorted indexes', () {
    final p = WalletKeys.pickConfirmPositions(random: Random(1));
    expect(p.length, 3);
    expect(p.toSet().length, 3);
    expect(p, [...p]..sort());
    expect(p.every((i) => i >= 0 && i < 12), isTrue);
  });

  test('formats token amounts without rounding up', () {
    expect(formatUnits(BigInt.from(1234567), 6, 2), '1.23');
    expect(formatUnits(BigInt.zero, 6, 2), '0.00');
    expect(formatUnits(BigInt.parse('1999999999999999999'), 18, 4), '1.9999');
  });
}
