import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/biko_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/catalog_models.dart';
import '../../../data/models/provider_models.dart';
import '../../../data/remote/provider_service.dart';
import '../../../shared/widgets/auth_image.dart';
import '../../../shared/widgets/biko_ui.dart';
import '../../../shared/widgets/state_views.dart';
import '../../home/app_navigator.dart';
import '../../provider/viewmodels/provider_view_models.dart';
import 'booking_screen.dart';

/// Perfil público do prestador (visto pelo cliente): serviços, portfólio e avaliações.
class ProviderPublicScreen extends StatelessWidget {
  const ProviderPublicScreen({super.key, required this.providerId});

  final int providerId;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => ProviderProfileViewModel(context.read<ProviderService>(), providerId: providerId)..load(),
    child: const _ProviderView(),
  );
}

class _ProviderView extends StatelessWidget {
  const _ProviderView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProviderProfileViewModel>();
    final p = vm.profile;
    return Scaffold(
      appBar: bikoAppBar(context, 'Profissional'),
      body: p == null
          ? (vm.loading ? const LoadingView() : ErrorView(message: vm.error ?? 'Profissional não encontrado.', onRetry: vm.load))
          : BikoPage(
              onRefresh: vm.load,
              children: [
                const SizedBox(height: 10),
                ProfileHeadCard(profile: p, actions: _actions(context, p)),
                BikoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const CardTitle('Serviços'),
                      if (p.services.isEmpty)
                        Text('Nenhum serviço disponível agora.', style: TextStyle(color: context.bikoColors.muted, fontSize: 12.5))
                      else
                        for (final s in p.services)
                          ServiceLine(
                            service: s,
                            trailing: BikoButton(label: 'Agendar', small: true, expand: false, onPressed: () => _book(context, s)),
                          ),
                    ],
                  ),
                ),
                if (p.portfolio.isNotEmpty)
                  BikoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const CardTitle('Portfólio de Trabalhos'),
                        PortfolioGrid(photos: p.portfolio),
                      ],
                    ),
                  ),
                if (p.reviews.isNotEmpty) ReviewsCard(reviews: p.reviews),
              ],
            ),
    );
  }

  void _book(BuildContext context, ServiceModel s) => pushScreen<void>(context, BookingScreen(service: s));

  Widget _actions(BuildContext context, ProviderProfile p) => ButtonPair(
    left: BikoButton(
      label: 'Conversar',
      icon: Icons.chat_bubble_outline,
      style: BikoButtonStyle.light,
      onPressed: () => openChat(context, p.id),
    ),
    right: BikoButton(
      label: 'Agendar',
      icon: Icons.event_available_outlined,
      onPressed: p.services.isEmpty ? null : () => _book(context, p.services.first),
    ),
  );
}

/// Cabeçalho do perfil: foto com anel, nome + verificado, especialidade e nota.
class ProfileHeadCard extends StatelessWidget {
  const ProfileHeadCard({super.key, required this.profile, this.actions, this.specialtyAction, this.emptyRating = 'Novo no Biko'});

  final ProviderProfile profile;
  final Widget? actions;

  /// "Editar" ao lado da especialidade (no próprio perfil).
  final Widget? specialtyAction;
  final String emptyRating;

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    final p = profile;
    return BikoCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      child: Column(
        children: [
          BikoAvatar(name: p.name, photoUrl: p.photoUrl, size: 92, ring: true),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  p.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: c.ink),
                ),
              ),
              if (p.verified) ...[const SizedBox(width: 6), const VerifiedIcon()],
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              Text(
                p.specialty ?? (specialtyAction != null ? 'Toque em editar para escrever sua especialidade' : 'Prestador Biko'),
                textAlign: TextAlign.center,
                style: TextStyle(color: c.muted, fontSize: 13.5),
              ),
              ?specialtyAction,
            ],
          ),
          if (providerFacts(p) case final facts?) ...[
            const SizedBox(height: 6),
            Text(
              facts,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 10),
          RatingPill(rating: p.rating, count: p.reviewsCount, emptyLabel: emptyRating),
          if (p.about case final about?) ...[
            const SizedBox(height: 12),
            Text(
              about,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.text, fontSize: 13.5, height: 1.4),
            ),
          ],
          if (actions case final a?) ...[const SizedBox(height: 16), a],
        ],
      ),
    );
  }
}

