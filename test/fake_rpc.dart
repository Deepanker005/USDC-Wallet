import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A pretend Polygon node for tests. Records every call it gets.
class FakeRpc {
  FakeRpc({
    BigInt? usdc,
    BigInt? pol,
    this.gas = 50000,
    this.gasPriceWei = 30000000000, // 30 gwei
    this.receiptStatus = '0x1',
    this.failSend = false,
  })  : usdc = usdc ?? BigInt.from(25000000), // 25 USDC
        pol = pol ?? BigInt.parse('500000000000000000'); // 0.5 POL

  BigInt usdc;
  BigInt pol;
  int gas;
  int gasPriceWei;
  String? receiptStatus;
  bool failSend;

  final calls = <String>[];
  final rawTxs = <String>[];

  String _hex(BigInt v) => '0x${v.toRadixString(16)}';

  late final http.Client client = MockClient((req) async {
    final body = jsonDecode(req.body) as Map<String, dynamic>;
    final method = body['method'] as String;
    final params = body['params'] as List;
    calls.add(method);
    Object? result;
    switch (method) {
      case 'eth_call':
        result = '0x${usdc.toRadixString(16).padLeft(64, '0')}';
      case 'eth_getBalance':
        result = _hex(pol);
      case 'eth_estimateGas':
        result = _hex(BigInt.from(gas));
      case 'eth_gasPrice':
        result = _hex(BigInt.from(gasPriceWei));
      case 'eth_getTransactionCount':
        result = '0x3';
      case 'eth_sendRawTransaction':
        if (failSend) {
          return http.Response(
              jsonEncode({
                'jsonrpc': '2.0',
                'id': body['id'],
                'error': {'code': -32000, 'message': 'boom'}
              }),
              200);
        }
        rawTxs.add(params.first as String);
        result = '0x${'ab' * 32}';
      case 'eth_getTransactionReceipt':
        result = receiptStatus == null
            ? null
            : {
                'transactionHash': '0x${'ab' * 32}',
                'transactionIndex': '0x0',
                'blockHash': '0x${'cd' * 32}',
                'blockNumber': '0x10',
                'from': '0xf39fd6e51aad88f6f4ce6ab8827279cfffb92266',
                'to': '0x41e94eb019c0762f9bfcf9fb1e58725bfb0e7582',
                'cumulativeGasUsed': '0x5208',
                'gasUsed': '0x5208',
                'logs': <Object>[],
                'status': receiptStatus,
              };
      default:
        throw StateError('Unexpected RPC method $method');
    }
    return http.Response(
      jsonEncode({'jsonrpc': '2.0', 'id': body['id'], 'result': result}),
      200,
      headers: {'content-type': 'application/json'},
    );
  });
}
