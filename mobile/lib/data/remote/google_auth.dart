import 'package:google_sign_in/google_sign_in.dart';

import '../../core/errors/app_exception.dart';

/// Abre a escolha de conta Google do próprio Android e devolve o "ID token"
/// (o servidor confere esse token com o Google antes de deixar entrar).
abstract interface class GoogleAuth {
  /// null = a pessoa fechou a janela sem escolher conta.
  Future<String?> idToken({required String serverClientId});

  /// Esquece a conta escolhida (no logout), para a próxima vez perguntar de novo.
  Future<void> signOut();
}

class GoogleSignInAuth implements GoogleAuth {
  bool _ready = false;

  @override
  Future<String?> idToken({required String serverClientId}) async {
    final google = GoogleSignIn.instance;
    try {
      if (!_ready) {
        // serverClientId = "ID do cliente" do tipo Web: é para ele que o Google emite o token.
        await google.initialize(serverClientId: serverClientId);
        _ready = true;
      }
      if (!google.supportsAuthenticate()) {
        throw const AppException(AppErrorKind.unknown, 'Entrar com Google não funciona neste aparelho. Use e-mail e senha.');
      }
      final account = await google.authenticate();
      final token = account.authentication.idToken;
      if (token == null) throw const AppException(AppErrorKind.unknown, _generic);
      return token;
    } on GoogleSignInException catch (e) {
      return switch (e.code) {
        GoogleSignInExceptionCode.canceled || GoogleSignInExceptionCode.interrupted => null,
        // Normalmente: o app (pacote + SHA-1) não foi cadastrado no Google Cloud.
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          throw const AppException(
            AppErrorKind.unknown,
            'O Google ainda não reconhece este app. Confira o cadastro do app Android (pacote e SHA-1) no Google Cloud.',
          ),
        _ => throw const AppException(AppErrorKind.unknown, _generic),
      };
    }
  }

  @override
  Future<void> signOut() async {
    if (!_ready) return;
    try {
      await GoogleSignIn.instance.signOut();
    } on Object {
      // sair do Biko não depende disso
    }
  }

  static const _generic = 'Não foi possível entrar com o Google. Tente de novo.';
}
