import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/biometric_service.dart';
import '../../../../shared/providers/auth_state_provider.dart';

class BiometricUnlockScreen extends ConsumerStatefulWidget {
  const BiometricUnlockScreen({super.key});

  @override
  ConsumerState<BiometricUnlockScreen> createState() =>
      _BiometricUnlockScreenState();
}

class _BiometricUnlockScreenState extends ConsumerState<BiometricUnlockScreen> {
  bool _isAuthenticating = false;
  String _message = 'App is locked';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _authenticate();
    });
  }

  Future<void> _authenticate() async {
    if (_isAuthenticating) return;

    setState(() {
      _isAuthenticating = true;
      _message = 'Authenticating...';
    });

    final biometricService = ref.read(biometricServiceProvider);

    // Check availability
    final isAvailable = await biometricService.isBiometricAvailable();
    if (!isAvailable) {
      setState(() {
        _message = 'Biometric authentication not available. Unlocking...';
        _isAuthenticating = false;
      });
      // If the user has no secure lock screen set up at all on the device,
      // fallback to unlocking immediately.
      ref.read(authStateProvider.notifier).unlockSession();
      return;
    }

    bool authenticated = false;
    try {
      authenticated = await biometricService.authenticate();
    } catch (e) {
      debugPrint('Biometric authentication exception: $e');
    }

    if (mounted) {
      setState(() {
        _isAuthenticating = false;
      });

      if (authenticated) {
        ref.read(authStateProvider.notifier).unlockSession();
      } else {
        // Return to password section (logout and return to login screen)
        ref.read(authStateProvider.notifier).logout();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.fingerprint,
                  size: 100,
                  color: Colors.blueAccent,
                ),
                const SizedBox(height: 32),
                Text(
                  _message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 48),
                if (!_isAuthenticating) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _authenticate,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('Try Again'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () {
                      ref.read(authStateProvider.notifier).logout();
                    },
                    child: const Text('Log Out'),
                  ),
                ],
                if (_isAuthenticating) const CircularProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
