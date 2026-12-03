import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/app_snackbar.dart';

/// "Ver Rota": abre o endereço no Google Maps (app ou navegador).
/// Se não houver nada para abrir, copia o endereço.
Future<void> openRoute(BuildContext context, String address) async {
  final uri = Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': address});
  if (await _launch(uri)) return;
  await Clipboard.setData(ClipboardData(text: address));
  if (context.mounted) showAppSnackBar(context, 'Não deu para abrir o mapa. Endereço copiado.');
}

/// Ligar: abre o discador com o número (a pessoa confirma a ligação).
Future<void> callPhone(BuildContext context, String phone) async {
  final digits = phone.replaceAll(RegExp(r'[^\d+]'), '');
  if (await _launch(Uri(scheme: 'tel', path: digits))) return;
  if (context.mounted) showAppSnackBar(context, 'Telefone: $phone');
}

/// E-mail: abre o app de e-mail com o destinatário (e assunto). Sem app de e-mail, copia o endereço.
Future<void> sendEmail(BuildContext context, String email, {String? subject}) async {
  final uri = Uri(scheme: 'mailto', path: email, query: subject == null ? null : 'subject=${Uri.encodeComponent(subject)}');
  if (await _launch(uri)) return;
  await Clipboard.setData(ClipboardData(text: email));
  if (context.mounted) showAppSnackBar(context, 'E-mail copiado: $email');
}

Future<bool> _launch(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  }
}