/// "📍 Jaraguá do Sul-SC · 18 anos de experiência" (null quando não há nenhum dos dois).
String? providerFacts(ProviderProfile p) {
  final years = p.experienceYears;
  final parts = [
    if (p.city case final city?) '📍 $city',
    if (years != null && years > 0) years == 1 ? '1 ano de experiência' : '$years anos de experiência',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// Linha de serviço (`.svc-line`): título, categoria · duração, preço.
class ServiceLine extends StatelessWidget {
  const ServiceLine({super.key, required this.service, this.trailing});

  final ServiceModel service;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.title,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: c.ink),
                ),
                Text('${service.category} · ${Fmt.duration(service.durationMin)}', style: TextStyle(color: c.muted, fontSize: 12.5)),
              ],
            ),
          ),
          Text(
            Fmt.brl(service.price),
            style: TextStyle(fontWeight: FontWeight.w700, color: c.ink),
          ),
          if (trailing case final t?) ...[const SizedBox(width: 10), t],
        ],
      ),
    );
  }
}

/// Fotos do portfólio separadas por atividade ("Formatação", "Redes Wi-Fi"...):
/// cada atividade tem o seu título e a sua grade 3×N. Fotos sem atividade ficam em
/// "Outros trabalhos" (ou sem título, se nenhuma foto tiver atividade).
/// Tocar numa foto abre ela grande. Com [onRemove], mostra o "×" de cada foto.
class PortfolioGrid extends StatelessWidget {
  const PortfolioGrid({super.key, required this.photos, this.onRemove, this.onAdd});

  final List<PortfolioPhoto> photos;
  final ValueChanged<PortfolioPhoto>? onRemove;
  final VoidCallback? onAdd;

  /// Agrupa mantendo a ordem em que cada atividade aparece pela primeira vez.
  static Map<String?, List<PortfolioPhoto>> groups(List<PortfolioPhoto> photos) {
    final out = <String?, List<PortfolioPhoto>>{};
    for (final f in photos) {
      (out[f.activity] ??= []).add(f);
    }
    // "Outros trabalhos" sempre por último
    final semAtividade = out.remove(null);
    if (semAtividade != null) out[null] = semAtividade;
    return out;
  }

  Widget _grid(List<Widget> tiles) => GridView.count(
    crossAxisCount: 3,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    mainAxisSpacing: 8,
    crossAxisSpacing: 8,
    children: tiles,
  );

  Widget _tile(BuildContext context, PortfolioPhoto f) {
    final c = context.bikoColors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AuthImage(
            url: f.url,
            fallback: ColoredBox(color: c.neutralSoft),
          ),
          Positioned.fill(
            child: Material(
              color: Colors.transparent,
              child: InkWell(onTap: () => _open(context, f)),
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: 4,
              right: 4,
              child: Material(
                color: Colors.black.withValues(alpha: 0.55),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => onRemove!(f),
                  child: const Padding(
                    padding: EdgeInsets.all(3),
                    child: Icon(Icons.close, size: 16, color: Colors.white, semanticLabel: 'Remover foto'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _open(BuildContext context, PortfolioPhoto f) => showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: AuthImage(url: f.url, fallback: const SizedBox()),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.activity ?? 'Trabalho realizado', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      if (f.credit case final credit?) Text(credit, style: TextStyle(fontSize: 11, color: context.bikoColors.muted)),
                    ],
                  ),
                ),
                TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Fechar')),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    final addTile = onAdd != null && photos.length < ProviderProfile.maxPortfolio
        ? InkWell(
            onTap: onAdd,
            borderRadius: BorderRadius.circular(12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.muted2, width: 1.5),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add, color: c.muted),
                  Text('Foto', style: TextStyle(color: c.muted, fontSize: 12)),
                ],
              ),
            ),
          )
        : null;
    final g = groups(photos);
    // Nenhuma foto com atividade: a grade simples de sempre.
    if (g.keys.every((k) => k == null)) {
      return _grid([for (final f in photos) _tile(context, f), ?addTile]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in g.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: Text(
              e.key ?? 'Outros trabalhos',
              style: TextStyle(color: c.ink, fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),
          _grid([for (final f in e.value) _tile(context, f)]),
          const SizedBox(height: 8),
        ],
        if (addTile != null) ...[
          const SizedBox(height: 4),
          _grid([addTile]),
        ],
      ],
    );
  }
}

/// "O que dizem os clientes".
class ReviewsCard extends StatelessWidget {
  const ReviewsCard({super.key, required this.reviews});

  final List<ProviderReview> reviews;

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    return BikoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CardTitle('O que dizem os clientes'),
          for (final r in reviews)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.line)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '★' * r.stars,
                          style: const TextStyle(color: Color(0xFFF5A623)),
                        ),
                        TextSpan(
                          text: '  ${r.clientName.split(' ').first}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    style: const TextStyle(fontSize: 13.5),
                  ),
                  if (r.comment case final cm? when cm.isNotEmpty) Text(cm, style: TextStyle(color: c.muted, fontSize: 13.5)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
