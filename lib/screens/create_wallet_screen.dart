import 'package:flutter/material.dart';

import '../services/wallet_service.dart';
import '../widgets/centered_page.dart';
import '../widgets/phrase_grid.dart';
import 'confirm_phrase_screen.dart';

/// Step 1 of creating a wallet: show the new 12-word recovery phrase.
class CreateWalletScreen extends StatefulWidget {
  const CreateWalletScreen({super.key, required this.store});

  final WalletStore store;

  @override
  State<CreateWalletScreen> createState() => _CreateWalletScreenState();
}

class _CreateWalletScreenState extends State<CreateWalletScreen> {
  late final String _mnemonic = WalletKeys.generateMnemonic();
  bool _savedIt = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final words = _mnemonic.split(' ');
    return Scaffold(
      appBar: AppBar(title: const Text('Your recovery phrase')),
      body: CenteredPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Write these 12 words down in order and keep them somewhere safe. '
              'They are the only way to get your wallet back if you lose this device.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            Expanded(
                child: SingleChildScrollView(child: PhraseGrid(words: words))),
            Card(
              color: theme.colorScheme.errorContainer,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Never share these words. Anyone who has them can take your money.',
                ),
              ),
            ),
            CheckboxListTile(
              key: const Key('savedCheckbox'),
              contentPadding: EdgeInsets.zero,
              value: _savedIt,
              onChanged: (v) => setState(() => _savedIt = v ?? false),
              title: const Text("I've written my recovery phrase down"),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            FilledButton(
              key: const Key('continueToConfirm'),
              onPressed: _savedIt
                  ? () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ConfirmPhraseScreen(
                          store: widget.store,
                          mnemonic: _mnemonic,
                        ),
                      ))
                  : null,
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );
  }
}
