import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/network.dart';
import '../services/chain_service.dart';
import '../services/wallet_service.dart';
import '../widgets/centered_page.dart';
import 'receive_screen.dart';
import 'send_screen.dart';
import 'welcome_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.address,
    this.chain,
  });

  final WalletStore store;
  final String address;
  final ChainService? chain;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ChainService _chain = widget.chain ?? ChainService();
  Balances? _balances;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    if (widget.chain == null) _chain.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final b = await _chain.getBalances(widget.address);
      if (!mounted) return;
      setState(() => _balances = b);
    } catch (e) {
      if (!mounted) return;
      setState(() =>
          _error = 'Couldn\'t load your balance. Pull down to try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _shortAddress =>
      '${widget.address.substring(0, 6)}…${widget.address.substring(widget.address.length - 4)}';

  void _comingSoon(String what) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$what is coming in the next version.')),
    );
  }

  Future<void> _openSend() async {
    final sent = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => SendScreen(
        store: widget.store,
        address: widget.address,
        chain: _chain,
        balances: _balances,
      ),
    ));
    if (sent == true && mounted) _refresh();
  }

  Future<void> _removeWallet() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove wallet from this device?'),
        content: const Text(
          'Your money stays on the blockchain, but you will need your '
          '12-word recovery phrase to get back in. Without it, it is gone for good.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true) return;
    await widget.store.deleteWallet();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => WelcomeScreen(store: widget.store)),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wallet'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'remove') _removeWallet();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: 'remove', child: Text('Remove wallet from device')),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: CenteredPage(
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Card(
                color: scheme.primary,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('USDC balance',
                          style: theme.textTheme.titleSmall
                              ?.copyWith(color: scheme.onPrimary)),
                      const SizedBox(height: 8),
                      if (_loading && _balances == null)
                        SizedBox(
                          height: 40,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: CircularProgressIndicator(
                                color: scheme.onPrimary),
                          ),
                        )
                      else
                        Text(
                          _balances == null ? '—' : '\$${_balances!.usdcText}',
                          key: const Key('usdcBalance'),
                          style: theme.textTheme.displaySmall
                              ?.copyWith(color: scheme.onPrimary),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        _balances == null
                            ? NetworkConfig.name
                            : '${_balances!.nativeText} ${NetworkConfig.nativeSymbol} for fees · ${NetworkConfig.name}',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.onPrimary),
                      ),
                    ],
                  ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(_error!, style: TextStyle(color: scheme.error)),
                ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.account_circle_outlined),
                title: const Text('Your address'),
                subtitle: Text(_shortAddress, key: const Key('shortAddress')),
                trailing: IconButton(
                  tooltip: 'Copy address',
                  icon: const Icon(Icons.copy),
                  onPressed: () async {
                    await Clipboard.setData(
                        ClipboardData(text: widget.address));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Address copied')));
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _Action(
                    icon: Icons.qr_code,
                    label: 'Receive',
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ReceiveScreen(address: widget.address),
                    )),
                  ),
                  _Action(
                      icon: Icons.add,
                      label: 'Add money',
                      onTap: () => _comingSoon('Adding money')),
                  _Action(
                      icon: Icons.arrow_upward,
                      label: 'Send',
                      onTap: _openSend),
                  _Action(
                      icon: Icons.account_balance,
                      label: 'Withdraw',
                      onTap: () => _comingSoon('Withdrawing')),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'This is a test network. Get free test USDC from faucet.circle.com '
                '(choose Polygon PoS Amoy) and test POL from faucet.polygon.technology.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                child: Icon(icon, color: scheme.onPrimaryContainer),
              ),
              const SizedBox(height: 6),
              Text(label, style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
        ),
      ),
    );
  }
}
