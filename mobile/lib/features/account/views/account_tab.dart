import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/biko_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/phone_input_formatter.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/user_role.dart';
import '../../../data/remote/profile_service.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/app_ui.dart';
import '../../../shared/widgets/biko_ui.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../auth/viewmodels/session_view_model.dart';
import '../../home/app_navigator.dart';
import '../../settings/viewmodels/theme_view_model.dart';
import '../viewmodels/account_view_models.dart';
import 'report_screen.dart';

/// Aba "Perfil" do cliente (e "Conta" do admin): só foto, nome, telefone e CPF.
/// Tudo o que se altera fica nas Configurações (engrenagem no topo).
class AccountTab extends StatelessWidget {
  const AccountTab({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select<SessionViewModel, UserModel?>((s) => s.user);
    if (user == null) return const SizedBox.shrink();
    return BikoPage(
      children: [
        const PageTitle('Meu Perfil', trailing: SettingsButton()),
        ProfileIdentityCard(user: user),
      ],
    );
  }
}

/// Engrenagem do topo do Perfil: abre as Configurações.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Configurações',
        onPressed: () => pushScreen<void>(context, const AccountScreen()),
        icon: Icon(Icons.settings_outlined, color: context.bikoColors.ink),
      );
}

/// Cartão de identificação do Perfil: foto, nome, telefone e CPF cadastrados.
class ProfileIdentityCard extends StatelessWidget {
  const ProfileIdentityCard({super.key, required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    final phone = user.phone?.trim() ?? '';
    final cpf = user.cpf?.trim() ?? '';
    return BikoCard(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: BikoAvatar(name: user.name, photoUrl: user.photoUrl, size: 104, ring: true)),
          const SizedBox(height: 14),
          Text(user.name, textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.ink)),
          const SizedBox(height: 16),
          Divider(color: c.line, height: 1),
          _IdentityLine(icon: Icons.phone_outlined, label: 'Telefone', value: phone.isEmpty ? null : phone),
          Divider(color: c.line, height: 1),
          _IdentityLine(icon: Icons.badge_outlined, label: 'CPF', value: cpf.isEmpty ? null : Fmt.cpf(cpf)),
        ],
      ),
    );
  }
}

class _IdentityLine extends StatelessWidget {
  const _IdentityLine({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;

  /// Nulo = não cadastrado.
  final String? value;

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: c.blueSoft, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: c.blue, size: 21),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: c.muted, fontSize: 12.5)),
                Text(
                  value ?? 'Não cadastrado',
                  style: TextStyle(
                    color: value == null ? c.muted : c.ink,
                    fontWeight: value == null ? FontWeight.w500 : FontWeight.w600,
                    fontSize: 15.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Configurações (engrenagem do Perfil): foto, informações, senha, tema, denúncia e sair.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select<SessionViewModel, UserModel?>((s) => s.user);
    return Scaffold(
      appBar: bikoAppBar(context, 'Configurações'),
      body: user == null
          ? const SizedBox.shrink()
          : ChangeNotifierProvider(
              create: (_) => PhotoViewModel(context.read<ProfileService>(), context.read<SessionViewModel>()),
              child: BikoPage(
                children: [
                  const SizedBox(height: 10),
                  const _GroupLabel('Conta'),
                  _Group(
                    children: [
                      _PhotoTile(user: user),
                      _SettingsTile(
                        icon: Icons.edit_outlined,
                        title: 'Alterar informações',
                        subtitle: 'Nome, e-mail, telefone e CPF',
                        onTap: () => pushScreen<void>(context, const _EditInfoScreen()),
                      ),
                      _SettingsTile(
                        icon: Icons.lock_outline,
                        title: 'Alterar senha',
                        onTap: () => pushScreen<void>(context, const _ChangePasswordScreen()),
                      ),
                    ],
                  ),
                  const _GroupLabel('Tema'),
                  const BikoCard(child: _ThemePicker()),
                  const _GroupLabel('Ajuda'),
                  _Group(
                    children: [
                      if (user.role != UserRole.admin)
                        _SettingsTile(
                          icon: Icons.flag_outlined,
                          title: 'Fazer denúncia',
                          onTap: () => pushScreen<void>(context, ReportScreen(role: user.role)),
                        ),
                      const _LogoutTile(),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page + 4, 8, AppSpacing.page, 8),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(color: context.bikoColors.muted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.6),
        ),
      );
}

/// Cartão com uma lista de opções separadas por linhas finas.
class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => BikoCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(color: context.bikoColors.line, height: 1, indent: 66),
              children[i],
            ],
          ],
        ),
      );
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({required this.icon, required this.title, this.subtitle, this.onTap, this.danger = false, this.trailing});

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool danger;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.bikoColors;
    final color = danger ? c.danger : c.blue;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: danger ? c.danger : c.ink)),
                  if (subtitle != null) Text(subtitle!, style: TextStyle(color: c.muted, fontSize: 12.5)),
                ],
              ),
            ),
            trailing ?? (danger ? const SizedBox.shrink() : Icon(Icons.chevron_right, color: c.muted)),
          ],
        ),
      ),
    );
  }
}

