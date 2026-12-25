import 'package:usdc_wallet/services/chain_service.dart';

Future<void> main(List<String> a) async {
  final c = ChainService();
  final b = await c.getBalances(a[0]);
  print('USDC ${b.usdcText}  POL ${b.nativeText}');
  c.dispose();
}
