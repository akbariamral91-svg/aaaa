import 'dart:async';

import 'package:flutter/material.dart';

import '../crypto/crypto_core.dart';
import '../crypto/crypto_service.dart';
import '../utils/decrypt_lock.dart';
import '../utils/digits.dart';
import '../utils/file_utils.dart';
import '../widgets/common.dart';
import '../widgets/secure_scaffold_mixin.dart';
import 'translate_screen.dart';

const int _maxInputBytes = 7 * 1024 * 1024;
const int _maxInlineChars = 3500;

class DecryptScreen extends StatefulWidget {
  const DecryptScreen({super.key});

  @override
  State<DecryptScreen> createState() => _DecryptScreenState();
}

class _DecryptScreenState extends State<DecryptScreen>
    with SecureScreenMixin<DecryptScreen> {
  final _input = TextEditingController();
  final _key = TextEditingController();
  final _lock = DecryptLock();

  String? _pickedName;
  String? _pickedContent;
  bool _busy = false;
  String? _error;
  String? _resultText;
  String? _resultPath;
  String? _resultFileName;
  Duration? _lockLeft;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _refreshLock();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _refreshLock());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _input.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _refreshLock() async {
    final left = await _lock.remaining();
    if (!mounted) return;
    if (left != _lockLeft) setState(() => _lockLeft = left);
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return toPersianDigits('$m:$s');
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

  Future<void> _decrypt() async {
    setState(() {
      _error = null;
      _resultText = null;
      _resultPath = null;
    });

    final left = await _lock.remaining();
    if (left != null) {
      setState(() => _lockLeft = left);
      return;
    }

    final raw = (_pickedContent ?? _input.text).trim();
    final key = normalizeDigits(_key.text);
    if (raw.isEmpty) {
      setState(() => _error = 'ورودی خالی است');
      return;
    }
    if (!RegExp(r'^TGCB\d+\.').hasMatch(raw)) {
      setState(() => _error = 'این داده در قالب پشتیبانی‌شده نیست');
      return;
    }
    if (key.isEmpty || key.length > 128) {
      setState(() => _error = 'کلید باید بین ۱ تا ۱۲۸ رقم باشد');
      return;
    }

    setState(() => _busy = true);
    final outcome = await CryptoService.decrypt(raw, key);
    if (!mounted) return;
    // Clear the key right after the operation; it is never stored.
    _key.clear();

    if (!outcome.ok) {
      if (outcome.error == CryptoErrorKind.unsupportedFormat) {
        setState(() {
          _busy = false;
          _error = 'این داده در قالب پشتیبانی‌شده نیست';
        });
        return;
      }
      final locked = await _lock.recordFailure();
      final remaining = await _lock.attemptsLeft();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'کلید اشتباه است یا داده دستکاری/خراب شده است';
        if (locked == null && remaining <= 2) {
          _error = '$_error\n(تعداد تلاش باقی‌مانده: ${toPersianDigits('$remaining')})';
        }
      });
      await _refreshLock();
      return;
    }

    await _lock.reset();
    final plain = outcome.data;
    if (plain.length <= _maxInlineChars) {
      setState(() {
        _busy = false;
        _resultText = plain;
        _lockLeft = null;
      });
    } else {
      final name = 'decrypted-${timestampForFileName()}.txt';
      try {
        final path = await writeTempTextFile(name, plain);
        if (!mounted) return;
        setState(() {
          _busy = false;
          _resultText = plain;
          _resultPath = path;
          _resultFileName = name;
          _lockLeft = null;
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

  void _openTranslate() {
    var text = _resultText ?? '';
    if (text.length > 3000) text = text.substring(0, 3000);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TranslateScreen(initialText: text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locked = _lockLeft != null;
    final longResult = _resultText != null && _resultText!.length > _maxInlineChars;
    return Scaffold(
      appBar: AppBar(title: const Text('رمزگشایی متن')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_pickedName == null)
              TextField(
                controller: _input,
                minLines: 5,
                maxLines: 10,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'متن رمزنگاری‌شده (TGCB1...)',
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
              label: const Text('انتخاب فایل txt'),
              onPressed: _busy ? null : _pickFile,
            ),
            const SizedBox(height: 16),
            KeyField(controller: _key, maxDigits: 128),
            const SizedBox(height: 16),
            if (locked)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'به‌دلیل تلاش‌های ناموفق، رمزگشایی قفل شد. زمان باقی‌مانده: ${_fmt(_lockLeft!)}',
                  ),
                ),
              ),
            FilledButton.icon(
              icon: const Icon(Icons.lock_open),
              label: const Text('رمزگشایی'),
              onPressed: (_busy || locked) ? null : _decrypt,
            ),
            const SizedBox(height: 16),
            if (_busy) const Center(child: CircularProgressIndicator()),
            if (_error != null) ErrorText(_error!),
            if (_resultText != null && !longResult)
              ResultCard(text: _resultText!, onShare: () => shareText(_resultText!)),
            if (_resultPath != null)
              FileResultCard(
                fileName: _resultFileName!,
                note: 'متن رمزگشایی‌شده طولانی است؛ آن را در فایل ذخیره کنید.',
                onShare: () => shareTextFile(_resultPath!),
                onSave: _saveFile,
              ),
            if (_resultText != null) ...[
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                icon: const Icon(Icons.translate),
                label: const Text('ترجمه'),
                onPressed: _openTranslate,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
