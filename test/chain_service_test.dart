import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:usdc_wallet/config/network.dart';
import 'package:usdc_wallet/services/chain_service.dart';

void main() {
  test('reads USDC (balanceOf) and POL balances over JSON-RPC', () async {
    final seen = <String>[];
    final client = MockClient((req) async {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      seen.add(body['method'] as String);
      String result;
      if (body['method'] == 'eth_call') {
        final call = (body['params'] as List).first as Map<String, dynamic>;
        expect((call['to'] as String).toLowerCase(),
            NetworkConfig.usdcAddress.toLowerCase());
        // balanceOf(address) selector + padded owner address
        expect(
            call['data'] as String,
            startsWith(
                '0x70a08231000000000000000000000000f39fd6e51aad88f6f4ce6ab8827279cfffb92266'));
        result =
            '0x${BigInt.from(12500000).toRadixString(16).padLeft(64, '0')}'; // 12.50 USDC
      } else {
        result =
            '0x${BigInt.parse('250000000000000000').toRadixString(16)}'; // 0.25 POL
      }
      return http.Response(
        jsonEncode({'jsonrpc': '2.0', 'id': body['id'], 'result': result}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final chain = ChainService(client: client);
    final b =
        await chain.getBalances('0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266');
    expect(b.usdcText, '12.50');
    expect(b.nativeText, '0.2500');
    expect(seen, containsAll(['eth_call', 'eth_getBalance']));
  });
}
