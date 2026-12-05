import 'package:flutter/material.dart';

import '../services/pharma_service.dart';
import '../theme/app_theme.dart';
import '../widgets/pharma_logo.dart';
import 'login_screen.dart';
import 'role_home.dart';

/// Decide entre restaurar la sesión guardada por Firebase Auth o pedir acceso.
///
/// La restauración vuelve a leer el perfil y la farmacia desde el servidor:
/// nunca reutiliza datos locales de otra cuenta ni mezcla farmacias.
class BootstrapScreen extends StatefulWidget {
  const BootstrapScreen({super.key});

  @override
  State<BootstrapScreen> createState() => _BootstrapScreenState();
}

class _BootstrapScreenState extends State<BootstrapScreen> {
  bool _restoring = true;
  SessionRestoreOutcome? _outcome;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    if (!mounted) return;
    setState(() {
      _restoring = true;
      _outcome = null;
    });
    final outcome = await PharmaService.instance.restoreSession();
    if (!mounted) return;
    if (outcome.status == SessionRestoreStatus.restored ||
        outcome.status == SessionRestoreStatus.offlineRestored) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => homeForRole(PharmaService.instance.role),
        ),
      );
      return;
    }
    setState(() {
      _restoring = false;
      _outcome = outcome;
    });
  }

  Future<void> _useAnotherAccount() async {
    await PharmaService.instance.logout();
    if (!mounted) return;
    setState(() {
      _restoring = false;
      _outcome = const SessionRestoreOutcome.noSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring) {
      return const Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PharmaLogo(height: 46),
                SizedBox(height: 22),
                CircularProgressIndicator(),
                SizedBox(height: 14),
                Text('Restaurando tu sesión…', style: AppText.meta),
              ],
            ),
          ),
        ),
      );
    }

    final outcome = _outcome;
    if (outcome?.status == SessionRestoreStatus.failed) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 42,
                    color: AppColors.pendingText,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'No se pudo restaurar la sesión',
                    style: AppText.h3,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    outcome?.message ??
                        'Revisa tu conexión e inténtalo de nuevo.',
                    style: AppText.muted,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _restore,
                    child: const Text('Reintentar'),
                  ),
                  TextButton(
                    onPressed: _useAnotherAccount,
                    child: const Text('Usar otra cuenta'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return const LoginScreen();
  }
}
