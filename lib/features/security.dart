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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.obsidian,
        foregroundColor: AppColors.textInverse,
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
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Panel(
                radius: 18,
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: IconBadge(
                        icon: Icons.lock_outline_rounded,
                        color: AppColors.blue,
                        background: AppColors.blueSoft,
                        size: 32,
                        padding: 16,
                        radius: 18,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr(context, 'الجلسة مقفلة', 'Session locked'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr(
                        context,
                        'استخدم القياسات الحيوية للمتابعة بأمان',
                        'Use biometrics to continue securely',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (failed) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.roseSoft,
                          border: Border.all(color: AppColors.roseBorder),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          tr(
                            context,
                            'تعذّر فتح الجلسة. أعد المحاولة أو سجّل الدخول بكلمة المرور.',
                            'Could not unlock. Try again or sign in with your password.',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.rose,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    FilledButton.icon(
                      onPressed: widget.owner.authenticating ? null : unlock,
                      icon: const Icon(Icons.fingerprint),
                      label: Text(
                        tr(context, 'فك القفل بالبصمة', 'Unlock with biometrics'),
                      ),
                    ),
                    const SizedBox(height: 8),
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
      shape: const Border(
        bottom: BorderSide(color: AppColors.borderHairline),
      ),
      title: Text(
        tr(context, 'إعدادات الأمان', 'Security settings'),
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
      ),
    ),
    body: ListenableBuilder(
      listenable: widget.owner,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            padding: const EdgeInsets.all(16),
            child: FutureBuilder<bool>(
              future: available,
              builder: (context, snapshot) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const IconBadge(
                        icon: Icons.fingerprint,
                        color: AppColors.blue,
                        background: AppColors.blueSoft,
                        size: 22,
                        padding: 10,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr(
                                context,
                                'فتح الجلسة بالقياسات الحيوية',
                                'Biometric unlock',
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.owner.biometricEnabled
                                  ? tr(context, 'مفعّل لحماية بياناتك', 'Enabled to protect your data')
                                  : snapshot.data == true
                                  ? tr(context, 'اختياري · Face ID / Touch ID', 'Optional · Biometrics ready')
                                  : tr(
                                      context,
                                      'يتطلب قياسات حيوية قوية مسجّلة على الجهاز.',
                                      'Requires enrolled strong biometrics.',
                                    ),
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusPill(
                        background: widget.owner.biometricEnabled
                            ? AppColors.emeraldSoft
                            : AppColors.subtle,
                        child: Text(
                          widget.owner.biometricEnabled
                              ? tr(context, 'نشط', 'Active')
                              : tr(context, 'متوقف', 'Off'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: widget.owner.biometricEnabled
                                ? AppColors.emerald
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (failed) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.roseSoft,
                        border: Border.all(color: AppColors.roseBorder),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        tr(
                          context,
                          'تعذّر التفعيل. تحقّق من إعدادات الجهاز وأعد المحاولة.',
                          'Enrollment failed. Check device settings and try again.',
                        ),
                        style: const TextStyle(
                          color: AppColors.rose,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                  if (!widget.owner.biometricEnabled && snapshot.data == true) ...[
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: widget.owner.authenticating ? null : enroll,
                      child: Text(tr(context, 'تفعيل القفل البيومتري', 'Enable biometric lock')),
                    ),
                  ],
                  if (widget.owner.biometricEnabled) ...[
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: widget.owner.lock,
                      icon: const Icon(Icons.lock_outline_rounded, size: 18),
                      label: Text(tr(context, 'اقفل الجلسة الآن', 'Lock session now')),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (widget.owner.biometricEnabled)
            Panel(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(context, 'القفل التلقائي', 'Automatic lock'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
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
                          selected: widget.owner.lockMinutes == minutes,
                          label: Text(
                            tr(context, ar, en),
                            style: TextStyle(
                              color: widget.owner.lockMinutes == minutes
                                  ? AppColors.surface
                                  : AppColors.textPrimary,
                            ),
                          ),
                          onSelected: (_) => widget.owner.setLockMinutes(minutes),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
