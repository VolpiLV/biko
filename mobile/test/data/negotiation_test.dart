// "Negociar valor": leitura da negociação que vem da API e conversão do valor digitado.
import 'package:biko_mobile/data/models/order_model.dart';
import 'package:biko_mobile/data/remote/order_service.dart';
import 'package:biko_mobile/features/orders/negotiation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'figma_features_test.dart' show orderJson;

void main() {
  group('parseMoney', () {
    test('aceita os jeitos comuns de digitar um valor', () {
      expect(parseMoney('300'), 300);
      expect(parseMoney('300,50'), 300.5);
      expect(parseMoney('300.5'), 300.5);
      expect(parseMoney('1.250,00'), 1250);
      expect(parseMoney('R\$ 4.500'), 4500);
    });

    test('recusa o que não é valor', () {
      expect(parseMoney(''), isNull);
      expect(parseMoney('abc'), isNull);
      expect(parseMoney('1,2,3'), isNull);
      expect(parseMoney('10,999'), isNull);
    });
  });

  group('OrderModel com negociação', () {
    test('pedido sem negociação: preço do anúncio = preço, nada negociando', () {
      final o = OrderModel.fromJson(orderJson());
      expect(o.negotiation, isNull);
      expect(o.negotiating, isFalse);
      expect(o.listPrice, o.price);
      expect(o.canNegotiate, isFalse);
    });

    test('proposta aberta do cliente, vez do prestador', () {
      final o = OrderModel.fromJson({
        ...orderJson(status: 'pendente'),
        'price': 4500,
        'list_price': 4500,
        'negotiation': {
          'status': 'aguardando_prestador',
          'offer': 300,
          'by': 'cliente',
          'description': 'Trocar só 5 telhas',
          'your_turn': true,
          'can_counter': true,
        },
      });
      final n = o.negotiation!;
      expect(o.negotiating, isTrue);
      expect(n.status, NegotiationStatus.waitingProvider);
      expect(n.offer, 300);
      expect(n.byClient, isTrue);
      expect(n.description, 'Trocar só 5 telhas');
      expect(n.yourTurn, isTrue);
      expect(o.listPrice, 4500);
    });

    test('proposta aceita: preço vira o combinado e a negociação fecha', () {
      final o = OrderModel.fromJson({
        ...orderJson(),
        'price': 350,
        'list_price': 4500,
        'negotiation': {'status': 'aceita', 'offer': 350, 'by': 'prestador'},
      });
      expect(o.negotiating, isFalse);
      expect(o.negotiation!.status, NegotiationStatus.accepted);
      expect(o.price, 350);
      expect(o.listPrice, 4500);
    });

    test('status desconhecido não quebra e não mostra botões', () {
      final n = Negotiation.fromJson({'status': 'novo_status', 'offer': 10, 'by': 'cliente'});
      expect(n.isOpen, isFalse);
    });
  });

  test('PriceProposal manda valor e descrição só quando preenchida', () {
    expect(const PriceProposal(value: 300, description: ' Trocar 5 telhas ').toJson(), {'valor': 300.0, 'descricao': 'Trocar 5 telhas'});
    expect(const PriceProposal(value: 120).toJson(), {'valor': 120.0});
  });
}
