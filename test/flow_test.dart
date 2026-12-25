import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:usdc_wallet/main.dart';
import 'package:usdc_wallet/screens/confirm_phrase_screen.dart';
import 'package:usdc_wallet/services/wallet_service.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('new user sees the welcome screen', (tester) async {
    await tester.pumpWidget(WalletApp(store: WalletStore()));
    await tester.pumpAndSettle();
    expect(find.text('Create a new wallet'), findsOneWidget);
    expect(find.text('I already have a recovery phrase'), findsOneWidget);
  });

  testWidgets('create flow shows 12 words and needs the checkbox',
      (tester) async {
    await tester.pumpWidget(WalletApp(store: WalletStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('createWallet')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 12; i++) {
      expect(find.byKey(Key('word$i')), findsOneWidget);
    }
    final btn =
        tester.widget<FilledButton>(find.byKey(const Key('continueToConfirm')));
    expect(btn.onPressed, isNull);
  });

  testWidgets('wrong confirm word is rejected and nothing is saved',
      (tester) async {
    final store = WalletStore();
    const phrase =
        'test test test test test test test test test test test junk';
    await tester.pumpWidget(MaterialApp(
      home: ConfirmPhraseScreen(
          store: store, mnemonic: phrase, positions: const [0, 5, 11]),
    ));
    await tester.enterText(find.byKey(const Key('confirmWord0')), 'test');
    await tester.enterText(find.byKey(const Key('confirmWord1')), 'test');
    await tester.enterText(
        find.byKey(const Key('confirmWord2')), 'test'); // should be junk
    await tester.tap(find.byKey(const Key('confirmButton')));
    await tester.pump();
    expect(find.textContaining("Word #12 doesn't match"), findsOneWidget);
    expect(await store.hasWallet(), isFalse);
  });

  test('store saves, reads and deletes the phrase', () async {
    final store = WalletStore();
    await store.saveMnemonic(
        ' Test test test test test test test test test test test junk ');
    expect(await store.readMnemonic(),
        'test test test test test test test test test test test junk');
    await store.deleteWallet();
    expect(await store.hasWallet(), isFalse);
  });
}
