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
- Send USDC: enter an address and amount, see the network fee, then confirm.
  The app signs only when you press Send on the confirm screen, then waits for
  the network to confirm and links the transaction on the explorer
- Address checks before sending: wrong length, a typo in a checksummed address,
  your own address, the zero address and the USDC contract itself are all refused
- Remove wallet from device (with a warning)
- Add money and Withdraw buttons are placeholders for later versions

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

- Sending pays the network fee in POL, so the wallet needs a little test POL.

- Web storage is weaker than a phone's secure chip. Treat the web version as a
  convenience, and keep larger amounts on the phone.
- No PIN or fingerprint lock yet.
- One account per phrase for now.

## Next

1. App lock with PIN or fingerprint (also before sending)
2. Transaction history
3. Scan a QR code to fill the To address
4. Add money in INR through an on-ramp partner (for example Transak)
5. Withdraw
