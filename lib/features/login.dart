import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import '../core/design.dart';
import '../core/owner_api.dart';
import '../core/owner_state.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.owner});
  final OwnerState owner;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final identifier = TextEditingController();
  final password = TextEditingController();
  late final server = TextEditingController(text: widget.owner.loginServer);
  bool obscure = true;
  bool advanced = false;
  String? error;

  @override
  void dispose() {
    identifier.dispose();
    password.dispose();
    server.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (identifier.text.trim().isEmpty || password.text.isEmpty) {
      setState(() => error = 'required');
      return;
    }
    try {
      serverUri(server.text);
    } on FormatException {
      setState(() => error = 'server');
      return;
    }
    setState(() => error = null);
    try {
      await widget.owner.login(
        server.text,
        identifier.text.trim(),
        password.text,
      );
      if (mounted) password.clear();
    } on DioException catch (failure) {
      if (!mounted) return;
      setState(
        () => error = switch (failure.response?.statusCode) {
          429 => 'rate',
          401 || 422 => 'credentials',
          _ => 'network',
        },
      );
    } catch (_) {
      if (mounted) setState(() => error = 'network');
    }
  }

  @override
  Widget build(BuildContext context) {
    final message = switch (error) {
      'required' => tr(
        context,
        'أدخل بيانات تسجيل الدخول.',
        'Enter your sign-in details.',
      ),
      'server' => tr(
        context,
        'أدخل عنوان خادم صالحًا.',
        'Enter a valid server URL.',
      ),
      'rate' => tr(
        context,
        'محاولات كثيرة. أعد المحاولة بعد دقيقة.',
        'Too many attempts. Try again in a minute.',
      ),
      'credentials' => tr(
        context,
        'تعذّر تسجيل الدخول بهذه البيانات.',
        'These credentials could not be verified.',
      ),
      'network' => tr(
        context,
        'تعذّر الاتصال أو قراءة استجابة الخادم.',
        'Could not connect or read the server response.',
      ),
      _ => null,
    };
    final form = Panel(
      radius: 16,
      padding: const EdgeInsets.all(24),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: identifier,
              autofillHints: const [AutofillHints.username],
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                labelText: tr(
                  context,
                  'الهاتف أو البريد الإلكتروني',
                  'Phone or email',
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: password,
              obscureText: obscure,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => submit(),
              decoration: InputDecoration(
                labelText: tr(context, 'كلمة المرور', 'Password'),
                suffixIcon: IconButton(
                  tooltip: tr(
                    context,
                    'إظهار أو إخفاء كلمة المرور',
                    'Show or hide password',
                  ),
                  onPressed: () => setState(() => obscure = !obscure),
                  icon: Icon(
                    obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => advanced = !advanced),
              child: Text(tr(context, 'عنوان الخادم', 'Server URL')),
            ),
            if (advanced)
              TextField(
                controller: server,
                keyboardType: TextInputType.url,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: tr(context, 'عنوان الخادم', 'Server URL'),
                ),
              ),
            if (message != null)
              Text(message, style: const TextStyle(color: AppColors.rose)),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: widget.owner.authenticating ? null : submit,
              child: widget.owner.authenticating
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(tr(context, 'تسجيل الدخول', 'Sign in')),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 800;
            final inset = wide ? 32.0 : 16.0;
            final brand = _LoginBrand(
              wide: wide,
              onLanguageChanged: widget.owner.toggleLanguage,
            );
            final signIn = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                form,
                const SizedBox(height: 16),
                const Text(
                  '© 2026 Three Digit Software. All rights reserved.',
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            );
            return SingleChildScrollView(
              padding: EdgeInsets.all(inset),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - inset * 2)
                      .clamp(0.0, double.infinity)
                      .toDouble(),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: wide ? 960 : 480),
                    child: wide
                        ? Row(
                            children: [
                              Expanded(child: brand),
                              const SizedBox(width: 24),
                              Expanded(child: signIn),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              brand,
                              const SizedBox(height: 16),
                              signIn,
                            ],
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LoginBrand extends StatelessWidget {
  const _LoginBrand({required this.wide, required this.onLanguageChanged});

  final bool wide;
  final VoidCallback onLanguageChanged;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: wide ? 390 : 0),
    padding: EdgeInsets.all(wide ? 32 : 16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      color: AppColors.obsidian,
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: ActionChip(
            backgroundColor: AppColors.portalSelection,
            side: const BorderSide(color: AppColors.portalSelectionBorder),
            label: const Text(
              'AR / EN',
              style: TextStyle(color: AppColors.textInverse),
            ),
            onPressed: onLanguageChanged,
          ),
        ),
        SizedBox(height: wide ? 30 : 8),
        Image.asset(
          'assets/threedigit-logo.png',
          width: wide ? 144 : 88,
          height: wide ? 144 : 88,
          fit: BoxFit.contain,
          semanticLabel: 'Three Digit Software',
        ),
        const SizedBox(height: 12),
        Text(
          'Threedigit Accounting PRO',
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            color: AppColors.textInverse,
            fontWeight: FontWeight.w800,
            fontSize: wide ? 30 : 21,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tr(context, 'بوابة المالك', 'Owner Portal'),
          style: const TextStyle(color: AppColors.borderStrong),
        ),
        SizedBox(height: wide ? 28 : 12),
      ],
    ),
  );
}
