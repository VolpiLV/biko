import '../../core/network/api_client.dart';
import '../../core/utils/json_reader.dart';

/// "Denúncia" (Minha Conta): contato do Biko e envio da reclamação.
abstract final class ReportInfo {
  // Contato provisório: e-mail de exemplo e telefone fictício (trocar quando houver os oficiais).
  static const email = 'biko@biko.com.br';
  static const phone = '47999999999';
  static const phoneLabel = '(47) 99999-9999';

  /// Período aproximado (a pessoa nem sempre sabe a data exata). Igual à lista do servidor.
  static const periods = [
    'Hoje',
    'Nesta semana',
    'Na semana passada',
    'Neste mês',
    'No mês passado',
    'Há 2 a 3 meses',
    'Há mais de 3 meses',
    'Não lembro',
  ];

  static const minComplaint = 10;
}

class ReportService {
  const ReportService(this._api);

  final ApiClient _api;

  /// Envia a denúncia e devolve a mensagem de confirmação do servidor.
  Future<String> send({required String complaint, required String reported, required String period}) => _api.post(
        '/api/denuncias',
        (json) => readStringOrNull(json, 'mensagem') ?? 'Denúncia enviada.',
        body: {'reclamacao': complaint.trim(), 'denunciado': reported.trim(), 'periodo': period},
      );
}
