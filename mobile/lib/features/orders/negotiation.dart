import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/biko_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/order_model.dart';
import '../../data/remote/order_service.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/biko_ui.dart';
import '../auth/viewmodels/session_view_model.dart';
import '../notifications/viewmodels/notifications_view_model.dart';

/// "Negociar": o cliente propõe pagar menos por um serviço menor (ex.: trocar só 5 telhas
/// num conserto de telhado). O prestador aceita, faz uma contraproposta ou recusa, e assim
/// por diante, um de cada vez. Quem aceita fecha o valor e o pedido fica confirmado.
abstract final class NegotiationRules {
  /// Proposta mínima (o servidor confere de novo).
  static const double minValue = 10;
}

/// "300", "300,50", "1.250,00", "R$ 80" -> valor; null se não for um valor.
double? parseMoney(String text) {
  var s = text.replaceAll(RegExp(r'[R$\s]'), '');
  if (s.isEmpty) return null;
  final br = RegExp(r'^\d{1,3}(\.\d{3})*(,\d{1,2})?$');
  final plain = RegExp(r'^\d+([.,]\d{1,2})?$');
  if (!br.hasMatch(s) && !plain.hasMatch(s)) return null;
  // Com vírgula: padrão brasileiro. Sem vírgula, "4.500" é milhar (4500) e "300.5" é decimal.
  if (s.contains(',')) {
    s = s.replaceAll('.', '').replaceAll(',', '.');
  } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(s)) {
    s = s.replaceAll('.', '');
  }
  return double.tryParse(s);
}

/// Abre a janela "Negociar valor" (ou contraproposta). [submit] envia ao servidor e
/// devolve a mensagem de erro (a janela continua aberta) ou null (fecha). Retorna true se enviou.
Future<bool> showProposalSheet(
  BuildContext context, {
  required String title,
  required String intro,
  required double listPrice,
  required double min,
  required double max,
  required bool askDescription,
  required String confirmLabel,
  required Future<String?> Function(PriceProposal proposal) submit,
}) async =>
    await showBikoSheet<bool>(
      context,
      (_) => _ProposalSheet(
        title: title,
        intro: intro,
        listPrice: listPrice,
        min: min,
        max: max,
        askDescription: askDescription,
        confirmLabel: confirmLabel,
        submit: submit,
      ),
    ) ??
    false;

class _ProposalSheet extends StatefulWidget {
  const _ProposalSheet({
    required this.title,
    required this.intro,
    required this.listPrice,
    required this.min,
    required this.max,
    required this.askDescription,
    required this.confirmLabel,
    required this.submit,
  });

  final String title;
  final String intro;
  final double listPrice;
  final double min;
  final double max;
  final bool askDescription;
  final String confirmLabel;
  final Future<String?> Function(PriceProposal proposal) submit;

  @override
  State<_ProposalSheet> createState() => _ProposalSheetState();
}

class _ProposalSheetState extends State<_ProposalSheet> {
  final _value = TextEditingController();
  final _description = TextEditingController();
  String? _valueError;
  String? _descriptionError;
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _value.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final value = parseMoney(_value.text);
    final desc = _description.text.trim();
    setState(() {
      _error = null;
      _valueError = value == null
          ? 'Informe o valor (ex.: 300 ou 300,50).'
          : value < widget.min || value > widget.max
              ? 'Proponha um valor entre ${Fmt.brl(widget.min)} e ${Fmt.brl(widget.max)}.'
              : null;
      _descriptionError = widget.askDescription && desc.length < 5 ? 'Conte o que você precisa (ex.: trocar só 5 telhas).' : null;
    });
    if (_valueError != null || _descriptionError != null || value == null) return;
    setState(() => _sending = true);
    final error = await widget.submit(PriceProposal(value: value, description: desc));
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _sending = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(widget.title),
        Text(widget.intro, style: TextStyle(color: c.muted, height: 1.5)),
        const SizedBox(height: 12),
        KeyValue('Preço do anúncio', Fmt.brl(widget.listPrice)),
        const FieldLabel('Quanto você propõe?'),
        TextField(
          controller: _value,
          autofocus: true,
          enabled: !_sending,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          decoration: InputDecoration(prefixText: 'R\$ ', hintText: '0,00', errorText: _valueError),
          onChanged: (_) {
            if (_valueError != null) setState(() => _valueError = null);
          },
        ),
        FieldLabel(widget.askDescription ? 'O que você precisa que seja feito?' : 'Mensagem (opcional)'),
        TextField(
          controller: _description,
          enabled: !_sending,
          maxLines: 3,
          maxLength: 300,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            counterText: '',
            hintText: widget.askDescription ? 'Ex.: não preciso do conserto inteiro, só trocar 5 telhas.' : 'Ex.: nesse valor eu incluo o material.',
            errorText: _descriptionError,
          ),
          onChanged: (_) {
            if (_descriptionError != null) setState(() => _descriptionError = null);
          },
        ),
        if (_error case final e?) ...[
          const SizedBox(height: 10),
          Text(e, style: TextStyle(color: c.danger, fontSize: 13)),
        ],
        const SizedBox(height: 18),
        ButtonPair(
          left: BikoButton(label: 'Voltar', style: BikoButtonStyle.light, onPressed: _sending ? null : () => Navigator.pop(context, false)),
          right: BikoButton(label: widget.confirmLabel, loading: _sending, onPressed: _send),
        ),
      ],
    );
  }
}

