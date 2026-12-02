import '../../core/network/api_client.dart';
import '../../core/utils/json_reader.dart';
import '../models/dashboard_models.dart';
import '../models/order_model.dart';
import '../models/paged.dart';

/// Proposta de valor ("Negociar"): quanto pagar e o que precisa ser feito.
class PriceProposal {
  const PriceProposal({required this.value, this.description = ''});

  final double value;
  final String description;

  Map<String, Object> toJson() => {'valor': value, if (description.trim().isNotEmpty) 'descricao': description.trim()};
}

enum NegotiationAction {
  propor('propor'),
  contrapropor('contrapropor'),
  aceitar('aceitar'),
  recusar('recusar');

  const NegotiationAction(this.apiValue);

  final String apiValue;
}

/// Pedidos/agendamentos e painel do prestador.
class OrderService {
  const OrderService(this._api);

  final ApiClient _api;

  Future<Paged<OrderModel>> list({OrderStatus? status, int offset = 0, int? limit}) => _api.get(
        '/api/orders',
        (json) => Paged.fromJson(json, 'orders', OrderModel.fromJson),
        query: {
          if (status != null) 'status': status.apiValue,
          if (offset > 0) 'offset': offset,
          'limit': ?limit,
        },
      );

  /// Avaliação do cliente depois do serviço concluído (1 a 5 estrelas).
  Future<void> review(int id, {required int stars, String comment = ''}) => _api.post<void>(
        '/api/orders/$id/avaliacao',
        (_) {},
        body: {'nota': stars, 'comentario': comment.trim()},
      );

  /// Pedido com o histórico de status.
  Future<OrderModel> detail(int id) => _api.get(
        '/api/orders/$id',
        (json) => OrderModel.fromJson(readMap(json, 'order')),
      );

  Future<OrderModel> create({
    required int serviceId,
    required String date,
    required String time,
    required String address,
    required String notes,
    PriceProposal? proposal,
  }) =>
      _api.post(
        '/api/orders',
        (json) => OrderModel.fromJson(readMap(json, 'order')),
        body: {
          'service_id': serviceId,
          'date': date,
          'time': time,
          'address': address.trim(),
          'notes': notes.trim(),
          if (proposal != null) 'proposta': proposal.toJson(),
        },
      );

  /// Negociação de valor: propor (cliente, pedido pendente), contrapropor, aceitar ou recusar.
  Future<OrderModel> negotiate(int id, NegotiationAction action, {PriceProposal? proposal, String? reason}) => _api.post(
        '/api/orders/$id/negociacao',
        (json) => OrderModel.fromJson(readMap(json, 'order')),
        body: {
          'acao': action.apiValue,
          ...?proposal?.toJson(),
          if (reason != null && reason.trim().isNotEmpty) 'motivo': reason.trim(),
        },
      );

  Future<OrderModel> changeStatus(int id, OrderAction action, {String? reason, int? minutes}) => _api.post(
        '/api/orders/$id/status',
        (json) => OrderModel.fromJson(readMap(json, 'order')),
        body: {
          'action': action.apiValue,
          if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
          'minutes': ?minutes,
        },
      );

  Future<ProviderPanel> providerPanel() =>
      _api.get('/api/prestador/painel', ProviderPanel.fromJson);
}
