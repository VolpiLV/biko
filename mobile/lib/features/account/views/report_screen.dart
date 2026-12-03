import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/biko_colors.dart';
import '../../../data/models/user_role.dart';
import '../../../data/remote/report_service.dart';
import '../../../shared/utils/launchers.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/biko_ui.dart';

/// "Denúncia" (Minha Conta, cliente e prestador): contato do Biko e formulário com
/// a reclamação, quem foi e mais ou menos quando aconteceu (sem pedir a data exata).
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _complaint = TextEditingController();
  final _reported = TextEditingController();
  String? _period;
  bool _sending = false;
  String? _error;
  Map<String, String> _fields = const {};

  bool get _isProvider => widget.role == UserRole.prestador;

  @override
  void dispose() {
    _complaint.dispose();
    _reported.dispose();
    super.dispose();
  }

  Map<String, String> _validate() => {
        if (_complaint.text.trim().length < ReportInfo.minComplaint)
          'reclamacao': 'Conte o que aconteceu (pelo menos ${ReportInfo.minComplaint} caracteres).',
        if (_reported.text.trim().isEmpty)
          'denunciado': _isProvider ? 'Informe quem você quer denunciar.' : 'Informe qual foi o prestador.',
        if (_period == null) 'periodo': 'Escolha mais ou menos quando aconteceu.',
      };

  Future<void> _send() async {
    final errors = _validate();
    setState(() {
      _fields = errors;
      _error = null;
    });
    if (errors.isNotEmpty) return;
    setState(() => _sending = true);
    try {
      final message = await context.read<ReportService>().send(
            complaint: _complaint.text,
            reported: _reported.text,
            period: _period!,
          );
      if (!mounted) return;
      showAppSnackBar(context, message);
      Navigator.of(context).pop();
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _fields = e.fields;
        _error = e.fields.isEmpty ? e.message : null;
      });
    }
  }

  void _clear(String field) {
    if (_fields.containsKey(field)) setState(() => _fields = {..._fields}..remove(field));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    return Scaffold(
      appBar: bikoAppBar(context, 'Denúncia'),
      body: BikoPage(
        children: [
          const SizedBox(height: 10),
          BikoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CardTitle('Fale com o Biko'),
                Text(
                  'Aconteceu algum problema com um ${_isProvider ? 'cliente ou prestador' : 'prestador'}? '
                  'Conte para a gente pelo formulário abaixo ou pelos contatos:',
                  style: TextStyle(color: c.muted, height: 1.5),
                ),
                const SizedBox(height: 8),
                _ContactTile(
                  icon: Icons.mail_outline,
                  label: 'E-mail',
                  value: ReportInfo.email,
                  onTap: () => sendEmail(context, ReportInfo.email, subject: 'Denúncia'),
                ),
                _ContactTile(
                  icon: Icons.phone_outlined,
                  label: 'Telefone',
                  value: ReportInfo.phoneLabel,
                  onTap: () => callPhone(context, ReportInfo.phone),
                ),
              ],
            ),
          ),
          BikoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CardTitle('Fazer uma denúncia'),
                const FieldLabel('Qual a reclamação?'),
                TextField(
                  key: const Key('report-complaint'),
                  controller: _complaint,
                  enabled: !_sending,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Ex.: paguei o serviço e o prestador não apareceu.',
                    errorText: _fields['reclamacao'],
                  ),
                  onChanged: (_) => _clear('reclamacao'),
                ),
                FieldLabel(_isProvider ? 'Quem você quer denunciar?' : 'Qual o prestador?'),
                TextField(
                  key: const Key('report-reported'),
                  controller: _reported,
                  enabled: !_sending,
                  maxLength: 120,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: _isProvider ? 'Nome do cliente ou prestador' : 'Nome do prestador ou do serviço',
                    errorText: _fields['denunciado'],
                  ),
                  onChanged: (_) => _clear('denunciado'),
                ),
                const FieldLabel('Quando aconteceu, mais ou menos?'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in ReportInfo.periods)
                      ChoiceChip(
                        label: Text(p),
                        selected: _period == p,
                        onSelected: _sending
                            ? null
                            : (_) => setState(() {
                                  _period = p;
                                  _fields = {..._fields}..remove('periodo');
                                }),
                      ),
                  ],
                ),
                if (_fields['periodo'] case final e?) ...[
                  const SizedBox(height: 6),
                  Text(e, style: TextStyle(color: c.danger, fontSize: 12.5)),
                ],
                if (_error case final e?) ...[
                  const SizedBox(height: 12),
                  Text(e, style: TextStyle(color: c.danger, fontSize: 13)),
                ],
                const SizedBox(height: 18),
                BikoButton(label: 'Enviar denúncia', icon: Icons.send_outlined, loading: _sending, onPressed: _sending ? null : _send),
                const SizedBox(height: 8),
                Text(
                  'Sua denúncia é analisada pela equipe do Biko, que pode entrar em contato com você.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.muted, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({required this.icon, required this.label, required this.value, required this.onTap});

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(backgroundColor: c.blueSoft, child: Icon(icon, color: c.blue, size: 20)),
      title: Text(label, style: TextStyle(color: c.muted, fontSize: 12.5)),
      subtitle: Text(value, style: TextStyle(color: c.ink, fontWeight: FontWeight.w700, fontSize: 15)),
      trailing: Icon(Icons.chevron_right, color: c.muted),
      onTap: onTap,
    );
  }
}
