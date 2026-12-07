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
      radius: 18,
      padding: const EdgeInsets.all(24),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(context, 'تسجيل الدخول', 'Sign in'),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tr(
                context,
                'أدخل بيانات حساب المالك لمتابعة الأداء والتقارير',
                'Enter your owner account details to access live reports',
              ),
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: identifier,
              autofillHints: const [AutofillHints.username],
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                prefixIcon: const Icon(
                  Icons.person_outline_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
                labelText: tr(
                  context,
                  'الهاتف أو البريد الإلكتروني',
                  'Phone or email',
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: password,
              obscureText: obscure,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => submit(),
              decoration: InputDecoration(
                prefixIcon: const Icon(
                  Icons.lock_outline_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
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
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => setState(() => advanced = !advanced),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  foregroundColor: AppColors.textSecondary,
                ),
                icon: Icon(
                  advanced
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.dns_outlined,
                  size: 16,
                ),
                label: Text(
                  tr(context, 'عنوان الخادم', 'Server URL'),
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
            ),
            if (advanced) ...[
              const SizedBox(height: 4),
              TextField(
                controller: server,
                keyboardType: TextInputType.url,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.link_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                  labelText: tr(context, 'عنوان الخادم', 'Server URL'),
                ),
              ),
            ],
            if (message != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.roseSoft,
                  border: Border.all(color: AppColors.roseBorder),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: AppColors.rose,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        message,
                        style: const TextStyle(
                          color: AppColors.rose,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: widget.owner.authenticating ? null : submit,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: widget.owner.authenticating
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.surface,
                      ),
                    )
                  : Text(tr(context, 'دخول إلى البوابة', 'Continue to portal')),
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
    constraints: BoxConstraints(minHeight: wide ? 410 : 0),
    padding: EdgeInsets.all(wide ? 32 : 20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.obsidian, Color(0xFF13203D)],
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x260B1120),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: ActionChip(
            backgroundColor: AppColors.portalSelection,
            side: const BorderSide(color: AppColors.portalSelectionBorder),
            avatar: const Icon(
              Icons.language,
              size: 15,
              color: AppColors.portalIcon,
            ),
            label: const Text(
              'AR / EN',
              style: TextStyle(
                color: AppColors.textInverse,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: onLanguageChanged,
          ),
        ),
        SizedBox(height: wide ? 28 : 10),
        Container(
          padding: EdgeInsets.all(wide ? 16 : 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x332563EB),
                blurRadius: 20,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Image.asset(
            'assets/threedigit-logo.png',
            width: wide ? 96 : 64,
            height: wide ? 96 : 64,
            fit: BoxFit.contain,
            semanticLabel: 'Three Digit Software',
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Threedigit Accounting PRO',
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            color: AppColors.textInverse,
            fontWeight: FontWeight.w800,
            fontSize: wide ? 26 : 20,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 8),
        StatusPill(
          background: AppColors.portalSelection,
          borderColor: AppColors.portalSelectionBorder,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Text(
            tr(context, 'بوابة المالك · قراءة وتحليلات', 'Owner Portal · Live Analytics'),
            style: const TextStyle(
              color: AppColors.portalIcon,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(height: wide ? 24 : 8),
      ],
    ),
  );
}
