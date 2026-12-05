// Aba "Conversas" do admin: prestadores -> conversas do prestador -> conversa (só leitura).
import 'package:biko_mobile/core/theme/app_theme.dart';
import 'package:biko_mobile/data/models/chat_models.dart';
import 'package:biko_mobile/data/remote/admin_service.dart';
import 'package:biko_mobile/features/admin/views/admin_chats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

final _t = DateTime(2026, 12, 1, 9, 30).millisecondsSinceEpoch;

final _listJson = {
  'prestadores': [
    {
      'provider': {'id': 16, 'name': 'Josefino Marceneiro', 'role': 'prestador', 'specialty': 'Marceneiro', 'online': true},
      'conversas': 2,
      'mensagens': 5,
      'last': {'text': 'Você está chegando?', 'created_at': _t, 'from': 'cliente'},
    },
  ],
};

final _historyJson = {
  'provider': {'id': 16, 'name': 'Josefino Marceneiro', 'role': 'prestador', 'specialty': 'Marceneiro'},
  'conversas': [
    {
      'client': {'id': 30, 'name': 'Ana Cliente', 'role': 'cliente'},
      'messages': [
        {'id': 1, 'text': 'Você está chegando?', 'from': 'cliente', 'created_at': _t},
        {'id': 2, 'text': 'Sim, estou a caminho.', 'from': 'prestador', 'created_at': _t + 60000},
      ],
    },
    {
      'client': {'id': 31, 'name': 'Bruno Cliente', 'role': 'cliente'},
      'messages': [
        {'id': 3, 'text': 'Vai terminar outro dia?', 'from': 'cliente', 'created_at': _t - 86400000},
      ],
    },
  ],
};

class _FakeAdmin implements AdminService {
  @override
  Future<List<AdminProviderChats>> chatProviders() async => AdminProviderChats.listFromJson(_listJson);

  @override
  Future<AdminProviderHistory> providerChats(int providerId) async => AdminProviderHistory.fromJson(_historyJson);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  test('modelos leem a resposta do servidor', () {
    final p = AdminProviderChats.listFromJson(_listJson).single;
    expect(p.provider.name, 'Josefino Marceneiro');
    expect(p.conversations, 2);
    expect(p.lastFromProvider, isFalse);
    final h = AdminProviderHistory.fromJson(_historyJson);
    expect(h.conversations.first.messages.last.fromProvider, isTrue);
    expect(h.conversations.first.last.text, 'Sim, estou a caminho.');
  });

  testWidgets('admin abre o prestador e lê a conversa com o cliente', (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Provider<AdminService>.value(
        value: _FakeAdmin(),
        child: MaterialApp(theme: AppTheme.light, home: const Scaffold(body: AdminChatsTab())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Josefino Marceneiro'), findsOneWidget);
    expect(find.textContaining('2 conversas'), findsOneWidget);

    await tester.tap(find.text('Josefino Marceneiro'));
    await tester.pumpAndSettle();
    expect(find.text('Ana Cliente'), findsOneWidget);
    expect(find.text('Bruno Cliente'), findsOneWidget);
    expect(find.text('Conversou com 2 clientes'), findsOneWidget);

    await tester.tap(find.text('Ana Cliente'));
    await tester.pumpAndSettle();
    expect(find.text('Você está chegando?'), findsOneWidget);
    expect(find.text('Sim, estou a caminho.'), findsOneWidget);
    expect(find.textContaining('Somente leitura'), findsOneWidget);
    expect(find.byType(TextField), findsNothing); // admin não escreve
  });
}
