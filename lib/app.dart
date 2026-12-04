import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/age_gate_screen.dart';
import 'screens/inventory_screen.dart';
import 'screens/sign_in_screen.dart';
import 'services/age_gate.dart';
import 'services/app_services.dart';
import 'services/auth_service.dart';
import 'theme.dart';

class KeelCrownApp extends StatelessWidget {
  const KeelCrownApp({super.key, required this.services});
  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return Provider<AppServices>.value(
      value: services,
      child: MaterialApp(
        title: 'Keel & Crown',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const RootGate(),
      ),
    );
  }
}

/// Age gate first, then sign-in, then the inventory.
class RootGate extends StatefulWidget {
  const RootGate({super.key});

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  late AgeGateState _age = context.read<AppServices>().ageGate.state;

  @override
  Widget build(BuildContext context) {
    final services = context.read<AppServices>();
    if (_age != AgeGateState.passed) {
      return AgeGateScreen(
        blocked: _age == AgeGateState.blocked,
        onResult: (passed) async {
          final s = passed ? AgeGateState.passed : AgeGateState.blocked;
          await services.ageGate.record(s);
          setState(() => _age = s);
        },
      );
    }
    return StreamBuilder<AppUser?>(
      stream: services.auth.userChanges,
      initialData: services.auth.currentUser,
      builder: (context, snap) {
        final user = snap.data;
        if (user == null) return const SignInScreen();
        return InventoryScreen(key: ValueKey(user.uid), user: user);
      },
    );
  }
}
