import 'package:flutter/material.dart';

import '../services/wallet_service.dart';
import '../widgets/centered_page.dart';
import 'home_screen.dart';

class ImportWalletScreen extends StatefulWidget {
  const ImportWalletScreen({super.key, required this.store});

  final WalletStore store;

  @override
  State<ImportWalletScreen> createState() => _ImportWalletScreenState();
}

class _ImportWalletScreenState extends State<ImportWalletScreen> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _import() async {
    final phrase = WalletKeys.normalize(_controller.text);
    if (!WalletKeys.isValidMnemonic(phrase)) {
      setState(() => _error =
          'That isn\'t a valid 12-word recovery phrase. Check the spelling and order.');
      return;
    }
    await widget.store.saveMnemonic(phrase);
    final address = WalletKeys.addressFromMnemonic(phrase);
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
    return Scaffold(
      appBar: AppBar(title: const Text('Import wallet')),
      body: CenteredPage(
        child: ListView(
          children: [
            const Text(
                'Enter your 12-word recovery phrase, with spaces between words.'),
            const SizedBox(height: 16),
            TextField(
              key: const Key('importField'),
              controller: _controller,
              minLines: 3,
              maxLines: 4,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: 'word1 word2 word3 ...',
                errorText: _error,
                errorMaxLines: 2,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('importButton'),
              onPressed: _import,
              child: const Text('Import'),
            ),
          ],
        ),
      ),
    );
  }
}
