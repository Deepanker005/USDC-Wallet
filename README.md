# USDC Wallet (v0.1)

A non-custodial USDC wallet for phone and web, built with Flutter. Each user holds
their own keys; the app never holds anyone's money.

**v0.1 runs on Polygon's Amoy test network only. No real money.**

## What works

- Create a wallet with a new 12-word recovery phrase (BIP39), then confirm 3 of the words
- Import an existing wallet from its 12-word phrase
- Phrase stored only on the device, in secure storage
- Home screen: USDC balance, POL balance for fees, wallet address with copy
- Receive screen: address as a QR code
- Remove wallet from device (with a warning)
- Add money, Send and Withdraw buttons are placeholders for the next version

## Run it

Install Flutter (3.50 or newer), then:

```bash
flutter pub get
flutter run -d chrome      # web
flutter run                # a connected Android phone or emulator
flutter test               # unit and widget tests
```

iOS needs a Mac with Xcode: `flutter run -d ios`.

Check a balance from the command line:

```bash
dart run tool/balance_check.dart 0xYourAddress
```

## Get test money

1. Create a wallet in the app and copy your address.
2. Test USDC: https://faucet.circle.com (pick Polygon PoS Amoy).
3. Test POL for fees: https://faucet.polygon.technology

## How it works

| Piece | Package / choice |
|---|---|
| Recovery phrase | `bip39` (12 words, 128-bit) |
| Key derivation | `bip32`, path `m/44'/60'/0'/0/0` (same address as MetaMask) |
| Address and chain calls | `web3dart` |
| Key storage | `flutter_secure_storage` (Keychain on iOS, Keystore on Android, encrypted storage on web) |
| QR code | `qr_flutter` |
| Network | Polygon Amoy, chain 80002, RPC `https://rpc-amoy.polygon.technology` |
| Test USDC | Circle's `0x41E94Eb019C0762f9Bfcf9Fb1E58725BfB0e7582` |

Network settings live in `lib/config/network.dart`.

## Known limits

- Web storage is weaker than a phone's secure chip. Treat the web version as a
  convenience, and keep larger amounts on the phone.
- No PIN or fingerprint lock yet.
- One account per phrase for now.

## Next

1. Send USDC (with fee estimate and a confirm screen)
2. App lock with PIN or fingerprint
3. Transaction history
4. Add money in INR through an on-ramp partner (for example Transak)
5. Withdraw
