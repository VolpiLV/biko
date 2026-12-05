import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/biko_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/chat_models.dart';
import '../../../data/remote/admin_service.dart';
import '../../../shared/widgets/biko_ui.dart';
import '../../../shared/widgets/state_views.dart';

/// As telas do admin só precisam do AdminService (global), então abrem direto.
Future<void> _push(BuildContext context, Widget screen) =>
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => screen));

/// "Hoje" vira a hora; outros dias, o rótulo do dia.
String _when(DateTime t) {
  final day = Fmt.dayOf(t);
  return day == 'Hoje' ? Fmt.time(t) : day;
}

/// Aba "Conversas" do admin: um prestador por linha. Tocar abre todas as conversas dele.
class AdminChatsTab extends StatefulWidget {
  const AdminChatsTab({super.key});

  @override
  State<AdminChatsTab> createState() => _AdminChatsTabState();
}

class _AdminChatsTabState extends State<AdminChatsTab> {
  List<AdminProviderChats>? _items;
  String? _error;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await context.read<AdminService>().chatProviders();
      if (mounted) setState(() {
        _items = items;
        _error = null;
      });
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    final items = _items;
    final q = _search.trim().toLowerCase();
    final shown = items?.where((p) => q.isEmpty || p.provider.name.toLowerCase().contains(q) || (p.provider.specialty ?? '').toLowerCase().contains(q)).toList();
    return BikoPage(
      onRefresh: _load,
      children: [
        const PageTitle('Conversas'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: Text('Histórico das conversas entre clientes e prestadores. Toque em um prestador para ver tudo o que ele conversou.',
              style: TextStyle(color: c.muted, fontSize: 13)),
        ),
        if (items != null && items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: TextField(
              decoration: const InputDecoration(hintText: 'Buscar prestador', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
        if (items == null && _error == null)
          const SizedBox(height: 260, child: LoadingView())
        else if (items == null)
          SizedBox(height: 300, child: ErrorView(message: _error!, onRetry: _load))
        else if (items.isEmpty)
          const EmptyText('Nenhuma conversa entre clientes e prestadores ainda.')
        else if (shown!.isEmpty)
          const EmptyText('Nenhum prestador com esse nome.')
        else
          DecoratedBox(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
            child: Column(children: [for (final p in shown) _ProviderRow(p)]),
          ),
      ],
    );
  }
}

class _ProviderRow extends StatelessWidget {
  const _ProviderRow(this.item);

  final AdminProviderChats item;

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    final p = item.provider;
    final convs = item.conversations == 1 ? '1 conversa' : '${item.conversations} conversas';
    return Material(
      color: c.card,
      child: InkWell(
        onTap: () => _push(context, AdminProviderChatsScreen(providerId: p.id, name: p.name)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
          child: Row(
            children: [
              BikoAvatar(name: p.name, photoUrl: p.photoUrl, size: 50),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: TextStyle(color: c.ink, fontSize: 15, fontWeight: FontWeight.w700)),
                    Text('${p.specialty ?? 'Prestador'} · $convs · ${item.messages} msg',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.blue, fontSize: 12.5, fontWeight: FontWeight.w600)),
                    Text('${item.lastFromProvider ? 'Prestador' : 'Cliente'}: ${item.lastText}',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.muted, fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(_when(item.lastAt), style: TextStyle(color: c.muted, fontSize: 11.5)),
                  const SizedBox(height: 4),
                  Icon(Icons.chevron_right, color: c.muted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Todas as conversas de um prestador: um cliente por linha.
class AdminProviderChatsScreen extends StatefulWidget {
  const AdminProviderChatsScreen({super.key, required this.providerId, required this.name});

  final int providerId;
  final String name;

  @override
  State<AdminProviderChatsScreen> createState() => _AdminProviderChatsScreenState();
}

class _AdminProviderChatsScreenState extends State<AdminProviderChatsScreen> {
  AdminProviderHistory? _history;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final h = await context.read<AdminService>().providerChats(widget.providerId);
      if (mounted) setState(() {
        _history = h;
        _error = null;
      });
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    final h = _history;
    return Scaffold(
      backgroundColor: c.background,
      appBar: bikoAppBar(context, widget.name),
      body: h == null
          ? (_error == null ? const LoadingView() : ErrorView(message: _error!, onRetry: _load))
          : BikoPage(
              onRefresh: _load,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Row(
                    children: [
                      BikoAvatar(name: h.provider.name, photoUrl: h.provider.photoUrl, size: 46),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(h.provider.specialty ?? 'Prestador', style: TextStyle(color: c.ink, fontWeight: FontWeight.w700)),
                            Text(
                              h.conversations.length == 1 ? 'Conversou com 1 cliente' : 'Conversou com ${h.conversations.length} clientes',
                              style: TextStyle(color: c.muted, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (h.conversations.isEmpty)
                  const EmptyText('Este prestador ainda não conversou com nenhum cliente.')
                else
                  DecoratedBox(
                    decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
                    child: Column(children: [for (final conv in h.conversations) _ClientRow(provider: h.provider, conv: conv)]),
                  ),
              ],
            ),
    );
  }
}

class _ClientRow extends StatelessWidget {
  const _ClientRow({required this.provider, required this.conv});

  final ChatPerson provider;
  final AdminConversation conv;

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    final last = conv.last;
    return Material(
      color: c.card,
      child: InkWell(
        onTap: () => _push(context, AdminThreadScreen(provider: provider, conversation: conv)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
          child: Row(
            children: [
              BikoAvatar(name: conv.client.name, photoUrl: conv.client.photoUrl, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(conv.client.name, style: TextStyle(color: c.ink, fontSize: 15, fontWeight: FontWeight.w700)),
                    Text(
                      '${last.fromProvider ? 'Prestador' : 'Cliente'}: ${last.text}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: c.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(_when(last.createdAt), style: TextStyle(color: c.muted, fontSize: 11.5)),
                  Text('${conv.messages.length} msg', style: TextStyle(color: c.muted2, fontSize: 11)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A conversa completa, só para ler: prestador à direita (azul), cliente à esquerda.
class AdminThreadScreen extends StatelessWidget {
  const AdminThreadScreen({super.key, required this.provider, required this.conversation});

  final ChatPerson provider;
  final AdminConversation conversation;

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    final client = conversation.client;
    final out = <Widget>[];
    String? lastDay;
    for (final m in conversation.messages) {
      final day = Fmt.dayOf(m.createdAt);
      if (day != lastDay) {
        out.add(_DayLabel(day));
        lastDay = day;
      }
      out.add(_AdminBubble(message: m, author: m.fromProvider ? provider : client));
    }
    return Scaffold(
      backgroundColor: c.background,
      appBar: bikoAppBar(context, '${provider.name.split(' ').first} ⇄ ${client.name.split(' ').first}'),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: c.neutralSoft,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Somente leitura · Prestador: ${provider.name} · Cliente: ${client.name}',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted, fontSize: 12),
            ),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 20), children: out),
          ),
        ],
      ),
    );
  }
}

class _DayLabel extends StatelessWidget {
  const _DayLabel(this.day);

  final String day;

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: c.neutralSoft, borderRadius: BorderRadius.circular(10)),
        child: Text(day, style: TextStyle(fontSize: 12, color: c.muted, fontWeight: FontWeight.w500)),
      ),
    );
  }
}

class _AdminBubble extends StatelessWidget {
  const _AdminBubble({required this.message, required this.author});

  final AdminChatMessage message;
  final ChatPerson author;

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    final right = message.fromProvider;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: right ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text('${author.name} · ${right ? 'prestador' : 'cliente'}',
                style: TextStyle(fontSize: 11.5, color: c.muted, fontWeight: FontWeight.w600)),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: right ? c.blue : c.card,
                border: Border.all(color: right ? c.blue : c.line),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(right ? 18 : 6),
                  bottomRight: Radius.circular(right ? 6 : 18),
                ),
              ),
              child: Text(message.text, style: TextStyle(color: right ? Colors.white : c.text, fontSize: 14, height: 1.45)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 4, top: 2),
            child: Text(Fmt.time(message.createdAt), style: TextStyle(fontSize: 11, color: c.muted2)),
          ),
        ],
      ),
    );
  }
}