/// "Alterar foto": escolher da galeria ou remover a atual.
class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.user});

  final UserModel user;

  Future<void> _open(BuildContext context) async {
    final vm = context.read<PhotoViewModel>();
    final hasPhoto = user.photoUrl != null;
    final choice = await showBikoSheet<String>(
      context,
      (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetTitle('Foto de perfil'),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(hasPhoto ? 'Trocar foto' : 'Escolher da galeria'),
            onTap: () => Navigator.pop(sheet, 'pick'),
          ),
          if (hasPhoto)
            ListTile(
              leading: Icon(Icons.delete_outline, color: sheet.bikoColors.danger),
              title: Text('Remover foto', style: TextStyle(color: sheet.bikoColors.danger)),
              onTap: () => Navigator.pop(sheet, 'remove'),
            ),
        ],
      ),
    );
    if (!context.mounted || choice == null) return;
    String? error;
    String ok;
    if (choice == 'remove') {
      error = await vm.remove();
      ok = 'Foto removida.';
    } else {
      // Reduz para 256x256 no próprio aparelho: a foto fica bem abaixo do limite de 200 KB.
      final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 256, maxHeight: 256, imageQuality: 85);
      if (file == null) return;
      error = await vm.upload(await file.readAsBytes());
      ok = 'Foto atualizada.';
    }
    if (context.mounted) showAppSnackBar(context, error ?? ok, error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.select<PhotoViewModel, bool>((vm) => vm.busy);
    return _SettingsTile(
      icon: Icons.photo_camera_outlined,
      title: 'Alterar foto',
      onTap: busy ? null : () => _open(context),
      trailing: busy
          ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
          : BikoAvatar(name: user.name, photoUrl: user.photoUrl, size: 34),
    );
  }
}

class _EditInfoScreen extends StatelessWidget {
  const _EditInfoScreen();

  @override
  Widget build(BuildContext context) {
    final user = context.read<SessionViewModel>().user;
    return Scaffold(
      appBar: bikoAppBar(context, 'Alterar informações'),
      body: user == null
          ? const SizedBox.shrink()
          : ChangeNotifierProvider(
              create: (_) => ProfileFormViewModel(context.read<ProfileService>(), context.read<SessionViewModel>()),
              child: BikoPage(
                children: [const SizedBox(height: 10), BikoCard(child: _ProfileForm(user: user))],
              ),
            ),
    );
  }
}

class _ChangePasswordScreen extends StatelessWidget {
  const _ChangePasswordScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: bikoAppBar(context, 'Alterar senha'),
        body: ChangeNotifierProvider(
          create: (_) => PasswordFormViewModel(context.read<ProfileService>()),
          child: const BikoPage(
            children: [SizedBox(height: 10), BikoCard(child: _PasswordForm())],
          ),
        ),
      );
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm({required this.user});

  final UserModel user;

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late final _email = TextEditingController(text: widget.user.email);
  late final _phone = TextEditingController(text: widget.user.phone);
  late final _cpf = TextEditingController(text: Fmt.cpf(widget.user.cpf ?? ''));
  final _current = TextEditingController();

  /// CPF já cadastrado não muda (o do prestador foi verificado no cadastro).
  bool get _cpfLocked => (widget.user.cpf ?? '').isNotEmpty;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _cpf.dispose();
    _current.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final vm = context.read<ProfileFormViewModel>();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await vm.save(
      name: _name.text,
      email: _email.text,
      phone: _phone.text,
      currentPassword: _current.text,
      cpf: _cpfLocked ? null : _cpf.text,
    );
    if (!mounted) return;
    if (ok) {
      showAppSnackBar(context, 'Dados atualizados.');
      Navigator.of(context).maybePop();
    } else {
      _formKey.currentState?.validate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileFormViewModel>();
    final enabled = !vm.loading;
    final changingEmail = vm.emailChanged(_email.text);
    String? server(String field, String? local) => local ?? vm.fieldError(field);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormError(vm.errorMessage),
          AppTextField(
            controller: _name,
            label: 'Nome completo',
            prefixIcon: Icons.person_outline,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            enabled: enabled,
            onChanged: (_) => vm.clearFieldError('name'),
            validator: (v) => server('name', Validators.name(v)),
          ),
          AppTextField(
            controller: _email,
            label: 'E-mail',
            prefixIcon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            enabled: enabled,
            onChanged: (_) {
              vm.clearFieldError('email');
              setState(() {}); // mostra/esconde o campo de senha atual
            },
            validator: (v) => server('email', Validators.email(v)),
          ),
          AppTextField(
            controller: _phone,
            label: 'Telefone (opcional)',
            prefixIcon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            inputFormatters: [PhoneInputFormatter()],
            enabled: enabled,
            onChanged: (_) => vm.clearFieldError('phone'),
            validator: (v) => server('phone', Validators.optionalPhone(v)),
          ),
          AppTextField(
            controller: _cpf,
            label: _cpfLocked ? 'CPF' : 'CPF (opcional)',
            helperText: _cpfLocked ? 'O CPF cadastrado não pode ser alterado.' : 'Depois de salvo, o CPF não pode ser alterado.',
            prefixIcon: Icons.badge_outlined,
            keyboardType: TextInputType.number,
            inputFormatters: [_CpfFormatter()],
            enabled: enabled && !_cpfLocked,
            onChanged: (_) => vm.clearFieldError('cpf'),
            validator: (v) => server('cpf', _cpfLocked || (v ?? '').trim().isEmpty ? null : Validators.cpf(v)),
          ),
          if (changingEmail)
            AppTextField(
              controller: _current,
              label: 'Senha atual (necessária para trocar o e-mail)',
              prefixIcon: Icons.lock_outline,
              obscure: true,
              enabled: enabled,
              onChanged: (_) => vm.clearFieldError('currentPassword'),
              validator: (v) => server(
                'currentPassword',
                (v ?? '').isEmpty ? 'Informe a senha atual para trocar o e-mail.' : null,
              ),
            ),
          AppButton(label: 'Salvar alterações', loading: vm.loading, onPressed: _submit),
        ],
      ),
    );
  }
}

