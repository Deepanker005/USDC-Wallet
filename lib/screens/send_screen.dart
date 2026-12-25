import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:web3dart/web3dart.dart';

import '../config/network.dart';
import '../services/chain_service.dart';
import '../services/wallet_service.dart';
import '../widgets/centered_page.dart';
import 'confirm_send_screen.dart';

/// Step 1 of sending: who to send to and how much.
/// Nothing is signed here; "Review" only fetches a fee estimate.
class SendScreen extends StatefulWidget {
  const SendScreen({
    super.key,
    required this.store,
    required this.address,
    required this.chain,
    this.balances,
  });

  final WalletStore store;
  final String address;
  final ChainService chain;
  final Balances? balances;

  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  final _toController = TextEditingController();
  final _amountController = TextEditingController();
  String? _toError;
  String? _amountError;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _toController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) _toController.text = text;
  }

  void _useMax() {
    final b = widget.balances;
    if (b == null) return;
    _amountController.text = formatUnits(
            b.usdc, NetworkConfig.usdcDecimals, NetworkConfig.usdcDecimals)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  Future<void> _review() async {
    final recipient =
        parseRecipient(_toController.text, ownAddress: widget.address);
    final amount =
        parseUnits(_amountController.text, NetworkConfig.usdcDecimals);
    setState(() {
      _toError = recipient.error;
      _amountError = amount == null
          ? 'Enter an amount above 0, with up to ${NetworkConfig.usdcDecimals} decimal places'
          : null;
      _error = null;
    });
    if (recipient.address == null || amount == null) return;

    setState(() => _loading = true);
    try {
      final quote = await widget.chain.quoteUsdcTransfer(
        from: EthereumAddress.fromHex(widget.address),
        to: recipient.address!,
        amount: amount,
      );
      if (!mounted) return;
      if (!quote.enoughUsdc) {
        setState(() => _amountError =
            'You have ${quote.balances.usdcText} USDC, which is less than this.');
        return;
      }
      if (!quote.enoughForFee) {
        setState(() => _error =
            'You need about ${quote.feeText} ${NetworkConfig.nativeSymbol} for the network fee, '
                'and you have ${quote.balances.nativeText}. Get free test POL from faucet.polygon.technology.');
        return;
      }
      final sent = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => ConfirmSendScreen(
          store: widget.store,
          chain: widget.chain,
          quote: quote,
        ),
      ));
      if (sent == true && mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error =
          'Couldn\'t get a fee estimate. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final b = widget.balances;
    return Scaffold(
      appBar: AppBar(title: const Text('Send USDC')),
      body: CenteredPage(
        child: ListView(
          children: [
            TextField(
              key: const Key('sendTo'),
              controller: _toController,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'To address',
                hintText: '0x...',
                border: const OutlineInputBorder(),
                errorText: _toError,
                errorMaxLines: 3,
                suffixIcon: IconButton(
                  tooltip: 'Paste',
                  icon: const Icon(Icons.content_paste),
                  onPressed: _paste,
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('sendAmount'),
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Amount (USDC)',
                border: const OutlineInputBorder(),
                errorText: _amountError,
                errorMaxLines: 3,
                suffixIcon: b == null
                    ? null
                    : TextButton(onPressed: _useMax, child: const Text('Max')),
              ),
            ),
            if (b != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Available: ${b.usdcText} USDC · ${b.nativeText} ${NetworkConfig.nativeSymbol} for fees',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error!,
                    key: const Key('sendError'),
                    style: TextStyle(color: theme.colorScheme.error)),
              ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('reviewSend'),
              onPressed: _loading ? null : _review,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Review'),
            ),
            const SizedBox(height: 12),
            Text('Only send to addresses on ${NetworkConfig.name}.',
                textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
