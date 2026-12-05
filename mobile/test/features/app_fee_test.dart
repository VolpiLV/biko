// Taxa de uso do app: 10% somados ao valor que o prestador cadastra.
import 'package:biko_mobile/core/theme/app_theme.dart';
import 'package:biko_mobile/data/models/catalog_models.dart';
import 'package:biko_mobile/features/services/views/services_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('conta da taxa: prestador R\$ 100 -> cliente R\$ 110', () {
    expect(AppFee.feeOn(100), 10);
    expect(AppFee.clientPrice(100), 110);
    expect(AppFee.clientPrice(95.5), 105.05);
    expect(AppFee.providerShare(110), 100);
    expect(AppFee.providerShare(132), 120);
  });

  test('serviço lê o valor do prestador; sem ele, calcula a partir do preço', () {
    final base = {
      'id': 1,
      'provider_id': 2,
      'provider_name': 'X',
      'title': 'T',
      'category': 'C',
      'price': 110,
      'duration_min': 60,
      'active': true,
    };
    expect(ServiceModel.fromJson({...base, 'provider_price': 100}).providerValue, 100);
    expect(ServiceModel.fromJson(base).providerValue, 100);
  });

  testWidgets('cadastro mostra o aviso dos 10% e a conta enquanto digita', (tester) async {
    final price = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: AppFeeNotice(controller: price)),
      ),
    );
    expect(find.text('Taxa de uso do aplicativo: 10%'), findsOneWidget);
    expect(find.textContaining('soma 10% deste valor como taxa de uso do aplicativo'), findsOneWidget);
    expect(find.text('O cliente vê'), findsNothing);

    price.text = '100,00';
    await tester.pump();
    expect(find.text('O cliente vê'), findsOneWidget);
    expect(find.text('R\$ 110,00'), findsOneWidget);
    expect(find.text('+ R\$ 10,00'), findsOneWidget);
    expect(find.text('R\$ 100,00'), findsOneWidget);
  });
}
