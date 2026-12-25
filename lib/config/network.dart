/// Network settings. v1 runs on Polygon's Amoy test network only,
/// so no real money is involved.
class NetworkConfig {
  static const String name = 'Polygon Amoy (testnet)';
  static const int chainId = 80002;
  static const String rpcUrl = 'https://rpc-amoy.polygon.technology';
  static const String explorerUrl = 'https://amoy.polygonscan.com';

  /// Circle's test USDC on Polygon Amoy (6 decimals).
  /// Source: developers.circle.com/stablecoins/usdc-contract-addresses
  static const String usdcAddress =
      '0x41E94Eb019C0762f9Bfcf9Fb1E58725BfB0e7582';
  static const int usdcDecimals = 6;

  /// Native gas token symbol.
  static const String nativeSymbol = 'POL';

  /// Standard Ethereum-style derivation path (BIP44, coin type 60).
  /// Polygon uses the same addresses as Ethereum.
  static const String derivationPath = "m/44'/60'/0'/0/0";
}
