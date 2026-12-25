import 'package:flutter/material.dart';

import '../services/wallet_service.dart';
import '../widgets/centered_page.dart';
import 'home_screen.dart';

/// Step 2 of creating a wallet: the user types back 3 of the 12 words,
/// so we know they wrote the phrase down before we save the wallet.
class ConfirmPhraseScreen extends StatefulWidget {
  const ConfirmPhraseScreen({
    super.key,
    required this.store,
    required this.mnemonic,
    this.positions,
  });

  final WalletStore store;
  final String mnemonic;

  /// Word positions to ask for (0-based). Picked at random if null.
  final List<int>? positions;

  @override
  State<ConfirmPhraseScreen> createState() => _ConfirmPhraseScreenState();
}

class _ConfirmPhraseScreenState extends State<ConfirmPhraseScreen> {
  late final List<int> _positions =
      widget.positions ?? WalletKeys.pickConfirmPositions();
  late final List<TextEditingController> _controllers =
      List.generate(_positions.length, (_) => TextEditingController());
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _confirm() async {
    final words = widget.mnemonic.split(' ');
    for (var i = 0; i < _positions.length; i++) {
      if (_controllers[i].text.trim().toLowerCase() != words[_positions[i]]) {
        setState(() => _error =
            'Word #${_positions[i] + 1} doesn\'t match. Check your written copy.');
        return;
      }
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    await widget.store.saveMnemonic(widget.mnemonic);
    final address = WalletKeys.addressFromMnemonic(widget.mnemonic);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => HomeScreen(store: widget.store, address: address),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm your phrase')),
      body: CenteredPage(
        child: ListView(
          children: [
            Text('Type these words from your recovery phrase.',
                style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            for (var i = 0; i < _positions.length; i++) ...[
              TextField(
                key: Key('confirmWord$i'),
                controller: _controllers[i],
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Word #${_positions[i] + 1}',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(_error!,
                    style: TextStyle(color: theme.colorScheme.error)),
              ),
            FilledButton(
              key: const Key('confirmButton'),
              onPressed: _saving ? null : _confirm,
              child: const Text('Create wallet'),
            ),
          ],
        ),
      ),
    );
  }
}
