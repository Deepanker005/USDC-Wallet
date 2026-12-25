import 'package:http/http.dart' as http;
import 'package:web3dart/web3dart.dart';

import '../config/network.dart';

const _erc20Abi = '['
    '{"constant":true,"inputs":[{"name":"owner","type":"address"}],"name":"balanceOf","outputs":[{"name":"","type":"uint256"}],"type":"function"},'
    '{"constant":false,"inputs":[{"name":"to","type":"address"},{"name":"value","type":"uint256"}],"name":"transfer","outputs":[{"name":"","type":"bool"}],"type":"function"}'
    ']';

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

  /// Works out the network fee for sending [amount] USDC (smallest unit)
  /// from [from] to [to], and checks both balances are enough.
  /// Nothing is signed or sent here.
  Future<SendQuote> quoteUsdcTransfer({
    required EthereumAddress from,
    required EthereumAddress to,
    required BigInt amount,
  }) async {
    final transfer = _usdc.function('transfer');
    final data = transfer.encodeCall([to, amount]);
    final results = await Future.wait<Object>([
      _client.estimateGas(sender: from, to: _usdc.address, data: data),
      _client.getGasPrice(),
      getBalances(from.hexEip55),
    ]);
    final estimate = results[0] as BigInt;
    final networkPrice = (results[1] as EtherAmount).getInWei;
    final balances = results[2] as Balances;
    // Headroom so the transaction isn't stuck if the network gets busier
    // between the quote and the send. Unused gas is not charged.
    final gasLimit = estimate * BigInt.from(12) ~/ BigInt.from(10);
    final gasPrice = networkPrice * BigInt.from(11) ~/ BigInt.from(10);
    return SendQuote(
      from: from,
      to: to,
      amount: amount,
      gasLimit: gasLimit,
      gasPrice: gasPrice,
      balances: balances,
    );
  }

  /// Signs the transfer described by [quote] with [key] and broadcasts it.
  /// Returns the transaction hash.
  Future<String> sendUsdc(EthPrivateKey key, SendQuote quote) {
    if (key.address != quote.from) {
      throw ArgumentError('Key does not match the sending address');
    }
    return _client.sendTransaction(
      key,
      Transaction.callContract(
        contract: _usdc,
        function: _usdc.function('transfer'),
        parameters: [quote.to, quote.amount],
        from: quote.from,
        maxGas: quote.gasLimit.toInt(),
        gasPrice: EtherAmount.inWei(quote.gasPrice),
      ),
      chainId: NetworkConfig.chainId,
    );
  }

  /// Polls for the receipt. Returns true if it succeeded, false if it
  /// failed on chain, or null if it isn't confirmed within [timeout].
  Future<bool?> waitForConfirmation(
    String txHash, {
    Duration timeout = const Duration(seconds: 90),
    Duration interval = const Duration(seconds: 3),
  }) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      final receipt = await _client.getTransactionReceipt(txHash);
      if (receipt != null) return receipt.status ?? true;
      await Future<void>.delayed(interval);
    }
    return null;
  }

  void dispose() => _client.dispose();
}

class SendQuote {
  const SendQuote({
    required this.from,
    required this.to,
    required this.amount,
    required this.gasLimit,
    required this.gasPrice,
    required this.balances,
  });

  final EthereumAddress from;
  final EthereumAddress to;
  final BigInt amount;
  final BigInt gasLimit;
  final BigInt gasPrice;
  final Balances balances;

  /// Most the network fee can be, in POL's smallest unit (wei).
  BigInt get maxFee => gasLimit * gasPrice;

  bool get enoughUsdc => balances.usdc >= amount;
  bool get enoughForFee => balances.native >= maxFee;

  String get amountText => formatUnits(
          amount, NetworkConfig.usdcDecimals, NetworkConfig.usdcDecimals)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '.00');
  String get feeText => formatUnits(maxFee, 18, 6);
}

/// Turns a typed amount like "12.5" into the smallest unit (12500000 for
/// 6 decimals). Returns null for anything that isn't a positive number
/// with at most [decimals] decimal places.
BigInt? parseUnits(String input, int decimals) {
  final text = input.trim().replaceAll(',', '');
  final match = RegExp(r'^(\d*)(?:\.(\d*))?$').firstMatch(text);
  if (match == null || text.isEmpty || text == '.') return null;
  final whole = match.group(1)!.isEmpty ? '0' : match.group(1)!;
  final frac = match.group(2) ?? '';
  if (frac.length > decimals) return null;
  final value = BigInt.parse(whole) * BigInt.from(10).pow(decimals) +
      (decimals == 0
          ? BigInt.zero
          : BigInt.parse(frac.padRight(decimals, '0')));
  return value > BigInt.zero ? value : null;
}

/// Checks a typed recipient address. Returns the address, or an error
/// message the user can act on.
({EthereumAddress? address, String? error}) parseRecipient(
  String input, {
  required String ownAddress,
}) {
  final text = input.trim();
  if (text.isEmpty) return (address: null, error: 'Enter an address');
  if (!RegExp(r'^0x[0-9a-fA-F]{40}$').hasMatch(text)) {
    return (
      address: null,
      error:
          'That isn\'t a valid address. It should start with 0x and have 42 characters.'
    );
  }
  EthereumAddress address;
  try {
    address = EthereumAddress.fromHex(text);
  } on ArgumentError {
    return (
      address: null,
      error: 'This address has a typo (its capital letters don\'t check out).'
    );
  }
  final lower = address.hex.toLowerCase();
  if (lower == '0x0000000000000000000000000000000000000000') {
    return (
      address: null,
      error: 'Money sent to this address is lost for good.'
    );
  }
  if (lower == NetworkConfig.usdcAddress.toLowerCase()) {
    return (
      address: null,
      error:
          'That is the USDC token contract, not a wallet. Money sent there is lost.'
    );
  }
  if (lower == ownAddress.toLowerCase()) {
    return (address: null, error: 'That is your own address.');
  }
  return (address: address, error: null);
}