/// Envia uma ação de negociação e avisa o resultado. Devolve o pedido atualizado ou null.
Future<OrderModel?> _negotiate(
  BuildContext context,
  OrderModel order,
  NegotiationAction action, {
  PriceProposal? proposal,
  String? reason,
  required String done,
}) async {
  final service = context.read<OrderService>();
  final notifications = context.read<NotificationsViewModel?>();
  try {
    final updated = await service.negotiate(order.id, action, proposal: proposal, reason: reason);
    if (context.mounted) showAppSnackBar(context, done);
    if (notifications != null) unawaited(notifications.refreshCount());
    return updated;
  } on AppException catch (e) {
    if (context.mounted) showAppSnackBar(context, e.message, error: true);
    return null;
  }
}

/// Erro de uma proposta para mostrar dentro da janela.
String _proposalError(AppException e) => e.fields['valor'] ?? e.fields['descricao'] ?? e.message;

/// Cliente abre uma negociação num pedido pendente que ainda não foi pago. True se enviou.
Future<bool> startNegotiation(BuildContext context, OrderModel order) {
  final service = context.read<OrderService>();
  return showProposalSheet(
    context,
    title: 'Negociar valor',
    intro: 'Precisa de menos do que o anúncio oferece? Diga quanto quer pagar e o que precisa. '
        'O profissional pode aceitar, fazer uma contraproposta ou recusar.',
    listPrice: order.listPrice,
    min: NegotiationRules.minValue,
    max: order.listPrice - 0.01,
    askDescription: true,
    confirmLabel: 'Enviar proposta',
    submit: (p) async {
      try {
        await service.negotiate(order.id, NegotiationAction.propor, proposal: p);
        return null;
      } on AppException catch (e) {
        return _proposalError(e);
      }
    },
  );
}

/// Cartão "Negociação de valor" no detalhe do pedido (cliente e prestador): última proposta,
/// de quem é a vez e, quando é a vez do usuário, Aceitar / Contraproposta / Recusar.
class NegotiationCard extends StatelessWidget {
  const NegotiationCard({super.key, required this.order, required this.onChanged});

  final OrderModel order;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final n = order.negotiation;
    if (n == null) return const SizedBox.shrink();
    final c = context.bikoColors;
    final isClient = context.read<SessionViewModel>().user?.id == order.client.id;
    final other = isClient ? 'o profissional' : 'o cliente';
    final offerLabel = n.status == NegotiationStatus.accepted
        ? 'Valor combinado'
        : n.byClient
            ? (isClient ? 'Sua proposta' : 'Proposta do cliente')
            : (isClient ? 'Contraproposta do profissional' : 'Sua contraproposta');

    final (String text, Color color) status = switch (n.status) {
      NegotiationStatus.accepted => ('✓ Valor combinado. ${isClient ? 'Agora é só pagar.' : 'O pedido está confirmado.'}', c.green),
      NegotiationStatus.refused => ('Proposta recusada. O pedido foi encerrado.', c.danger),
      _ when n.yourTurn => ('É a sua vez de responder.', c.blue),
      _ => ('Aguardando a resposta de $other.', c.muted),
    };

    Future<void> after(OrderModel? updated) async {
      if (updated != null) await onChanged();
    }

