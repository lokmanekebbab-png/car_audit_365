import 'package:caraudit/constants/strings.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// « Contacte-nous » : sujet, VIN, message. Le message est préparé puis
/// copié avec l'adresse du support (aucun envoi automatique).
class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  static const _subjects = [
    "Je n'ai pas reçu le rapport",
    "J'ai besoin d'une facture",
    'Coopération commerciale',
    'Réclamation',
    'Autre',
  ];
  String _subject = _subjects.first;
  final _email = TextEditingController();
  final _vin = TextEditingController();
  final _message = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _vin.dispose();
    _message.dispose();
    super.dispose();
  }

  String get _supportEmail =>
      CONTACT_EMAIL.isEmpty ? 'support@caraudit365.com' : CONTACT_EMAIL;

  Future<void> _send() async {
    final text = 'À : $_supportEmail\n'
        'Sujet : $_subject\n'
        'Email : ${_email.text}\n'
        'VIN : ${_vin.text}\n\n'
        '${_message.text}';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.tr('Message prêt')),
        content: Text(c.tr(
            'Ton message a été copié. Colle-le dans un email à {mail}.',
            {'mail': _supportEmail})),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))
        ],
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(context.tr(t)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Contacte-nous'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _label('Votre email'),
          TextField(
              controller: _email, keyboardType: TextInputType.emailAddress),
          _label('Sujet'),
          DropdownButtonFormField<String>(
            isExpanded: true, value: _subject,
            items: [
              for (final s in _subjects)
                DropdownMenuItem(value: s, child: Text(context.tr(s))),
            ],
            onChanged: (v) => setState(() => _subject = v ?? _subject),
          ),
          _label('Numéro VIN de la voiture que vous avez vérifiée'),
          TextField(
            controller: _vin,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(hintText: '1VWBN7A35CCXXXXXX'),
          ),
          _label('Votre message'),
          TextField(controller: _message, maxLines: 5),
          const SizedBox(height: 24),
          ElevatedButton(
              onPressed: _send, child: Text(context.tr('Continuer'))),
        ],
      ),
    );
  }
}
