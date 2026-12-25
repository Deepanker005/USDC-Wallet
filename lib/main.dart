import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/wallet_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(WalletApp(store: WalletStore()));
}

class WalletApp extends StatelessWidget {
  const WalletApp({super.key, required this.store});

  final WalletStore store;

  static const brandGreen = Color(0xFF16A34A);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'USDC Wallet',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: brandGreen),
        useMaterial3: true,
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      home: StartupGate(store: store),
    );
  }
}

/// Opens the home screen if a wallet is already on this device,
/// otherwise the welcome screen.
class StartupGate extends StatelessWidget {
  const StartupGate({super.key, required this.store});

  final WalletStore store;

  Future<String?> _loadAddress() async {
    final phrase = await store.readMnemonic();
    return phrase == null ? null : WalletKeys.addressFromMnemonic(phrase);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _loadAddress(),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final address = snap.data;
        if (address == null) return WelcomeScreen(store: store);
        return HomeScreen(store: store, address: address);
      },
    );
  }
}
