// "Denúncia" em Minha Conta: contato do Biko, campos obrigatórios e envio.
import 'package:biko_mobile/core/errors/app_exception.dart';
import 'package:biko_mobile/core/theme/app_theme.dart';
import 'package:biko_mobile/data/models/user_role.dart';
import 'package:biko_mobile/data/remote/report_service.dart';
import 'package:biko_mobile/features/account/views/report_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeReportService implements ReportService {
  final sent = <Map<String, String>>[];
  AppException? fail;

  @override
  Future<String> send({required String complaint, required String reported, required String period}) async {
    if (fail case final e?) throw e;
    sent.add({'complaint': complaint, 'reported': reported, 'period': period});
    return 'Denúncia enviada.';
  }
}

Future<_FakeReportService> _open(WidgetTester tester, UserRole role) async {
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final service = _FakeReportService();
  await tester.pumpWidget(
    Provider<ReportService>.value(
      value: service,
      child: MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReportScreen(role: role))),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return service;
}

void main() {
  testWidgets('mostra o e-mail e o telefone do Biko', (tester) async {
    await _open(tester, UserRole.cliente);
    expect(find.text('biko@biko.com.br'), findsOneWidget);
    expect(find.text('(47) 99999-9999'), findsOneWidget);
    expect(find.text('Qual o prestador?'), findsOneWidget);
  });

  testWidgets('não envia sem reclamação, prestador e período', (tester) async {
    final service = await _open(tester, UserRole.cliente);
    await tester.tap(find.text('Enviar denúncia'));
    await tester.pump();
    expect(find.textContaining('Conte o que aconteceu'), findsOneWidget);
    expect(find.text('Informe qual foi o prestador.'), findsOneWidget);
    expect(find.text('Escolha mais ou menos quando aconteceu.'), findsOneWidget);
    expect(service.sent, isEmpty);
  });

  testWidgets('envia com período aproximado e volta para a conta', (tester) async {
    final service = await _open(tester, UserRole.prestador);
    expect(find.text('Quem você quer denunciar?'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('report-complaint')), 'Cliente não pagou o serviço combinado.');
    await tester.enterText(find.byKey(const Key('report-reported')), 'Maria');
    await tester.tap(find.text('No mês passado'));
    await tester.tap(find.text('Enviar denúncia'));
    await tester.pumpAndSettle();
    expect(service.sent.single, {'complaint': 'Cliente não pagou o serviço combinado.', 'reported': 'Maria', 'period': 'No mês passado'});
    expect(find.text('abrir'), findsOneWidget);
  });

  testWidgets('erro do servidor aparece na tela', (tester) async {
    final service = await _open(tester, UserRole.cliente);
    service.fail = const AppException(AppErrorKind.network, 'Sem conexão com o servidor.');
    await tester.enterText(find.byKey(const Key('report-complaint')), 'Não apareceu no dia marcado.');
    await tester.enterText(find.byKey(const Key('report-reported')), 'João');
    await tester.tap(find.text('Não lembro'));
    await tester.tap(find.text('Enviar denúncia'));
    await tester.pumpAndSettle();
    expect(find.text('Sem conexão com o servidor.'), findsOneWidget);
  });
}
