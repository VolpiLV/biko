import '../../core/network/api_client.dart';
import '../../core/utils/json_reader.dart';
import '../models/auth_result.dart';
import '../models/user_model.dart';
import '../models/user_role.dart';

/// Verificação do Profissional (só no cadastro de prestador): CPF válido,
/// maior de 18 anos. O servidor confere de novo. (O aceite dos Termos de Serviço vai
/// em `acceptedTerms` do cadastro, igual para cliente e prestador.)
class ProfessionalCheck {
  const ProfessionalCheck({required this.cpf, required this.birthDate});

  final String cpf;

  /// "DD/MM/AAAA"
  final String birthDate;

  Map<String, Object> toJson() => {'cpf': cpf.replaceAll(RegExp(r'\D'), ''), 'birth_date': birthDate};
}

/// Resposta de GET /api/auth/google.
class GoogleConfig {
  const GoogleConfig({required this.enabled, this.clientId});

  final bool enabled;
  final String? clientId;

  factory GoogleConfig.fromJson(Map<String, dynamic> json) =>
      GoogleConfig(enabled: json['ligado'] == true, clientId: readStringOrNull(json, 'client_id'));
}

/// Endpoints de autenticação da API do Biko (server.js).
class AuthService {
  const AuthService(this._api);

  final ApiClient _api;

  Future<AuthResult> login({required String email, required String password}) =>
      _api.post(
        '/api/auth/login',
        AuthResult.fromJson,
        body: {'email': email, 'password': password},
      );

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    required bool acceptedTerms,
    String? phone,
    String? cpf,
    ProfessionalCheck? professional,
  }) =>
      _api.post(
        '/api/auth/register',
        AuthResult.fromJson,
        body: {
          'name': name,
          'email': email,
          'password': password,
          'role': role.apiValue,
          'terms': acceptedTerms,
          if (phone != null && phone.isNotEmpty) 'phone': phone,
          if (cpf != null && cpf.isNotEmpty) 'cpf': cpf.replaceAll(RegExp(r'\D'), ''),
          ...?professional?.toJson(),
        },
      );

  /// O login com Google está ligado no servidor? E qual Client ID (tipo Web) usar.
  Future<GoogleConfig> googleConfig() => _api.get('/api/auth/google', GoogleConfig.fromJson);

  /// Entra (ou cria a conta de cliente) com o ID token do Google.
  /// [provider]: veio da Área do Prestador (aí o servidor não cria conta nova sem o CPF).
  /// [acceptedTerms] e [cpf]: Termos aceitos e CPF informado (exigidos só quando a conta é nova).
  Future<AuthResult> loginWithGoogle({required String idToken, bool provider = false, bool acceptedTerms = false, String? cpf}) => _api.post(
        '/api/auth/google',
        AuthResult.fromJson,
        body: {'id_token': idToken, if (provider) 'role': UserRole.prestador.apiValue, if (acceptedTerms) 'terms': true, if (cpf != null && cpf.isNotEmpty) 'cpf': cpf.replaceAll(RegExp(r'\D'), '')},
      );

  Future<UserModel> me() => _api.get(
        '/api/auth/me',
        (json) => UserModel.fromJson(readMap(json, 'user')),
      );

  Future<void> logout() => _api.post<void>('/api/auth/logout', (_) {});
}
