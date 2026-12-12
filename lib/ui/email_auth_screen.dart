import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/ui/main/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Connexion ou création de compte par e-mail et mot de passe (Firebase,
/// gratuit sur le plan Spark). Vérification de l'adresse par e-mail et
/// « mot de passe oublié ».
class EmailAuthScreen extends ConsumerStatefulWidget {
  final bool register;
  const EmailAuthScreen({super.key, this.register = false});

  @override
  ConsumerState<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends ConsumerState<EmailAuthScreen> {
  late bool _register = widget.register;
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _busy = false;
  bool _show = false;

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

  @override
  void dispose() {
    for (final c in [_name, _email, _pass, _pass2]) {
      c.dispose();
    }
    super.dispose();
  }

  String _message(AuthFailure f) => context.tr(switch (f) {
        AuthFailure.invalidEmail => 'Adresse e-mail invalide.',
        AuthFailure.wrongPassword => 'E-mail ou mot de passe incorrect.',
        AuthFailure.emailInUse =>
          'Un compte existe déjà avec cette adresse. Connecte-toi.',
        AuthFailure.weakPassword =>
          'Mot de passe trop faible : 8 caractères minimum.',
        AuthFailure.tooManyRequests =>
          'Trop de tentatives. Réessaie dans quelques minutes.',
        AuthFailure.network => 'Pas de connexion Internet. Réessaie.',
        AuthFailure.notConfigured =>
          'La connexion par e-mail n\'est pas encore activée.',
        _ => 'Connexion impossible. Réessaie plus tard.',
      });

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final auth = ref.read(authServiceProvider);
    try {
      if (_register) {
        await auth.registerWithEmail(_name.text, _email.text, _pass.text);
      } else {
        await auth.signInWithEmail(_email.text, _pass.text);
      }
      await GuestMode.set(false);
      if (!mounted) return;
      if (_register) {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            icon: const Icon(Icons.mark_email_read_outlined, size: 44),
            title: Text(c.tr('Compte créé')),
            content: Text(c.tr(
                'Un e-mail de vérification a été envoyé à {email}. Ouvre le lien qu’il contient pour confirmer ton adresse (pense à regarder dans les spams).',
                {'email': _email.text.trim()})),
            actions: [
              FilledButton(
                  onPressed: () => Navigator.pop(c), child: const Text('OK')),
            ],
          ),
        );
        if (!mounted) return;
      }
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainScreen()), (_) => false);
    } on AuthException catch (e) {
      if (mounted) _snack(_message(e.reason));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (!_emailRe.hasMatch(email)) {
      _snack(context.tr('Saisis d’abord ton adresse e-mail.'));
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(authServiceProvider).sendPasswordReset(email);
      if (mounted) {
        _snack(context.tr(
            'Si un compte existe pour {email}, un e-mail pour changer le mot de passe vient d’être envoyé.',
            {'email': email}));
      }
    } on AuthException catch (e) {
      if (mounted) _snack(_message(e.reason));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eye = IconButton(
      icon: Icon(
          _show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
      onPressed: () => setState(() => _show = !_show),
    );
    return Scaffold(
      appBar: AppBar(
          title: Text(context
              .tr(_register ? 'Créer un compte' : 'Connexion par e-mail'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                    value: false, label: Text(context.tr('Se connecter'))),
                ButtonSegment(
                    value: true, label: Text(context.tr('Créer un compte'))),
              ],
              selected: {_register},
              onSelectionChanged: (v) => setState(() => _register = v.first),
            ),
            const SizedBox(height: 20),
            if (_register) ...[
              TextFormField(
                key: const Key('email-name'),
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                    labelText: context.tr('Prénom ou pseudo'),
                    prefixIcon: const Icon(Icons.person_outline)),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? context.tr('Champ obligatoire')
                    : null,
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              key: const Key('email-address'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                  labelText: context.tr('Adresse e-mail'),
                  prefixIcon: const Icon(Icons.alternate_email)),
              validator: (v) => _emailRe.hasMatch((v ?? '').trim())
                  ? null
                  : context.tr('Adresse e-mail invalide.'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('email-password'),
              controller: _pass,
              obscureText: !_show,
              autofillHints: [
                _register ? AutofillHints.newPassword : AutofillHints.password
              ],
              decoration: InputDecoration(
                  labelText: context.tr('Mot de passe'),
                  helperText:
                      _register ? context.tr('8 caractères minimum') : null,
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: eye),
              validator: (v) => (v ?? '').length < (_register ? 8 : 1)
                  ? context.tr(_register
                      ? 'Mot de passe trop faible : 8 caractères minimum.'
                      : 'Champ obligatoire')
                  : null,
            ),
            if (_register) ...[
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('email-password2'),
                controller: _pass2,
                obscureText: !_show,
                decoration: InputDecoration(
                    labelText: context.tr('Confirme le mot de passe'),
                    prefixIcon: const Icon(Icons.lock_outline)),
                validator: (v) => v != _pass.text
                    ? context.tr('Les mots de passe ne correspondent pas.')
                    : null,
              ),
            ],
            if (!_register)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  key: const Key('email-forgot'),
                  onPressed: _busy ? null : _forgot,
                  child: Text(context.tr('Mot de passe oublié ?')),
                ),
              ),
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: FilledButton(
                key: const Key('email-submit'),
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(context
                        .tr(_register ? 'Créer mon compte' : 'Se connecter')),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Icon(Icons.verified_user_outlined,
                  size: 16, color: context.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                    context.tr(
                        'Ton mot de passe est géré par Google Firebase : CarAudit365 ne le voit jamais.'),
                    style: TextStyle(color: context.muted, fontSize: 12.5)),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
