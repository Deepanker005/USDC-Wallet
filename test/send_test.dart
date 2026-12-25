import 'package:flutter_test/flutter_test.dart';
import 'package:usdc_wallet/config/network.dart';
import 'package:usdc_wallet/services/chain_service.dart';
import 'package:usdc_wallet/services/wallet_service.dart';
import 'package:web3dart/web3dart.dart';

import 'fake_rpc.dart';

const phrase = 'test test test test test test test test test test test junk';
const me = '0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266';
const friend = '0x70997970C51812dc3A010C7d01b50e0d17dc79C8';

void main() {
  group('parseUnits', () {
    test('accepts normal amounts', () {
      expect(parseUnits('12.5', 6), BigInt.from(12500000));
      expect(parseUnits('0.000001', 6), BigInt.one);
      expect(parseUnits('1,000', 6), BigInt.from(1000000000));
      expect(parseUnits('.5', 6), BigInt.from(500000));
      expect(parseUnits(' 3 ', 6), BigInt.from(3000000));
    });
    test('rejects bad amounts', () {
      for (final bad in [
        '',
        '.',
        '0',
        '0.000',
        '-1',
        'abc',
        '1.0000001',
        '1e5',
        '1.2.3'
      ]) {
        expect(parseUnits(bad, 6), isNull, reason: bad);
      }
    });
  });

  group('parseRecipient', () {
    test('accepts a valid address', () {
      final r = parseRecipient(friend, ownAddress: me);
      expect(r.error, isNull);
      expect(r.address!.hexEip55, friend);
    });
    test('accepts an all-lowercase address', () {
      expect(
          parseRecipient(friend.toLowerCase(), ownAddress: me).error, isNull);
    });
    test('rejects typos, wrong length, zero, token contract and own address',
        () {
      expect(parseRecipient('', ownAddress: me).error, isNotNull);
      expect(parseRecipient('0x1234', ownAddress: me).error,
          contains('42 characters'));
      // one letter's case flipped breaks the checksum
      expect(
          parseRecipient(friend.replaceFirst('C5', 'c5'), ownAddress: me).error,
          contains('typo'));
      expect(parseRecipient('0x${'0' * 40}', ownAddress: me).error,
          contains('lost'));
      expect(parseRecipient(NetworkConfig.usdcAddress, ownAddress: me).error,
          contains('token contract'));
      expect(parseRecipient(me.toLowerCase(), ownAddress: me).error,
          contains('own address'));
    });
  });

  test('quote includes fee headroom and balance checks', () async {
    final rpc = FakeRpc();
    final chain = ChainService(client: rpc.client);
    final q = await chain.quoteUsdcTransfer(
      from: EthereumAddress.fromHex(me),
      to: EthereumAddress.fromHex(friend),
      amount: BigInt.from(10000000),
    );
    expect(q.gasLimit, BigInt.from(60000)); // 50000 + 20%
    expect(q.gasPrice, BigInt.from(33000000000)); // 30 gwei + 10%
    expect(q.feeText, '0.001980');
    expect(q.amountText, '10.00');
    expect(q.enoughUsdc, isTrue);
    expect(q.enoughForFee, isTrue);
    expect(rpc.calls, isNot(contains('eth_sendRawTransaction')));

    final big = await chain.quoteUsdcTransfer(
      from: EthereumAddress.fromHex(me),
      to: EthereumAddress.fromHex(friend),
      amount: BigInt.from(26000000),
    );
    expect(big.enoughUsdc, isFalse);

    rpc.pol = BigInt.from(1000);
    final broke = await chain.quoteUsdcTransfer(
      from: EthereumAddress.fromHex(me),
      to: EthereumAddress.fromHex(friend),
      amount: BigInt.from(1000000),
    );
    expect(broke.enoughForFee, isFalse);
  });

  test('send signs a USDC transfer for Polygon Amoy and broadcasts it',
      () async {
    final rpc = FakeRpc();
    final chain = ChainService(client: rpc.client);
    final q = await chain.quoteUsdcTransfer(
      from: EthereumAddress.fromHex(me),
      to: EthereumAddress.fromHex(friend),
      amount: BigInt.from(1500000),
    );
    final hash =
        await chain.sendUsdc(WalletKeys.privateKeyFromMnemonic(phrase), q);
    expect(hash, '0x${'ab' * 32}');
    expect(rpc.rawTxs, hasLength(1));
    final raw = rpc.rawTxs.single.toLowerCase();
    // sent to the USDC contract, calling transfer(friend, 1.5 USDC)
    expect(raw, contains(NetworkConfig.usdcAddress.substring(2).toLowerCase()));
    expect(raw, contains('a9059cbb'));
    expect(raw, contains(friend.substring(2).toLowerCase()));
    expect(
        raw, contains(BigInt.from(1500000).toRadixString(16).padLeft(64, '0')));
    // v = chainId * 2 + 35/36 (EIP-155), so it can't be replayed on another chain
    expect(raw, anyOf(contains('83027127'), contains('83027128')));
  });

  test('refuses to sign with a key that is not the sender', () async {
    final rpc = FakeRpc();
    final chain = ChainService(client: rpc.client);
    final q = await chain.quoteUsdcTransfer(
      from: EthereumAddress.fromHex(friend),
      to: EthereumAddress.fromHex(me),
      amount: BigInt.one,
    );
    expect(() => chain.sendUsdc(WalletKeys.privateKeyFromMnemonic(phrase), q),
        throwsArgumentError);
    expect(rpc.rawTxs, isEmpty);
  });

  test('waitForConfirmation reports success, failure and timeout', () async {
    final rpc = FakeRpc();
    final chain = ChainService(client: rpc.client);
    expect(await chain.waitForConfirmation('0x${'ab' * 32}'), isTrue);
    rpc.receiptStatus = '0x0';
    expect(await chain.waitForConfirmation('0x${'ab' * 32}'), isFalse);
    rpc.receiptStatus = null;
    expect(
      await chain.waitForConfirmation('0x${'ab' * 32}',
          timeout: const Duration(milliseconds: 50),
          interval: const Duration(milliseconds: 10)),
      isNull,
    );
  });
}
