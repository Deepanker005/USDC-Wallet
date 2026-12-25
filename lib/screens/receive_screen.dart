import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../config/network.dart';
import '../widgets/centered_page.dart';

class ReceiveScreen extends StatelessWidget {
  const ReceiveScreen({super.key, required this.address});

  final String address;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Receive USDC')),
      body: CenteredPage(
        child: ListView(
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: QrImageView(
                  key: const Key('addressQr'),
                  data: address,
                  size: 240,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SelectableText(address,
                key: const Key('fullAddress'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.copy),
              label: const Text('Copy address'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: address));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Address copied')));
              },
            ),
            const SizedBox(height: 16),
            Card(
              color: theme.colorScheme.secondaryContainer,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Only send USDC on ${NetworkConfig.name} to this address. '
                  'Tokens sent on another network may be lost.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
