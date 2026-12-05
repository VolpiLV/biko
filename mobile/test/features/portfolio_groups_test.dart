// Portfólio separado por atividade: cada foto vai para o grupo do serviço que ela mostra.
import 'package:biko_mobile/data/models/provider_models.dart';
import 'package:biko_mobile/features/client/views/provider_public_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lê atividade e crédito da foto', () {
    final f = PortfolioPhoto.fromJson({'id': 1, 'url': '/api/portfolio/1/foto', 'atividade': 'Formatação', 'credito': 'Foto: X · CC BY 2.0'});
    expect(f.activity, 'Formatação');
    expect(f.credit, 'Foto: X · CC BY 2.0');
    final sem = PortfolioPhoto.fromJson({'id': 2, 'url': '/api/portfolio/2/foto'});
    expect(sem.activity, isNull);
  });

  test('agrupa por atividade, na ordem em que aparecem; sem atividade fica por último', () {
    const fotos = [
      PortfolioPhoto(id: 1, url: 'a', activity: 'Formatação'),
      PortfolioPhoto(id: 2, url: 'b'),
      PortfolioPhoto(id: 3, url: 'c', activity: 'Manutenção de PCs'),
      PortfolioPhoto(id: 4, url: 'd', activity: 'Formatação'),
    ];
    final g = PortfolioGrid.groups(fotos);
    expect(g.keys.toList(), ['Formatação', 'Manutenção de PCs', null]);
    expect(g['Formatação']!.map((f) => f.id), [1, 4]);
    // a foto da manutenção não aparece na formatação
    expect(g['Formatação']!.any((f) => f.activity == 'Manutenção de PCs'), isFalse);
  });
}
