import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../crypto/key_generator.dart';
import '../utils/digits.dart';
import '../widgets/common.dart';
import '../widgets/secure_scaffold_mixin.dart';

class GenerateKeyScreen extends StatefulWidget {
  const GenerateKeyScreen({super.key});

  @override
  State<GenerateKeyScreen> createState() => _GenerateKeyScreenState();
}

class _GenerateKeyScreenState extends State<GenerateKeyScreen>
    with SecureScreenMixin<GenerateKeyScreen> {
  double _length = 30;
  late String _key;
  Timer? _clipTimer;
  String? _copied;

  @override
  void initState() {
    super.initState();
    _key = generateNumericKey(_length.round());
  }

  @override
  void dispose() {
    _clipTimer?.cancel();
    super.dispose();
  }

  void _regenerate() {
    setState(() => _key = generateNumericKey(_length.round()));
  }

  Future<void> _copy() async {
    final value = _key;
    await Clipboard.setData(ClipboardData(text: value));
    _copied = value;
    // Best effort: clear the clipboard 60 seconds later if it still holds the key.
    _clipTimer?.cancel();
    _clipTimer = Timer(const Duration(seconds: 60), () async {
      final current = await Clipboard.getData(Clipboard.kTextPlain);
      if (current?.text == _copied) {
        await Clipboard.setData(const ClipboardData(text: ''));
      }
    });
    if (mounted) showMessage(context, 'کلید کپی شد (بعد از ۶۰ ثانیه از کلیپ‌بورد پاک می‌شود)');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('تولید کلید عددی جدید')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('طول کلید: ${toPersianDigits(_length.round().toString())} رقم'),
            Slider(
              value: _length,
              min: 12,
              max: 100,
              divisions: 88,
              label: toPersianDigits(_length.round().toString()),
              onChanged: (v) => setState(() => _length = v),
              onChangeEnd: (_) => _regenerate(),
            ),
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _copy,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _key,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 24,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Center(child: Text('برای کپی، روی کلید بزنید')),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('تولید کلید جدید'),
              onPressed: _regenerate,
            ),
            const SizedBox(height: 16),
            Card(
              color: scheme.errorContainer,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'این کلید را همین حالا در یک مدیر رمز عبور ذخیره کنید. برنامه کلید را ذخیره نمی‌کند؛ اگر گم شود، بازیابی ممکن نیست.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
