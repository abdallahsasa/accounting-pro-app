import 'package:material_ui/material_ui.dart';

import '../core/design.dart';
import '../core/owner_state.dart';

class UnlockScreen extends StatefulWidget {
  const UnlockScreen({super.key, required this.owner});
  final OwnerState owner;

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
  bool failed = false;

  Future<void> unlock() async {
    final unlocked = await widget.owner.unlock();
    if (mounted) setState(() => failed = !unlocked);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'بوابة المالك', 'Owner Portal')),
      actions: [
        TextButton(
          onPressed: widget.owner.toggleLanguage,
          child: const Text(
            'AR / EN',
            style: TextStyle(color: AppColors.textInverse),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.lock_outline,
                    color: AppColors.blue,
                    size: 44,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr(context, 'الجلسة مقفلة', 'Session locked'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  if (failed)
                    Text(
                      tr(
                        context,
                        'تعذّر فتح الجلسة. أعد المحاولة أو سجّل الدخول بكلمة المرور.',
                        'Could not unlock. Try again or sign in with your password.',
                      ),
                    ),
                  FilledButton.icon(
                    onPressed: widget.owner.authenticating ? null : unlock,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(
                      tr(context, 'فك القفل بالبصمة', 'Unlock with biometrics'),
                    ),
                  ),
                  TextButton(
                    onPressed: widget.owner.authenticating
                        ? null
                        : widget.owner.logout,
                    child: Text(
                      tr(
                        context,
                        'الدخول بكلمة المرور',
                        'Sign in with password',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key, required this.owner});
  final OwnerState owner;

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  late final available = widget.owner.biometricAvailable();
  bool failed = false;

  Future<void> enroll() async {
    try {
      await widget.owner.enrollBiometrics();
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'إعدادات الأمان', 'Security settings')),
    ),
    body: ListenableBuilder(
      listenable: widget.owner,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Panel(
            child: FutureBuilder<bool>(
              future: available,
              builder: (context, snapshot) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.fingerprint),
                    title: Text(
                      tr(
                        context,
                        'فتح الجلسة بالقياسات الحيوية',
                        'Biometric unlock',
                      ),
                    ),
                    subtitle: Text(
                      widget.owner.biometricEnabled
                          ? tr(context, 'مفعّل', 'Enabled')
                          : snapshot.data == true
                          ? tr(context, 'اختياري', 'Optional')
                          : tr(
                              context,
                              'يتطلب قياسات حيوية قوية مسجّلة على الجهاز.',
                              'Requires enrolled strong biometrics.',
                            ),
                    ),
                  ),
                  if (failed)
                    Text(
                      tr(
                        context,
                        'تعذّر التفعيل. تحقّق من إعدادات الجهاز وأعد المحاولة.',
                        'Enrollment failed. Check device settings and try again.',
                      ),
                    ),
                  if (!widget.owner.biometricEnabled && snapshot.data == true)
                    FilledButton(
                      onPressed: widget.owner.authenticating ? null : enroll,
                      child: Text(tr(context, 'تفعيل', 'Enable')),
                    ),
                  if (widget.owner.biometricEnabled)
                    TextButton(
                      onPressed: widget.owner.lock,
                      child: Text(tr(context, 'اقفل الآن', 'Lock now')),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (widget.owner.biometricEnabled)
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(tr(context, 'القفل التلقائي', 'Automatic lock')),
                  for (final (minutes, ar, en) in [
                    (
                      0,
                      'فور الانتقال إلى الخلفية',
                      'Immediately in background',
                    ),
                    (1, 'دقيقة واحدة', '1 minute'),
                    (5, '5 دقائق', '5 minutes'),
                    (15, '15 دقيقة', '15 minutes'),
                  ])
                    ChoiceChip(
                      label: Text(tr(context, ar, en)),
                      selected: widget.owner.lockMinutes == minutes,
                      onSelected: (_) => widget.owner.setLockMinutes(minutes),
                    ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
