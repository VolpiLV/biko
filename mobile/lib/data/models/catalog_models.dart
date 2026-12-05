import 'package:flutter/material.dart';

import '../../core/utils/json_reader.dart';

/// Categoria de serviço (`categoryList()` no server.js).
class CategoryModel {
  const CategoryModel({required this.name, required this.description, required this.total});

  final String name;
  final String description;

  /// Quantos serviços ativos existem na categoria.
  final int total;

  factory CategoryModel.fromJson(Map<String, dynamic> json) => CategoryModel(
        name: readString(json, 'nome'),
        description: readString(json, 'desc'),
        total: readInt(json, 'total'),
      );

  /// Ícone de cada categoria (mesmas do backend).
  static IconData iconFor(String category) => switch (category) {
        'Telhado & Reparador' => Icons.roofing_outlined,
        'Encanador' => Icons.plumbing_outlined,
        'Eletricista' => Icons.electrical_services_outlined,
        'Pintor' => Icons.format_paint_outlined,
        'Limpeza' => Icons.cleaning_services_outlined,
        'Jardinagem' => Icons.yard_outlined,
        'Barbeiro' => Icons.content_cut,
        'Marceneiro' => Icons.carpenter_outlined,
        'Instalador de Ar-condicionado' => Icons.ac_unit,
        'Técnico de Informática' => Icons.computer_outlined,
        'Pedreiro' => Icons.foundation,
        _ => Icons.handyman_outlined,
      };
}

/// Visual de cada categoria nas telas do Figma: emoji, nome curto do chip e fundo do ícone.
class CategoryStyle {
  const CategoryStyle(this.name, this.chip, this.emoji, this.background);

  final String name;
  final String chip;
  final String emoji;
  final Color background;

  static const List<CategoryStyle> all = [
    CategoryStyle('Telhado & Reparador', 'Telhados', '🏠', Color(0xFFFFF6DD)),
    CategoryStyle('Encanador', 'Hidráulica', '🔧', Color(0xFFE7F1FF)),
    CategoryStyle('Eletricista', 'Elétrica', '⚡', Color(0xFFFFF6DD)),
    CategoryStyle('Pintor', 'Pintura', '🎨', Color(0xFFF3E8FF)),
    CategoryStyle('Limpeza', 'Limpeza', '🧹', Color(0xFFE3F7EC)),
    CategoryStyle('Jardinagem', 'Jardim', '🌿', Color(0xFFE3F7EC)),
    CategoryStyle('Barbeiro', 'Barbearia', '💈', Color(0xFFF3E8FF)),
    CategoryStyle('Marceneiro', 'Marcenaria', '🪚', Color(0xFFFFF1E6)),
    CategoryStyle('Instalador de Ar-condicionado', 'Ar-condicionado', '❄️', Color(0xFFE7F1FF)),
    CategoryStyle('Técnico de Informática', 'Informática', '💻', Color(0xFFE7F1FF)),
    CategoryStyle('Pedreiro', 'Obras', '🧱', Color(0xFFFFF1E6)),
  ];

  static String emojiOf(String category) =>
      all.where((c) => c.name == category).map((c) => c.emoji).firstOrNull ?? '🛠️';
}

/// Serviço oferecido por um prestador (`serviceView` no server.js).
class ServiceModel {
  const ServiceModel({
    required this.id,
    required this.providerId,
    required this.providerName,
    required this.title,
    required this.category,
    required this.description,
    required this.price,
    required this.durationMin,
    required this.active,
    this.providerPhotoUrl,
    this.realStats,
    this.providerPrice,
    this.providerSpecialty,
    this.providerVerified = false,
    this.providerRating,
    this.providerReviews = 0,
    this.providerCity,
  });

  /// Dados do prestador que aparecem no cartão da busca.
  final String? providerSpecialty;
  final String? providerCity;
  final bool providerVerified;

  /// Média das avaliações (null = ainda sem avaliação, "Novo no Biko").
  final double? providerRating;
  final int providerReviews;

  /// Mesmo serviço com outro prestador (quando vem do perfil público, que não repete o nome).
  ServiceModel withProvider({required int id, required String name, String? photoUrl}) => ServiceModel(
        id: this.id,
        providerId: id,
        providerName: name,
        providerPhotoUrl: photoUrl,
        title: title,
        category: category,
        description: description,
        price: price,
        durationMin: durationMin,
        active: active,
      );

  final int id;
  final int providerId;
  final String providerName;
  final String? providerPhotoUrl;
  final String title;
  final String category;
  final String description;
  /// Preço que o cliente vê e paga (já com a taxa de uso do app).
  final double price;

  /// Valor que o prestador cadastrou (o que ele recebe). Vem nos serviços do próprio prestador.
  final double? providerPrice;
  final int durationMin;
  final bool active;

  /// O que o prestador recebe por este serviço (sem a taxa do app).
  double get providerValue => providerPrice ?? AppFee.providerShare(price);

  /// Só vem em /api/services/mine: tempo real medido nos atendimentos concluídos.
  final ServiceRealStats? realStats;

