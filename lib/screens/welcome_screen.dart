import 'package:flutter/material.dart';

import '../services/wallet_service.dart';
import '../widgets/centered_page.dart';
import 'create_wallet_screen.dart';
import 'import_wallet_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.store});

  final WalletStore store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: CenteredPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            Icon(Icons.account_balance_wallet_rounded,
                size: 72, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('USDC Wallet',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'Hold and send USDC. Your keys stay on your device, '
              'and only you can move your money.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const Spacer(),
            FilledButton(
              key: const Key('createWallet'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => CreateWalletScreen(store: store),
              )),
              child: const Text('Create a new wallet'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              key: const Key('importWallet'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ImportWalletScreen(store: store),
              )),
              child: const Text('I already have a recovery phrase'),
            ),
            const SizedBox(height: 8),
            Text('Test network only. No real money.',
                textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
