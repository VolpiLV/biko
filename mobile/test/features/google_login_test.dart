// "Entrar com Google": escolha de conta -> ID token -> servidor -> sessão.
import 'dart:async';

import 'package:biko_mobile/core/errors/app_exception.dart';
import 'package:biko_mobile/data/remote/auth_service.dart';
import 'package:biko_mobile/data/repositories/auth_repository.dart';
import 'package:biko_mobile/features/auth/viewmodels/login_view_model.dart';
import 'package:biko_mobile/features/auth/viewmodels/session_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeAuthService service;
  late InMemoryTokenStorage tokens;
  late FakeGoogleAuth google;
  late AuthRepository repository;
  late StreamController<void> unauthorized;
  late SessionViewModel session;
  late LoginViewModel login;

  setUp(() {
    service = FakeAuthService();
    tokens = InMemoryTokenStorage();
    google = FakeGoogleAuth();
    repository = AuthRepository(service: service, tokens: tokens, google: google);
    unauthorized = StreamController<void>.broadcast();
    session = SessionViewModel(repository, unauthorized.stream);
    login = LoginViewModel(repository, session);
  });

  tearDown(() async {
    login.dispose();
    session.dispose();
    await unauthorized.close();
  });

  test('escolheu a conta: manda o token ao servidor, salva a sessão e entra', () async {
    await login.google();
    expect(google.lastClientId, 'web-123.apps.googleusercontent.com', reason: 'usa o Client ID que o servidor informou');
    expect(service.lastGoogleToken, 'google-id-token');
    expect(service.lastGoogleProvider, isFalse);
    expect(tokens.token, validToken);
    expect(session.user?.email, 'cliente@biko.com');
    expect(login.errorMessage, isNull);
    expect(login.loading, isFalse);
  });

  test('na Área do Prestador avisa o servidor (não cria conta sem CPF)', () async {
    await login.google(provider: true);
    expect(service.lastGoogleProvider, isTrue);
  });

  test('fechou a escolha de conta: fica no login, sem erro', () async {
    google.token = null;
    await login.google();
    expect(service.lastGoogleToken, isNull);
    expect(tokens.token, isNull);
    expect(session.user, isNull);
    expect(login.errorMessage, isNull);
  });

  test('servidor sem o Google ativado: mostra o aviso e nem abre a escolha de conta', () async {
    service.googleConfigResult = const GoogleConfig(enabled: false);
    await login.google();
    expect(google.calls, 0);
    expect(login.errorMessage, contains('ainda não foi ativado'));
    expect(session.user, isNull);
  });

  test('erro do servidor (ex.: prestador sem cadastro) aparece na tela', () async {
    service.googleError = const AppException(AppErrorKind.notFound, 'Cadastre-se como Profissional (precisa do CPF).');
    await login.google(provider: true);
    expect(login.errorMessage, contains('Cadastre-se como Profissional'));
    expect(tokens.token, isNull);
  });

  test('conta nova: mostra os Termos e pede o CPF; aceitou -> reaproveita o token, manda terms e entra', () async {
    service.googleNeedsTerms = true;
    var asked = 0;
    await login.google(confirmTerms: () async {
      asked++;
      return '529.982.247-25';
    });
    expect(asked, 1);
    expect(service.lastGoogleCpf, '529.982.247-25', reason: 'manda o CPF junto com o aceite');
    expect(google.calls, 1, reason: 'não abre a escolha de conta de novo');
    expect(service.googleCalls, 2);
    expect(service.lastGoogleTerms, isTrue);
    expect(session.user, isNotNull);
    expect(login.errorMessage, isNull);
  });

  test('conta nova: não aceitou os Termos -> fica no login, sem conta e sem erro', () async {
    service.googleNeedsTerms = true;
    await login.google(confirmTerms: () async => null);
    expect(service.googleCalls, 1);
    expect(session.user, isNull);
    expect(tokens.token, isNull);
    expect(login.errorMessage, isNull);
  });

  test('conta que já existe não pede os Termos', () async {
    var asked = 0;
    await login.google(confirmTerms: () async {
      asked++;
      return '529.982.247-25';
    });
    expect(asked, 0);
    expect(service.lastGoogleTerms, isFalse);
    expect(session.user, isNotNull);
  });

  test('logout também esquece a conta Google escolhida', () async {
    await login.google();
    await repository.logout();
    expect(google.signOuts, 1);
    expect(tokens.token, isNull);
  });

  test('GoogleConfig lê a resposta do servidor', () {
    final on = GoogleConfig.fromJson({'ligado': true, 'client_id': 'abc.apps.googleusercontent.com'});
    expect(on.enabled, isTrue);
    expect(on.clientId, 'abc.apps.googleusercontent.com');
    final off = GoogleConfig.fromJson({'ligado': false, 'client_id': null});
    expect(off.enabled, isFalse);
    expect(off.clientId, isNull);
  });
}
