import '../../core/errors/app_exception.dart';
import '../local/token_storage.dart';
import '../models/user_model.dart';
import '../models/user_role.dart';
import '../remote/auth_service.dart';
import '../remote/google_auth.dart';

/// Junta a API (AuthService) com o armazenamento seguro do token.
class AuthRepository {
  AuthRepository({required AuthService service, required TokenStorage tokens, GoogleAuth? google})
      : _service = service,
        _tokens = tokens,
        _google = google ?? GoogleSignInAuth();

  final AuthService _service;
  final TokenStorage _tokens;
  final GoogleAuth _google;

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final result = await _service.login(email: email, password: password);
    await _tokens.save(result.token);
    return result.user;
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    required bool acceptedTerms,
    String? phone,
    String? cpf,
    ProfessionalCheck? professional,
  }) async {
    final result = await _service.register(
      name: name,
      email: email,
      password: password,
      role: role,
      acceptedTerms: acceptedTerms,
      phone: phone,
      cpf: cpf,
      professional: professional,
    );
    await _tokens.save(result.token);
    return result.user;
  }

  /// Token do Google guardado quando o servidor pediu o aceite dos Termos (conta nova):
  /// depois do aceite ele é reaproveitado, sem abrir a escolha de conta de novo.
  String? _pendingGoogleToken;

  /// Entrar com Google. Devolve null se a pessoa fechou a escolha de conta.
  /// Conta nova sem [acceptedTerms]: o servidor responde com erro no campo `terms`
  /// (veja [needsTerms]); a tela mostra os Termos, pede o CPF e chama de novo com [acceptedTerms] e [cpf].
  Future<UserModel?> loginWithGoogle({bool provider = false, bool acceptedTerms = false, String? cpf}) async {
    var idToken = acceptedTerms ? _pendingGoogleToken : null;
    _pendingGoogleToken = null;
    if (idToken == null) {
      final config = await _service.googleConfig();
      final clientId = config.clientId;
      if (!config.enabled || clientId == null || clientId.isEmpty) {
        throw const AppException(AppErrorKind.unknown, 'O login com Google ainda não foi ativado no servidor. Use e-mail e senha.');
      }
      idToken = await _google.idToken(serverClientId: clientId);
      if (idToken == null) return null;
    }
    try {
      final result = await _service.loginWithGoogle(idToken: idToken, provider: provider, acceptedTerms: acceptedTerms, cpf: cpf);
      await _tokens.save(result.token);
      return result.user;
    } on AppException catch (e) {
      if (needsTerms(e)) _pendingGoogleToken = idToken;
      rethrow;
    }
  }

  /// O servidor recusou porque a conta é nova e os Termos de Serviço não foram aceitos.
  static bool needsTerms(AppException e) => e.fields.containsKey('terms');

  /// Ao abrir o app: devolve o usuário se o token salvo ainda vale, ou null.
  /// Erros de rede são repassados (o token é mantido para tentar de novo).
  Future<UserModel?> restoreSession() async {
    if (await _tokens.read() == null) return null;
    try {
      return await _service.me();
    } on AppException catch (e) {
      if (e.kind == AppErrorKind.unauthorized ||
          e.kind == AppErrorKind.forbidden) {
        await _tokens.clear();
        return null;
      }
      rethrow;
    }
  }

  /// Sai mesmo sem internet: o token local é apagado de qualquer forma.
  Future<void> logout() async {
    try {
      await _service.logout();
    } on AppException {
      // Sessão já inválida no servidor ou sem conexão: segue com a limpeza local.
    } finally {
      await _tokens.clear();
      await _google.signOut();
    }
  }

  Future<void> clearLocalSession() => _tokens.clear();
}
