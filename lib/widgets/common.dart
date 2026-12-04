import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/digits.dart';

/// Shows a short snackbar message.
void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Obscured digits-only key field with no suggestions / learning.
class KeyField extends StatefulWidget {
  final TextEditingController controller;
  final int maxDigits;
  final String label;
  final ValueChanged<String>? onChanged;

  const KeyField({
    super.key,
    required this.controller,
    required this.maxDigits,
    this.label = 'کلید عددی',
    this.onChanged,
  });

  @override
  State<KeyField> createState() => _KeyFieldState();
}

class _KeyFieldState extends State<KeyField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: _obscure,
      enableSuggestions: false,
      autocorrect: false,
      enableIMEPersonalizedLearning: false,
      keyboardType: TextInputType.number,
      textDirection: TextDirection.ltr,
      inputFormatters: [DigitsInputFormatter(widget.maxDigits)],
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        labelText: widget.label,
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}

/// Selectable monospace result box with Copy and Share buttons.
class ResultCard extends StatelessWidget {
  final String text;
  final VoidCallback onShare;

  const ResultCard({super.key, required this.text, required this.onShare});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: SelectableText(
            text,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('کپی'),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: text));
                  if (context.mounted) showMessage(context, 'کپی شد');
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.share),
                label: const Text('اشتراک‌گذاری'),
                onPressed: onShare,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Share / Save buttons for a result stored in a .txt file.
class FileResultCard extends StatelessWidget {
  final String fileName;
  final String note;
  final VoidCallback onShare;
  final VoidCallback onSave;

  const FileResultCard({
    super.key,
    required this.fileName,
    required this.note,
    required this.onShare,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(note),
        const SizedBox(height: 4),
        Text(
          fileName,
          textDirection: TextDirection.ltr,
          style: const TextStyle(fontFamily: 'monospace'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.share),
                label: const Text('اشتراک‌گذاری'),
                onPressed: onShare,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.save_alt),
                label: const Text('ذخیره'),
                onPressed: onSave,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Red error text.
class ErrorText extends StatelessWidget {
  final String text;
  const ErrorText(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      );
}