  factory ServiceModel.fromJson(Map<String, dynamic> json) => ServiceModel(
        id: readInt(json, 'id'),
        providerId: readInt(json, 'provider_id'),
        providerName: readString(json, 'provider_name'),
        providerPhotoUrl: readStringOrNull(json, 'provider_photo_url'),
        title: readString(json, 'title'),
        category: readString(json, 'category'),
        description: readStringOrNull(json, 'description') ?? '',
        price: readNum(json, 'price'),
        providerPrice: readNumOrNull(json, 'provider_price'),
        durationMin: readInt(json, 'duration_min'),
        active: readBool(json, 'active'),
        realStats: json['real_stats'] is Map<String, dynamic>
            ? ServiceRealStats.fromJson(json['real_stats'] as Map<String, dynamic>)
            : null,
        providerSpecialty: readStringOrNull(json, 'provider_specialty'),
        providerVerified: json['provider_verified'] == true,
        providerRating: readNumOrNull(json, 'provider_rating'),
        providerReviews: readNumOrNull(json, 'provider_reviews')?.round() ?? 0,
        providerCity: readStringOrNull(json, 'provider_city'),
      );

  /// Serviço como vem no perfil público do prestador (sem os campos do prestador).
  factory ServiceModel.fromProfile(Map<String, dynamic> json) => ServiceModel(
        id: readInt(json, 'id'),
        providerId: 0,
        providerName: '',
        title: readString(json, 'title'),
        category: readString(json, 'category'),
        description: '',
        price: readNum(json, 'price'),
        durationMin: readInt(json, 'duration_min'),
        active: true,
      );
}

/// Tempo real de um serviço (iniciar -> concluir). A sugestão é a mediana arredondada
/// para 15 min: o tempo típico, sem gordura (imprevistos ficam com "Preciso de mais tempo").
class ServiceRealStats {
  const ServiceRealStats({required this.count, this.medianMin, this.extendedCount = 0, this.suggestedMin});

  final int count;
  final int? medianMin;
  final int extendedCount;

  /// null quando ainda há poucos atendimentos (menos de 3).
  final int? suggestedMin;

  factory ServiceRealStats.fromJson(Map<String, dynamic> json) => ServiceRealStats(
        count: readNumOrNull(json, 'count')?.round() ?? 0,
        medianMin: readNumOrNull(json, 'median_min')?.round(),
        extendedCount: readNumOrNull(json, 'extended_count')?.round() ?? 0,
        suggestedMin: readNumOrNull(json, 'suggested_min')?.round(),
      );
}

/// Taxa de uso do aplicativo: 10% somados EM CIMA do valor que o prestador cadastra.
/// Ex.: o prestador quer receber R$ 100 -> o cliente vê R$ 110 -> R$ 10 ficam com o Biko.
/// (A mesma conta do servidor: `comTaxa` / `parteDoPrestador` em db.js.)
abstract final class AppFee {
  static const int percent = 10;

  static int _cents(double v) => (v * 100).round();

  /// Taxa do app sobre o valor do prestador.
  static double feeOn(double providerValue) => (_cents(providerValue) * percent / 100).round() / 100;

  /// Preço que o cliente vê para um valor de prestador.
  static double clientPrice(double providerValue) {
    final c = _cents(providerValue);
    return (c + (c * percent / 100).round()) / 100;
  }

  /// Parte do prestador num preço pago pelo cliente.
  static double providerShare(double clientPrice) => (_cents(clientPrice) * 100 / (100 + percent)).round() / 100;
}

/// Dados enviados ao criar/editar um serviço.
class ServiceInput {
  const ServiceInput({
    required this.title,
    required this.category,
    required this.description,
    required this.price,
    required this.durationMin,
    this.active,
  });

  final String title;
  final String category;
  final String description;

  /// Valor que o prestador quer receber (o servidor soma a taxa do app).
  final double price;
  final int durationMin;

  /// Só é enviado na edição.
  final bool? active;

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'category': category,
        'description': description.trim(),
        'price': price,
        'duration_min': durationMin,
        if (active != null) 'active': active,
      };
}

/// Ordenações aceitas por /api/search.
enum SearchSort {
  relevance('', 'Mais relevantes'),
  priceAsc('preco_asc', 'Menor preço'),
  priceDesc('preco_desc', 'Maior preço'),
  name('nome', 'Nome (A–Z)'),
  rating('nota', 'Melhor nota');

  const SearchSort(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// Filtros da busca do cliente.
class SearchFilters {
  const SearchFilters({
    this.query = '',
    this.category = '',
    this.maxPrice,
    this.sort = SearchSort.relevance,
  });

  final String query;
  final String category;
  final double? maxPrice;
  final SearchSort sort;

  bool get isEmpty =>
      query.isEmpty && category.isEmpty && maxPrice == null && sort == SearchSort.relevance;

  SearchFilters copyWith({
    String? query,
    String? category,
    double? Function()? maxPrice,
    SearchSort? sort,
  }) =>
      SearchFilters(
        query: query ?? this.query,
        category: category ?? this.category,
        maxPrice: maxPrice != null ? maxPrice() : this.maxPrice,
        sort: sort ?? this.sort,
      );

  Map<String, Object?> toQuery() => {
        if (query.isNotEmpty) 'q': query,
        if (category.isNotEmpty) 'category': category,
        if (maxPrice != null) 'max_price': maxPrice,
        if (sort.apiValue.isNotEmpty) 'sort': sort.apiValue,
      };
}

/// Horário ocupado na agenda do prestador ("HH:MM").
class BusySlot {
  const BusySlot({required this.start, required this.end});

  final String start;
  final String end;

  factory BusySlot.fromJson(Map<String, dynamic> json) =>
      BusySlot(start: readString(json, 'start'), end: readString(json, 'end'));
}
