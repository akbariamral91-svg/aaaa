import 'package:flutter/material.dart';

import '../crypto/crypto_service.dart';
import '../crypto/key_generator.dart';
import '../utils/digits.dart';
import '../utils/file_utils.dart';
import '../widgets/common.dart';
import '../widgets/secure_scaffold_mixin.dart';

const int _maxInputBytes = 5 * 1024 * 1024;
const int _maxInlineChars = 3500;

class EncryptScreen extends StatefulWidget {
  const EncryptScreen({super.key});

  @override
  State<EncryptScreen> createState() => _EncryptScreenState();
}

class _EncryptScreenState extends State<EncryptScreen>
    with SecureScreenMixin<EncryptScreen> {
  final _text = TextEditingController();
  final _key = TextEditingController();

  String? _pickedName;
  String? _pickedContent;
  bool _busy = false;
  String? _error;
  String? _resultText;
  String? _resultPath;
  String? _resultFileName;

  @override
  void dispose() {
    _text.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final picked = await pickTextFile(maxBytes: _maxInputBytes);
      if (picked == null) return;
      setState(() {
        _pickedName = picked.name;
        _pickedContent = picked.content;
        _error = null;
      });
    } on FileInputException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'خواندن فایل ممکن نشد');
    }
  }

  void _clearPicked() => setState(() {
        _pickedName = null;
        _pickedContent = null;
      });

  void _generateKey() {
    setState(() => _key.text = generateNumericKey(30));
  }

  Future<void> _encrypt() async {
    final input = _pickedContent ?? _text.text;
    final key = normalizeDigits(_key.text);
    setState(() {
      _error = null;
      _resultText = null;
      _resultPath = null;
    });

    if (input.trim().isEmpty) {
      setState(() => _error = 'ورودی خالی است');
      return;
    }
    if (key.length < 12 || key.length > 128) {
      setState(() => _error = 'کلید باید بین ۱۲ تا ۱۲۸ رقم باشد');
      return;
    }

    setState(() => _busy = true);
    final outcome = await CryptoService.encrypt(input, key);
    if (!mounted) return;

    if (!outcome.ok) {
      setState(() {
        _busy = false;
        _error = 'رمزنگاری انجام نشد؛ حجم متن بیش از ۵ مگابایت یا ورودی نامعتبر است';
      });
      return;
    }

    // Clear the key after a successful operation; it is never stored.
    _key.clear();

    final out = outcome.data;
    if (out.length <= _maxInlineChars) {
      setState(() {
        _busy = false;
        _resultText = out;
      });
    } else {
      final name = 'encrypted-${timestampForFileName()}.txt';
      try {
        final path = await writeTempTextFile(name, out);
        if (!mounted) return;
        setState(() {
          _busy = false;
          _resultPath = path;
          _resultFileName = name;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error = 'ذخیره فایل ممکن نشد';
        });
      }
    }
  }

  Future<void> _saveFile() async {
    try {
      final ok = await saveTextFileCopy(_resultFileName!, _resultPath!);
      if (mounted && ok) showMessage(context, 'ذخیره شد');
    } catch (_) {
      if (mounted) showMessage(context, 'ذخیره فایل ممکن نشد');
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyLen = _key.text.length;
    return Scaffold(
      appBar: AppBar(title: const Text('رمزنگاری متن')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_pickedName == null)
              TextField(
                controller: _text,
                minLines: 5,
                maxLines: 10,
                decoration: const InputDecoration(
                  labelText: 'متن برای رمزنگاری',
                  border: OutlineInputBorder(),
                ),
              )
            else
              InputChip(
                avatar: const Icon(Icons.description),
                label: Text(_pickedName!, textDirection: TextDirection.ltr),
                onDeleted: _clearPicked,
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.attach_file),
              label: const Text('انتخاب فایل txt (حداکثر ۵ مگابایت)'),
              onPressed: _busy ? null : _pickFile,
            ),
            const SizedBox(height: 16),
            KeyField(
              controller: _key,
              maxDigits: 128,
              onChanged: (_) => setState(() {}),
            ),
            if (keyLen > 0 && keyLen < 20)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'کلید کوتاه است؛ ۲۰ رقم یا بیشتر توصیه می‌شود',
                  style: TextStyle(color: Theme.of(context).colorScheme.tertiary),
                ),
              ),
            const SizedBox(height: 8),
            TextButton.icon(
              icon: const Icon(Icons.casino),
              label: const Text('تولید کلید'),
              onPressed: _busy ? null : _generateKey,
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              icon: const Icon(Icons.lock),
              label: const Text('رمزنگاری'),
              onPressed: _busy ? null : _encrypt,
            ),
            const SizedBox(height: 16),
            if (_busy) const Center(child: CircularProgressIndicator()),
            if (_error != null) ErrorText(_error!),
            if (_resultText != null)
              ResultCard(
                text: _resultText!,
                onShare: () => shareText(_resultText!),
              ),
            if (_resultPath != null)
              FileResultCard(
                fileName: _resultFileName!,
                note: 'خروجی طولانی است و در یک فایل متنی ذخیره شد.',
                onShare: () => shareTextFile(_resultPath!),
                onSave: _saveFile,
              ),
          ],
        ),
      ),
    );
  }
}
