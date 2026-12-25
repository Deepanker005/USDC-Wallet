import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/network.dart';
import '../services/chain_service.dart';
import '../services/wallet_service.dart';
import '../widgets/centered_page.dart';

enum _Stage { review, sending, pending, confirmed, failed, unknown }

/// Step 2 of sending: shows exactly what will be signed, and signs only
/// when the user presses "Send".
class ConfirmSendScreen extends StatefulWidget {
  const ConfirmSendScreen({
    super.key,
    required this.store,
    required this.chain,
    required this.quote,
  });

  final WalletStore store;
  final ChainService chain;
  final SendQuote quote;

  @override
  State<ConfirmSendScreen> createState() => _ConfirmSendScreenState();
}

class _ConfirmSendScreenState extends State<ConfirmSendScreen> {
  _Stage _stage = _Stage.review;
  String? _txHash;
  String? _error;

  Future<void> _send() async {
    setState(() {
      _stage = _Stage.sending;
      _error = null;
    });
    try {
      final phrase = await widget.store.readMnemonic();
      if (phrase == null) throw StateError('No wallet on this device');
      final key = WalletKeys.privateKeyFromMnemonic(phrase);
      final hash = await widget.chain.sendUsdc(key, widget.quote);
      if (!mounted) return;
      setState(() {
        _txHash = hash;
        _stage = _Stage.pending;
      });
      final ok = await widget.chain.waitForConfirmation(hash);
      if (!mounted) return;
      setState(() => _stage = switch (ok) {
            true => _Stage.confirmed,
            false => _Stage.failed,
            null => _Stage.unknown,
          });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = _Stage.review;
        _error = 'The send didn\'t go through, and no money left your wallet. '
            'Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final q = widget.quote;
    final done = _stage == _Stage.confirmed ||
        _stage == _Stage.failed ||
        _stage == _Stage.unknown;

    return PopScope(
      canPop: _stage != _Stage.sending && _stage != _Stage.pending,
      child: Scaffold(
        appBar: AppBar(
          title: Text(done ? 'Sent' : 'Confirm send'),
          automaticallyImplyLeading: _stage == _Stage.review,
        ),
        body: CenteredPage(
          child: ListView(
            children: [
              Center(
                child: Text('${q.amountText} USDC',
                    key: const Key('confirmAmount'),
                    style: theme.textTheme.displaySmall),
              ),
              const SizedBox(height: 20),
              _Row(label: 'To', value: q.to.hexEip55, valueKey: 'confirmTo'),
              _Row(
                label: 'Network fee (at most)',
                value: '${q.feeText} ${NetworkConfig.nativeSymbol}',
                valueKey: 'confirmFee',
              ),
              const _Row(label: 'Network', value: NetworkConfig.name),
              const SizedBox(height: 16),
              if (_stage == _Stage.review) ...[
                Card(
                  color: theme.colorScheme.errorContainer,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Check the address. Once sent, a transfer can\'t be undone or cancelled.',
                    ),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(_error!,
                        key: const Key('confirmError'),
                        style: TextStyle(color: theme.colorScheme.error)),
                  ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('confirmSend'),
                  onPressed: _send,
                  child: const Text('Send USDC'),
                ),
              ],
              if (_stage == _Stage.sending || _stage == _Stage.pending)
                Column(
                  children: [
                    const SizedBox(height: 8),
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(_stage == _Stage.sending
                        ? 'Signing and sending…'
                        : 'Sent. Waiting for the network to confirm…'),
                  ],
                ),
              if (done)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      _stage == _Stage.failed
                          ? Icons.error_outline
                          : Icons.check_circle_outline,
                      size: 56,
                      color: _stage == _Stage.failed
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      switch (_stage) {
                        _Stage.confirmed => 'Confirmed. The USDC has arrived.',
                        _Stage.failed =>
                          'The network rejected this transfer. Your USDC is still in your wallet, '
                              'though the fee may have been charged.',
                        _ =>
                          'Sent, but not confirmed yet. Check it on the explorer in a minute.',
                      },
                      key: const Key('sendResult'),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              if (_txHash != null) ...[
                const SizedBox(height: 16),
                Text('Transaction', style: theme.textTheme.labelMedium),
                Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        '${NetworkConfig.explorerUrl}/tx/$_txHash',
                        key: const Key('txLink'),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy link',
                      icon: const Icon(Icons.copy),
                      onPressed: () => Clipboard.setData(ClipboardData(
                          text: '${NetworkConfig.explorerUrl}/tx/$_txHash')),
                    ),
                  ],
                ),
              ],
              if (done) ...[
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('sendDone'),
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Done'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.valueKey});

  final String label;
  final String value;
  final String? valueKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          const SizedBox(height: 2),
          SelectableText(value,
              key: valueKey == null ? null : Key(valueKey!),
              style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
