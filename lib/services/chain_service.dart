import 'package:http/http.dart' as http;
import 'package:web3dart/web3dart.dart';

import '../config/network.dart';

const _erc20Abi =
    '[{"constant":true,"inputs":[{"name":"owner","type":"address"}],"name":"balanceOf","outputs":[{"name":"","type":"uint256"}],"type":"function"}]';

class Balances {
  const Balances({required this.usdc, required this.native});

  /// Amounts in the token's smallest unit.
  final BigInt usdc;
  final BigInt native;

  String get usdcText => formatUnits(usdc, NetworkConfig.usdcDecimals, 2);
  String get nativeText => formatUnits(native, 18, 4);
}

/// Formats a raw token amount with [decimals] into a string with
/// [shown] fraction digits (rounded down, so we never overstate a balance).
String formatUnits(BigInt raw, int decimals, int shown) {
  final base = BigInt.from(10).pow(decimals);
  final whole = raw ~/ base;
  final frac =
      (raw % base).toString().padLeft(decimals, '0').substring(0, shown);
  return '$whole.$frac';
}

/// Reads balances from Polygon over JSON-RPC.
class ChainService {
  ChainService({http.Client? client})
      : _client = Web3Client(NetworkConfig.rpcUrl, client ?? http.Client());

  final Web3Client _client;
  final _usdc = DeployedContract(
    ContractAbi.fromJson(_erc20Abi, 'USDC'),
    EthereumAddress.fromHex(NetworkConfig.usdcAddress),
  );

  Future<Balances> getBalances(String address) async {
    final owner = EthereumAddress.fromHex(address);
    final results = await Future.wait([
      _client.call(
        contract: _usdc,
        function: _usdc.function('balanceOf'),
        params: [owner],
      ),
      _client.getBalance(owner),
    ]);
    final usdc = (results[0] as List).first as BigInt;
    final native = (results[1] as EtherAmount).getInWei;
    return Balances(usdc: usdc, native: native);
  }

  void dispose() => _client.dispose();
}
