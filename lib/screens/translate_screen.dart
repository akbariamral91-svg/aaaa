import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';

import '../widgets/common.dart';

const int _maxChars = 3000;
const String _kFailMessage = 'ترجمه انجام نشد. بعداً دوباره تلاش کنید.';

class TranslateScreen extends StatefulWidget {
  final String initialText;
  const TranslateScreen({super.key, this.initialText = ''});

  @override
  State<TranslateScreen> createState() => _TranslateScreenState();
}

class _TranslateScreenState extends State<TranslateScreen> {
  late final TextEditingController _input;
  final _modelManager = OnDeviceTranslatorModelManager();

  bool _faToEn = true;
  bool _busy = false;
  String _status = '';
  String? _error;
  String? _result;

  @override
  void initState() {
    super.initState();
    _input = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _ensureModel(TranslateLanguage lang) async {
    final code = lang.bcpCode;
    if (await _modelManager.isModelDownloaded(code)) return;
    if (mounted) {
      setState(() => _status = 'در حال دانلود مدل زبان (فقط بار اول، نیاز به اینترنت)...');
    }
    final ok = await _modelManager.downloadModel(code, isWifiRequired: false);
    if (!ok) throw StateError('model download failed');
  }

  Future<void> _translate() async {
    final text = _input.text.trim();
    setState(() {
      _error = null;
      _result = null;
    });
    if (text.isEmpty) {
      setState(() => _error = 'ورودی خالی است');
      return;
    }
    if (text.length > _maxChars) {
      setState(() => _error = 'متن نباید بیش از ۳۰۰۰ نویسه باشد');
      return;
    }

    final source = _faToEn ? TranslateLanguage.persian : TranslateLanguage.english;
    final target = _faToEn ? TranslateLanguage.english : TranslateLanguage.persian;

    setState(() {
      _busy = true;
      _status = 'در حال آماده‌سازی...';
    });

    OnDeviceTranslator? translator;
    try {
      await _ensureModel(source);
      await _ensureModel(target);
      if (mounted) setState(() => _status = 'در حال ترجمه...');
      translator = OnDeviceTranslator(sourceLanguage: source, targetLanguage: target);
      final out = await translator.translateText(text);
      if (!mounted) return;
      setState(() => _result = out);
    } catch (_) {
      if (mounted) setState(() => _error = _kFailMessage);
    } finally {
      await translator?.close();
      if (mounted) {
        setState(() {
          _busy = false;
          _status = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ترجمه متن')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('فارسی ← انگلیسی')),
                ButtonSegment(value: false, label: Text('انگلیسی ← فارسی')),
              ],
              selected: {_faToEn},
              onSelectionChanged: _busy
                  ? null
                  : (s) => setState(() {
                        _faToEn = s.first;
                        _result = null;
                      }),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _input,
              minLines: 5,
              maxLines: 10,
              maxLength: _maxChars,
              decoration: const InputDecoration(
                labelText: 'متن برای ترجمه',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              icon: const Icon(Icons.translate),
              label: const Text('ترجمه'),
              onPressed: _busy ? null : _translate,
            ),
            const SizedBox(height: 16),
            if (_busy) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Text(_status),
            ],
            if (_error != null) ErrorText(_error!),
            if (_result != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SelectableText(_result!),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('کپی'),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: _result!));
                  if (context.mounted) showMessage(context, 'کپی شد');
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
