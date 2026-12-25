import 'dart:math';
import 'dart:typed_data';

import 'package:bip32/bip32.dart' as bip32;
import 'package:bip39/bip39.dart' as bip39;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:web3dart/web3dart.dart';

import '../config/network.dart';

/// Pure key logic: recovery phrase -> private key -> address.
/// Nothing here touches the network or storage, so it is easy to test.
class WalletKeys {
  /// A new 12-word recovery phrase (128 bits of entropy, BIP39).
  static String generateMnemonic() => bip39.generateMnemonic(strength: 128);

  /// Lower-cases, trims and collapses spaces so pasted phrases still work.
  static String normalize(String phrase) =>
      phrase.trim().toLowerCase().split(RegExp(r'\s+')).join(' ');

  static bool isValidMnemonic(String phrase) {
    final p = normalize(phrase);
    return p.split(' ').length == 12 && bip39.validateMnemonic(p);
  }

  static EthPrivateKey privateKeyFromMnemonic(String phrase) {
    final seed = bip39.mnemonicToSeed(normalize(phrase));
    final node = bip32.BIP32
        .fromSeed(Uint8List.fromList(seed))
        .derivePath(NetworkConfig.derivationPath);
    return EthPrivateKey(Uint8List.fromList(node.privateKey!));
  }

  static String addressFromMnemonic(String phrase) =>
      privateKeyFromMnemonic(phrase).address.hexEip55;

  /// Picks [count] distinct word positions (0-based) for the confirm step.
  static List<int> pickConfirmPositions({int count = 3, Random? random}) {
    final r = random ?? Random.secure();
    final positions = List<int>.generate(12, (i) => i)..shuffle(r);
    return (positions.take(count).toList()..sort());
  }
}

/// Keeps the recovery phrase on this device only, in the platform's
/// secure storage (Keychain on iOS, Keystore-backed on Android,
/// encrypted browser storage on web).
class WalletStore {
  WalletStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const _mnemonicKey = 'wallet_mnemonic_v1';
  final FlutterSecureStorage _storage;

  Future<bool> hasWallet() async =>
      (await _storage.read(key: _mnemonicKey)) != null;

  Future<String?> readMnemonic() => _storage.read(key: _mnemonicKey);

  Future<void> saveMnemonic(String phrase) =>
      _storage.write(key: _mnemonicKey, value: WalletKeys.normalize(phrase));

  /// Removes the wallet from this device. Funds stay on the blockchain and
  /// can be restored with the recovery phrase.
  Future<void> deleteWallet() => _storage.delete(key: _mnemonicKey);
}
