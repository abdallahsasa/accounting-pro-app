import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/design.dart';
import 'core/owner_state.dart';
import 'features/login.dart';
import 'features/report_shell.dart';
import 'features/security.dart';

class OwnerApp extends ConsumerStatefulWidget {
  const OwnerApp({super.key});

  @override
  ConsumerState<OwnerApp> createState() => _OwnerAppState();
}

class _OwnerAppState extends ConsumerState<OwnerApp> {
  late final OwnerState owner = ref.read(ownerProvider);
  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onStateChange: owner.lifecycle);
    owner.initialize();
  }

  @override
  void dispose() {
    lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: owner,
    builder: (context, _) => MaterialApp(
      key: ObjectKey(owner.session),
      title: 'Accounting Threedigitsoftware Pro Owner',
      debugShowCheckedModeBanner: false,
      locale: Locale(owner.language),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ownerTheme(owner.language == 'ar'),
      builder: (context, child) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => owner.activity(),
        onPointerSignal: (_) => owner.activity(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ?child,
            if (owner.privacyCover) const ColoredBox(color: AppColors.obsidian),
          ],
        ),
      ),
      home: owner.initializing
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : owner.locked
          ? UnlockScreen(owner: owner)
          : owner.session == null
          ? LoginScreen(owner: owner)
          : ReportShell(key: ObjectKey(owner.session), owner: owner),
    ),
  );
}