    return BikoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardTitle('🤝 Negociação de valor', trailing: n.isOpen ? const Tag('Negociando', tone: TagTone.orange) : null),
          KeyValue('Preço do anúncio', Fmt.brl(order.listPrice)),
          KeyValue(offerLabel, Fmt.brl(n.offer)),
          if (n.description case final d? when d.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: isClient ? 'O que você precisa: ' : 'O que o cliente precisa: ', style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: '“$d”'),
                ]),
                style: TextStyle(color: c.text, fontSize: 13, height: 1.5),
              ),
            ),
          const SizedBox(height: 6),
          Text(status.$1, style: TextStyle(color: status.$2, fontWeight: FontWeight.w600, fontSize: 13)),
          if (n.isOpen && n.yourTurn) ...[
            const SizedBox(height: 14),
            BikoButton(
              label: 'Aceitar ${Fmt.brl(n.offer)}',
              icon: Icons.handshake_outlined,
              style: BikoButtonStyle.green,
              onPressed: () async {
                final ok = await confirmNegotiationSheet(
                  context,
                  title: 'Aceitar ${Fmt.brl(n.offer)}?',
                  message: isClient
                      ? 'O pedido fica confirmado por ${Fmt.brl(n.offer)} (mais a Taxa de Proteção Biko) e você já pode pagar.'
                      : 'O pedido fica confirmado por ${Fmt.brl(n.offer)} e o cliente é avisado para pagar.',
                  confirmLabel: 'Aceitar',
                );
                if (!ok || !context.mounted) return;
                await after(await _negotiate(context, order, NegotiationAction.aceitar, done: 'Proposta aceita! Pedido confirmado.'));
              },
            ),
            const SizedBox(height: 10),
            ButtonPair(
              left: BikoButton(
                label: 'Recusar',
                style: BikoButtonStyle.outline,
                foreground: c.danger,
                onPressed: () async {
                  final reason = await _refuseSheet(context, isClient: isClient);
                  if (reason == null || !context.mounted) return;
                  await after(await _negotiate(context, order, NegotiationAction.recusar, reason: reason, done: 'Proposta recusada.'));
                },
              ),
              right: BikoButton(
                label: 'Contraproposta',
                style: BikoButtonStyle.outline,
                onPressed: !n.canCounter
                    ? null
                    : () async {
                        final service = context.read<OrderService>();
                        // Prestador sobe a partir da proposta do cliente; cliente desce a partir da do prestador.
                        final sent = await showProposalSheet(
                          context,
                          title: 'Fazer contraproposta',
                          intro: isClient
                              ? 'O profissional pediu ${Fmt.brl(n.offer)}. Proponha um valor menor.'
                              : 'O cliente ofereceu ${Fmt.brl(n.offer)}. Proponha um valor entre essa oferta e o preço do anúncio.',
                          listPrice: order.listPrice,
                          min: isClient ? NegotiationRules.minValue : n.offer + 0.01,
                          max: isClient ? n.offer - 0.01 : order.listPrice,
                          askDescription: false,
                          confirmLabel: 'Enviar',
                          submit: (p) async {
                            try {
                              await service.negotiate(order.id, NegotiationAction.contrapropor, proposal: p);
                              return null;
                            } on AppException catch (e) {
                              return _proposalError(e);
                            }
                          },
                        );
                        if (!sent || !context.mounted) return;
                        showAppSnackBar(context, 'Contraproposta enviada.');
                        await onChanged();
                      },
              ),
            ),
            if (!n.canCounter)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Limite de contrapropostas atingido: aceite ou recuse.', style: TextStyle(color: c.muted, fontSize: 12)),
              ),
          ],
        ],
      ),
    );
  }
}

/// Confirmação simples (Voltar / ação).
Future<bool> confirmNegotiationSheet(BuildContext context, {required String title, required String message, required String confirmLabel}) async =>
    await showBikoSheet<bool>(
      context,
      (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetTitle(title),
          Text(message, style: TextStyle(color: sheet.bikoColors.muted, height: 1.5)),
          const SizedBox(height: 18),
          ButtonPair(
            left: BikoButton(label: 'Voltar', style: BikoButtonStyle.light, onPressed: () => Navigator.pop(sheet, false)),
            right: BikoButton(label: confirmLabel, style: BikoButtonStyle.green, onPressed: () => Navigator.pop(sheet, true)),
          ),
        ],
      ),
    ) ??
    false;

/// Recusar encerra o pedido. Devolve o motivo (pode ser vazio) ou null se desistiu.
Future<String?> _refuseSheet(BuildContext context, {required bool isClient}) =>
    showBikoSheet<String>(context, (_) => _RefuseSheet(isClient: isClient));

class _RefuseSheet extends StatefulWidget {
  const _RefuseSheet({required this.isClient});

  final bool isClient;

  @override
  State<_RefuseSheet> createState() => _RefuseSheetState();
}

class _RefuseSheetState extends State<_RefuseSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SheetTitle('Recusar a proposta?'),
        Text(
          widget.isClient
              ? 'O pedido será cancelado. Se quiser continuar negociando, use "Contraproposta".'
              : 'O pedido será recusado. Se quiser continuar negociando, use "Contraproposta".',
          style: TextStyle(color: c.muted, height: 1.5),
        ),
        const FieldLabel('Motivo (opcional)'),
        TextField(
          controller: _text,
          maxLines: 2,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(counterText: '', hintText: 'Ex.: o valor não cobre o material'),
        ),
        const SizedBox(height: 18),
        ButtonPair(
          left: BikoButton(label: 'Voltar', style: BikoButtonStyle.light, onPressed: () => Navigator.pop(context)),
          right: BikoButton(label: 'Recusar', style: BikoButtonStyle.danger, onPressed: () => Navigator.pop(context, _text.text.trim())),
        ),
      ],
    );
  }
}
