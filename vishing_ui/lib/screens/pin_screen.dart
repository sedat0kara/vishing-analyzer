import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'package:animate_do/animate_do.dart';
import '../screens/main_screen.dart';
import '../services/haptic_service.dart';
import '../services/security_service.dart';
import '../services/biometric_service.dart';
import '../l10n/app_localizations.dart';

class PinScreen extends StatefulWidget {
  final bool isSettingPin;
  final bool isVerificationOnly;
  const PinScreen({
    super.key, 
    this.isSettingPin = false, 
    this.isVerificationOnly = false,
  });

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> with SingleTickerProviderStateMixin {
  String _enteredPin = "";
  String _firstPin = "";
  bool _isConfirming = false;
  bool _hasError = false;
  int _failedAttempts = 0;
  DateTime? _lockUntil;
  bool _hasBiometrics = false;

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
    _loadLockoutState(); // [Audit #13]
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
  }

  // [Audit #13] Kalıcı kilitleme durumunu yükle
  Future<void> _loadLockoutState() async {
    final state = await SecurityService.loadLockoutState();
    if (mounted) {
      setState(() {
        _failedAttempts = state["failedAttempts"] as int;
        _lockUntil = state["lockUntil"] as DateTime?;
      });
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void _onKeyPress(String key) {
    if (_lockUntil != null && DateTime.now().isBefore(_lockUntil!)) {
      final secondsLeft = _lockUntil!.difference(DateTime.now()).inSeconds;
      _showError(AppLocalizations.of(context)!.pinScreenLockedOutText(secondsLeft.toString()));
      return;
    }

    if (_enteredPin.length < 4) {
      HapticFeedback.lightImpact();
      setState(() {
        _hasError = false;
        _enteredPin += key;
      });

      if (_enteredPin.length == 4) {
        _onPinComplete();
      }
    }
  }

  void _onDeletePress() {
    if (_enteredPin.isNotEmpty) {
      HapticFeedback.lightImpact();
      setState(() {
        _hasError = false;
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      });
    }
  }

  Future<void> _checkBiometrics() async {
    if (!widget.isSettingPin && !widget.isVerificationOnly) {
      final hasBio = await BiometricService.hasBiometrics();
      if (hasBio && mounted) {
        setState(() {
          _hasBiometrics = true;
        });
      }
    }
  }

  Future<void> _onPinComplete() async {
    // Kilitli kalsın ki aynı anda birden fazla kez tetiklenmesin
    if (_enteredPin.length != 4) return;
    
    final l10n = AppLocalizations.of(context)!;
    
    // UI'ın 4. karakteri (noktayı) ekranda çizebilmesi için asenkron minik bir bekleme:
    await Future.delayed(const Duration(milliseconds: 150));
    
    if (!mounted) return;

    if (widget.isSettingPin) {
      if (!_isConfirming) {
        // First step of setting PIN
        setState(() {
          _firstPin = _enteredPin;
          _enteredPin = "";
          _isConfirming = true;
        });
      } else {
        // Second step: Confirming PIN
        if (_enteredPin == _firstPin) {
          // Success! Save PIN
          await SecurityService.savePin(_enteredPin);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.pinScreenCreatedSuccess)),
            );
            Navigator.pop(context, true); // Return success to Settings
          }
        } else {
          // Mismatch
          _showError(l10n.pinScreenMismatch);
          setState(() {
            _enteredPin = "";
            _firstPin = "";
            _isConfirming = false;
          });
        }
      }
    } else {
      // Unlocking the app or verifying PIN
      final isValid = await SecurityService.verifyPin(_enteredPin);
      if (isValid) {
        _failedAttempts = 0;
        await SecurityService.clearLockout(); // [Audit #13]
        // Success Unlock / Verification
        HapticService.playStartTick();
        if (mounted) {
          if (widget.isVerificationOnly) {
            Navigator.pop(context, true);
          } else {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const MainScreen()),
              (route) => false,
            );
          }
        }
      } else {
        // Wrong PIN
        _failedAttempts++;
        if (_failedAttempts >= 3) {
          _lockUntil = DateTime.now().add(const Duration(seconds: 30));
          _failedAttempts = 0;
          _showError(l10n.pinScreenLocked);
        } else {
          _showError(l10n.pinScreenIncorrectAttempts((3 - _failedAttempts).toString()));
        }
        await SecurityService.saveLockoutState(_failedAttempts, _lockUntil); // [Audit #13]
        setState(() {
          _enteredPin = "";
        });
      }
    }
  }

  void _showError(String message) {
    HapticService.playHighRiskAlert();
    setState(() {
      _hasError = true;
    });
    _shakeController.forward(from: 0.0);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    final l10n = AppLocalizations.of(context)!;
    String title = "Vishing Analyzer";
    String subtitle = l10n.pinScreenSecureLogin;

    if (widget.isSettingPin) {
      title = l10n.pinScreenAppLock;
      subtitle = _isConfirming ? l10n.pinScreenConfirmPin : l10n.pinScreenSetNewPin;
    } else if (widget.isVerificationOnly) {
      title = l10n.pinScreenSecurityVerification;
      subtitle = l10n.pinScreenEnterPinToContinue;
    }

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            if (widget.isSettingPin || widget.isVerificationOnly)
              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.pop(context, false), // User cancelled
                ),
              ),
            
            Expanded(
              child: FadeInDown(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      widget.isSettingPin ? Icons.lock_person_rounded : Icons.lock_outline_rounded,
                      size: 48,
                      color: _hasError ? Colors.redAccent : theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14, 
                        color: _hasError ? Colors.redAccent : theme.colorScheme.onSurface.withValues(alpha: 0.6)
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // PIN Dots indicator (Classic text masking)
                    AnimatedBuilder(
                      animation: _shakeAnimation,
                      builder: (context, child) {
                        final dx = math.sin(_shakeAnimation.value * math.pi * 4) * 10;
                        return Transform.translate(
                          offset: Offset(dx, 0),
                          child: child,
                        );
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(4, (index) {
                          final isFilled = index < _enteredPin.length;
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            width: 24,
                            alignment: Alignment.center,
                            child: Text(
                              isFilled ? "•" : "—",
                              style: TextStyle(
                                fontSize: isFilled ? 36 : 24,
                                color: _hasError 
                                  ? Colors.redAccent 
                                  : (isFilled ? theme.colorScheme.primary : theme.colorScheme.onSurface.withValues(alpha: 0.3)),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Keypad
            Flexible(
              child: FadeInUp(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final buttonSize = (constraints.maxWidth - 48) / 3;
                    return Wrap(
                      spacing: 24,
                      runSpacing: 12,
                      alignment: WrapAlignment.center,
                      children: [
                        for (int i = 1; i <= 9; i++)
                          _buildNumpadButton(i.toString(), buttonSize),
                        
                        // Biometric or Empty space
                        if (_hasBiometrics)
                          Container(
                            width: buttonSize,
                            height: buttonSize,
                            decoration: const BoxDecoration(shape: BoxShape.circle),
                            child: IconButton(
                              iconSize: 36,
                              icon: const Icon(Icons.fingerprint_rounded),
                              color: theme.colorScheme.primary,
                              onPressed: () async {
                                bool success = await BiometricService.authenticate();
                                if (success && context.mounted) {
                                  Navigator.pushAndRemoveUntil(
                                    context,
                                    MaterialPageRoute(builder: (_) => const MainScreen()),
                                    (route) => false,
                                  );
                                }
                              },
                            ),
                          )
                        else
                          SizedBox(width: buttonSize, height: buttonSize),
                        
                        _buildNumpadButton('0', buttonSize),
                        
                        // Delete Button
                        Container(
                          width: buttonSize,
                          height: buttonSize,
                          decoration: const BoxDecoration(shape: BoxShape.circle),
                          child: IconButton(
                            iconSize: 32,
                            icon: const Icon(Icons.backspace_outlined),
                            color: theme.colorScheme.onSurface,
                            onPressed: _onDeletePress,
                          ),
                        ),
                      ],
                    );
                  }
                ),
              ),
            ),
          ),
          ],
        ),
      ),
    );
  }

  Widget _buildNumpadButton(String number, double size) {
    return GestureDetector(
      onTap: () => _onKeyPress(number),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.2),
          border: Border.all(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Center(
          child: Text(
            number,
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w300),
          ),
        ),
      ),
    );
  }
}
