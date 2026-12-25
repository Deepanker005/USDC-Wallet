import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:usdc_wallet/screens/home_screen.dart';
import 'package:usdc_wallet/services/chain_service.dart';
import 'package:usdc_wallet/services/wallet_service.dart';

import 'fake_rpc.dart';

const phrase = 'test test test test test test test test test test test junk';
const me = '0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266';
const friend = '0x70997970C51812dc3A010C7d01b50e0d17dc79C8';

Future<FakeRpc> openSend(WidgetTester tester, {FakeRpc? rpc}) async {
  // A tall phone-shaped screen so every button is on screen.
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  FlutterSecureStorage.setMockInitialValues({});
  final store = WalletStore();
  await store.saveMnemonic(phrase);
  final fake = rpc ?? FakeRpc();
  await tester.pumpWidget(MaterialApp(
    home: HomeScreen(
        store: store, address: me, chain: ChainService(client: fake.client)),
  ));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('usdcBalance')), findsOneWidget);
  expect(find.text('\$25.00'), findsOneWidget);
  await tester.tap(find.text('Send'));
  await tester.pumpAndSettle();
  return fake;
}

void main() {
  testWidgets('full send: review shows fee, nothing signed until Send',
      (tester) async {
    final rpc = await openSend(tester);
    await tester.enterText(find.byKey(const Key('sendTo')), friend);
    await tester.enterText(find.byKey(const Key('sendAmount')), '2.5');
    await tester.tap(find.byKey(const Key('reviewSend')));
    await tester.pumpAndSettle();

    expect(find.text('2.5 USDC'), findsOneWidget);
    expect(find.text(friend), findsOneWidget);
    expect(find.text('0.001980 POL'), findsOneWidget);
    expect(rpc.rawTxs, isEmpty, reason: 'review must not sign or send');

    await tester.ensureVisible(find.byKey(const Key('confirmSend')));
    await tester.tap(find.byKey(const Key('confirmSend')));
    await tester.pumpAndSettle();
    expect(rpc.rawTxs, hasLength(1));
    expect(find.textContaining('Confirmed'), findsOneWidget);
    expect(
        find.textContaining('amoy.polygonscan.com/tx/0xabab'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('sendDone')));
    await tester.tap(find.byKey(const Key('sendDone')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('usdcBalance')), findsOneWidget); // back home
  });

  testWidgets('bad address and amount show errors and never reach review',
      (tester) async {
    final rpc = await openSend(tester);
    await tester.enterText(find.byKey(const Key('sendTo')), '0x1234');
    await tester.enterText(find.byKey(const Key('sendAmount')), '0');
    await tester.tap(find.byKey(const Key('reviewSend')));
    await tester.pumpAndSettle();
    expect(find.textContaining('42 characters'), findsOneWidget);
    expect(find.textContaining('above 0'), findsOneWidget);
    expect(rpc.calls, isNot(contains('eth_estimateGas')));
  });

  testWidgets('more than the balance is stopped', (tester) async {
    await openSend(tester);
    await tester.enterText(find.byKey(const Key('sendTo')), friend);
    await tester.enterText(find.byKey(const Key('sendAmount')), '30');
    await tester.tap(find.byKey(const Key('reviewSend')));
    await tester.pumpAndSettle();
    expect(find.textContaining('less than this'), findsOneWidget);
    expect(find.byKey(const Key('confirmSend')), findsNothing);
  });

  testWidgets('not enough POL for the fee is explained', (tester) async {
    await openSend(tester, rpc: FakeRpc(pol: BigInt.from(1000)));
    await tester.enterText(find.byKey(const Key('sendTo')), friend);
    await tester.enterText(find.byKey(const Key('sendAmount')), '1');
    await tester.tap(find.byKey(const Key('reviewSend')));
    await tester.pumpAndSettle();
    expect(find.textContaining('for the network fee'), findsOneWidget);
    expect(find.byKey(const Key('confirmSend')), findsNothing);
  });

  testWidgets('a failed broadcast says no money left the wallet',
      (tester) async {
    await openSend(tester, rpc: FakeRpc(failSend: true));
    await tester.enterText(find.byKey(const Key('sendTo')), friend);
    await tester.enterText(find.byKey(const Key('sendAmount')), '1');
    await tester.tap(find.byKey(const Key('reviewSend')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('confirmSend')));
    await tester.tap(find.byKey(const Key('confirmSend')));
    await tester.pumpAndSettle();
    expect(find.textContaining('no money left your wallet'), findsOneWidget);
    expect(find.byKey(const Key('confirmSend')), findsOneWidget); // can retry
  });

  testWidgets('Max fills the whole USDC balance', (tester) async {
    await openSend(tester);
    await tester.tap(find.text('Max'));
    await tester.pump();
    expect(find.text('25'), findsOneWidget);
  });
}
