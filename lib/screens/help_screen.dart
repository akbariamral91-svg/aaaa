import 'package:flutter/material.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  Widget _item(String title, String body) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            Text(body),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('راهنما')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _item('رمزنگاری متن',
                'متن را بنویسید یا فایل txt انتخاب کنید، یک کلید عددی (حداقل ۱۲ رقم، پیشنهاد ۲۰ رقم یا بیشتر) وارد کنید و خروجی TGCB1 را بگیرید. خروجی با ربات تلگرام سازگار است.'),
            _item('رمزگشایی متن',
                'متن رمزنگاری‌شده (شروع‌شده با TGCB) را بچسبانید یا فایل بدهید و همان کلید را وارد کنید. پس از ۵ تلاش ناموفق، رمزگشایی ۱۵ دقیقه قفل می‌شود.'),
            _item('ترجمه متن',
                'ترجمه فارسی و انگلیسی به‌صورت آفلاین روی گوشی انجام می‌شود. در اولین استفاده، مدل‌های زبان دانلود می‌شوند و به اینترنت نیاز است.'),
            _item('تولید کلید عددی جدید',
                'کلید تصادفی امن با طول ۱۲ تا ۱۰۰ رقم بسازید و با لمس آن کپی کنید.'),
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'هشدار: برنامه هیچ‌وقت کلید را ذخیره نمی‌کند. اگر کلید را گم کنید، بازیابی متن رمزنگاری‌شده ممکن نیست. کلید را در یک مدیر رمز عبور نگه دارید.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
