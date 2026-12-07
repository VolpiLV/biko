import '../../../core/errors/app_exception.dart';
import '../../../core/viewmodel/base_view_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import 'session_view_model.dart';

class LoginViewModel extends BaseViewModel {
  LoginViewModel(this._repository, this._session);

  final AuthRepository _repository;
  final SessionViewModel _session;

  bool _loading = false;
  String? _errorMessage;

  bool get loading => _loading;
  String? get errorMessage => _errorMessage;

  Future<void> submit({required String email, required String password}) async {
    if (_loading) return;
    _loading = true;
    _errorMessage = null;
    notify();
    try {
      final user = await _repository.login(
        email: email.trim().toLowerCase(),
        password: password,
      );
      _session.signIn(user);
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _loading = false;
      notify();
    }
  }

  /// Botão Google. [provider]: está na Área do Prestador.
  /// Conta nova: chama [confirmTerms] (a tela mostra os Termos de Serviço e pede o CPF); só cria a
  /// conta se ele devolver o CPF (null = desistiu). Sem [confirmTerms], mostra o aviso do servidor.
  Future<void> google({bool provider = false, Future<String?> Function()? confirmTerms}) async {
    if (_loading) return;
    _loading = true;
    _errorMessage = null;
    notify();
    try {
      final user = await _loginWithGoogle(provider: provider, confirmTerms: confirmTerms);
      if (user != null) _session.signIn(user); // null = fechou a escolha de conta ou não aceitou os Termos
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _loading = false;
      notify();
    }
  }

  Future<UserModel?> _loginWithGoogle({required bool provider, Future<String?> Function()? confirmTerms}) async {
    try {
      return await _repository.loginWithGoogle(provider: provider);
    } on AppException catch (e) {
      if (confirmTerms == null || !AuthRepository.needsTerms(e)) rethrow;
      final cpf = await confirmTerms();
      if (cpf == null) return null; // não aceitou: fica no login, sem criar conta
      return _repository.loginWithGoogle(provider: provider, acceptedTerms: true, cpf: cpf);
    }
  }
}