/// Máscara 000.000.000-00 a cada tecla.
class _CpfFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = Fmt.cpf(newValue.text);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

class _PasswordForm extends StatefulWidget {
  const _PasswordForm();

  @override
  State<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends State<_PasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final vm = context.read<PasswordFormViewModel>();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final message = await vm.change(current: _current.text, next: _next.text);
    if (!mounted) return;
    if (message != null) {
      showAppSnackBar(context, message);
      Navigator.of(context).maybePop();
    } else {
      _formKey.currentState?.validate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PasswordFormViewModel>();
    final enabled = !vm.loading;
    String? server(String field, String? local) => local ?? vm.fieldError(field);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormError(vm.errorMessage),
          AppTextField(
            controller: _current,
            label: 'Senha atual',
            prefixIcon: Icons.lock_outline,
            obscure: true,
            enabled: enabled,
            onChanged: (_) => vm.clearFieldError('currentPassword'),
            validator: (v) => server('currentPassword', Validators.loginPassword(v)),
          ),
          AppTextField(
            controller: _next,
            label: 'Nova senha',
            helperText: 'Mínimo de 8 caracteres, com letras e números.',
            prefixIcon: Icons.lock_reset_outlined,
            obscure: true,
            enabled: enabled,
            onChanged: (_) => vm.clearFieldError('newPassword'),
            validator: (v) => server('newPassword', Validators.newPassword(v)),
          ),
          AppTextField(
            controller: _confirm,
            label: 'Confirmar nova senha',
            prefixIcon: Icons.lock_reset_outlined,
            obscure: true,
            enabled: enabled,
            validator: Validators.confirmPassword(() => _next.text),
            onFieldSubmitted: (_) => _submit(),
          ),
          AppButton(label: 'Alterar senha', loading: vm.loading, onPressed: _submit),
        ],
      ),
    );
  }
}

/// Tema: claro, escuro ou o padrão do sistema.
class _ThemePicker extends StatelessWidget {
  const _ThemePicker();

  @override
  Widget build(BuildContext context) {
    final mode = context.select<ThemeViewModel, ThemeMode>((vm) => vm.mode);
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<ThemeMode>(
        segments: const [
          ButtonSegment(value: ThemeMode.light, label: Text('Claro'), icon: Icon(Icons.light_mode_outlined)),
          ButtonSegment(value: ThemeMode.dark, label: Text('Escuro'), icon: Icon(Icons.dark_mode_outlined)),
          ButtonSegment(value: ThemeMode.system, label: Text('Sistema'), icon: Icon(Icons.brightness_auto_outlined)),
        ],
        selected: {mode},
        onSelectionChanged: (s) => context.read<ThemeViewModel>().setMode(s.first),
      ),
    );
  }
}

class _LogoutTile extends StatelessWidget {
  const _LogoutTile();

  Future<void> _confirm(BuildContext context) async {
    final session = context.read<SessionViewModel>();
    final navigator = Navigator.of(context);
    final ok = await showConfirmDialog(
      context,
      title: 'Sair do aplicativo?',
      message: 'Você precisará entrar novamente para usar o app.',
      confirmLabel: 'Sair',
      destructive: true,
    );
    if (!ok) return;
    // Fecha as Configurações antes: a tela de login assume o lugar da área logada.
    navigator.popUntil((r) => r.isFirst);
    await session.signOut();
  }

  @override
  Widget build(BuildContext context) => _SettingsTile(
        icon: Icons.logout,
        title: 'Sair do aplicativo',
        danger: true,
        onTap: () => _confirm(context),
      );
}
