import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum DiagnosticsEnvironment { production, demo, emulator }

/// Presentación del aviso. El punto de entrada aporta el entorno efectivo.
class EnvironmentDiagnosticsBanner extends StatelessWidget {
  const EnvironmentDiagnosticsBanner({
    super.key,
    required this.environment,
    required this.signedIn,
    this.enabled = const bool.fromEnvironment(
      'PHARMALAB_SHOW_DIAGNOSTICS',
      defaultValue: true,
    ),
  });

  final DiagnosticsEnvironment environment;
  final bool signedIn;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled ||
        !signedIn ||
        environment == DiagnosticsEnvironment.production) {
      return const SizedBox.shrink();
    }

    final message = switch (environment) {
      DiagnosticsEnvironment.demo => 'Modo demostración · Datos ficticios',
      DiagnosticsEnvironment.emulator =>
        'Entorno de pruebas · Emulador Firebase',
      DiagnosticsEnvironment.production => '',
    };
    return ColoredBox(
      color: AppColors.pendingBackground,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: AppColors.pendingText),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: AppText.label.copyWith(color: AppColors.pendingText),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
