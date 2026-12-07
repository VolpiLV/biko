import 'package:flutter/material.dart';

import '../../../core/theme/biko_colors.dart';
import '../../../core/utils/cpf_input_formatter.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/biko_ui.dart';

/// Termos de Serviço do Biko. Aparecem só na criação de conta (cadastro de
/// cliente, de prestador e primeira entrada com Google), nunca no login.
abstract final class TermsOfService {
  static const title = 'Termos de Serviço';
  static const clauseTitle = 'Pagamento não realizado ou serviço não prestado';
  static const clauses = [
    'Se o pagamento combinado não for feito, ou se o serviço contratado não for realizado, a parte prejudicada '
        '(Cliente ou Prestador) pode entrar em contato com o Biko pelos canais de atendimento do aplicativo para '
        'relatar o ocorrido.',
    'Depois de analisar o relato, o Biko terá o direito de fornecer à parte prejudicada as informações cadastrais '
        'da outra parte registradas no aplicativo, como nome completo, CPF, telefone e endereço. Essas informações '
        'servem exclusivamente para que a parte prejudicada registre um boletim de ocorrência por fraude e tome as '
        'medidas legais cabíveis.',
    'Ao aceitar estes Termos, Cliente e Prestador declaram estar cientes de que seus dados cadastrais podem ser '
        'compartilhados nas situações descritas nesta cláusula. Esse compartilhamento tem base na Lei Geral de '
        'Proteção de Dados (Lei nº 13.709/2018, art. 7º, inciso VI), que permite o uso de dados pessoais para o '
        'exercício regular de direitos em processo judicial, administrativo ou arbitral.',
  ];

  /// Mesma mensagem do servidor (campo `terms`).
  static const required = 'Para criar a conta, marque que você leu e aceita os Termos de Serviço.';
}

/// Caixa com o texto dos Termos (rola por dentro) + caixinha de aceite obrigatória.
class TermsAcceptance extends StatelessWidget {
  const TermsAcceptance({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'Li e aceito os Termos de Serviço do Biko.',
    this.error,
    this.enabled = true,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;
  final String? error;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        const TermsText(),
        const SizedBox(height: 6),
        InkWell(
          onTap: enabled ? () => onChanged(!value) : null,
          borderRadius: BorderRadius.circular(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(value: value, onChanged: enabled ? (v) => onChanged(v ?? false) : null),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(label, style: TextStyle(fontSize: 13, height: 1.4, color: c.ink, fontWeight: FontWeight.w500)),
                ),
              ),
            ],
          ),
        ),
        if (error case final e?)
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(e, style: TextStyle(color: c.danger, fontSize: 12)),
          ),
      ],
    );
  }
}

/// Só o texto dos Termos, numa caixa com rolagem própria.
class TermsText extends StatefulWidget {
  const TermsText({super.key, this.maxHeight = 220});

  final double maxHeight;

  @override
  State<TermsText> createState() => _TermsTextState();
}

class _TermsTextState extends State<TermsText> {
  // Controlador próprio: a barra de rolagem sempre visível não pode usar o da tela.
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    final body = TextStyle(color: c.text.withValues(alpha: 0.85), fontSize: 12.5, height: 1.55);
    return Semantics(
      label: TermsOfService.title,
      container: true,
      child: Container(
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        decoration: BoxDecoration(
          color: c.field,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _scroll,
            primary: false,
            padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(TermsOfService.title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: c.ink)),
                const SizedBox(height: 6),
                Text(TermsOfService.clauseTitle, style: body.copyWith(fontWeight: FontWeight.w700, color: c.ink)),
                for (final (i, clause) in TermsOfService.clauses.indexed)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: '${i + 1}. ', style: const TextStyle(fontWeight: FontWeight.w700)),
                        TextSpan(text: clause),
                      ]),
                      style: body,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Primeira entrada com Google (conta nova): mostra os Termos e pede o CPF (obrigatório).
/// Devolve o CPF se a pessoa marcar a caixinha e tocar em "Aceitar e criar conta"; null se desistir.
Future<String?> showTermsSheet(BuildContext context) => showBikoSheet<String>(context, (_) => const _TermsSheet());

class _TermsSheet extends StatefulWidget {
  const _TermsSheet();

  @override
  State<_TermsSheet> createState() => _TermsSheetState();
}

class _TermsSheetState extends State<_TermsSheet> {
  bool _accepted = false;
  final _formKey = GlobalKey<FormState>();
  final _cpf = TextEditingController();

  @override
  void dispose() {
    _cpf.dispose();
    super.dispose();
  }

  void _create() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(context, _cpf.text);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SheetTitle('Criar sua conta'),
        Text(
          'É a sua primeira vez no Biko com esta conta Google. Para continuar, informe seu CPF e aceite os Termos de Serviço.',
          style: TextStyle(color: c.muted, height: 1.5),
        ),
        const SizedBox(height: 12),
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _cpf,
            keyboardType: TextInputType.number,
            inputFormatters: [CpfInputFormatter()],
            decoration: const InputDecoration(labelText: 'CPF', hintText: '000.000.000-00', prefixIcon: Icon(Icons.badge_outlined)),
            validator: Validators.cpf,
          ),
        ),
        TermsAcceptance(value: _accepted, onChanged: (v) => setState(() => _accepted = v)),
        const SizedBox(height: 16),
        BikoButton(
          label: 'Aceitar e criar conta',
          onPressed: _accepted ? _create : null,
        ),
        const SizedBox(height: 8),
        BikoButton(label: 'Cancelar', style: BikoButtonStyle.light, onPressed: () => Navigator.pop(context)),
      ],
    );
  }
}
