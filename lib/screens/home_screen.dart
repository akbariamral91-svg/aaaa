import 'package:flutter/material.dart';

import 'decrypt_screen.dart';
import 'encrypt_screen.dart';
import 'generate_key_screen.dart';
import 'help_screen.dart';
import 'translate_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Widget _button(BuildContext context, IconData icon, String label, Widget screen) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: FilledButton.tonalIcon(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(58)),
        icon: Icon(icon),
        label: Text(label, style: const TextStyle(fontSize: 17)),
        onPressed: () => _open(context, screen),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crypto Box'), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 8),
            Icon(Icons.lock, size: 72, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 20),
            _button(context, Icons.lock_outline, 'رمزنگاری متن', const EncryptScreen()),
            _button(context, Icons.lock_open, 'رمزگشایی متن', const DecryptScreen()),
            _button(context, Icons.translate, 'ترجمه متن', const TranslateScreen()),
            _button(context, Icons.vpn_key, 'تولید کلید عددی جدید', const GenerateKeyScreen()),
            _button(context, Icons.help_outline, 'راهنما', const HelpScreen()),
          ],
        ),
      ),
    );
  }
}
