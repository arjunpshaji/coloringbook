import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:coloring_book_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/presentation/providers/studio_providers.dart';
import 'package:coloring_book_app/features/coloring/presentation/widgets/coloring_snackbar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Email/Password + Guest sign-in screen styled after Stitch's Sign In & Sign Up.
class SignInScreen extends ConsumerStatefulWidget {
  final VoidCallback onAuthenticated;
  final bool showGuestOption;

  const SignInScreen({
    super.key,
    required this.onAuthenticated,
    this.showGuestOption = true,
  });

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    setState(() => _submitting = true);
    ref.read(studioPreferencesProvider.notifier).triggerHaptic();
    final authRepository = ref.read(authRepositoryProvider);

    try {
      if (_isSignUp) {
        await authRepository.signUpWithEmail(
          _nameController.text,
          _emailController.text,
          _passwordController.text,
        );
      } else {
        await authRepository.signInWithEmail(
          _emailController.text,
          _passwordController.text,
        );
      }
      if (!mounted) return;
      widget.onAuthenticated();
    } on StudioAuthException catch (e) {
      if (!mounted) return;
      ColoringSnackbar.show(
        context,
        message: e.message,
        type: ColoringSnackbarType.error,
      );
    } catch (_) {
      if (!mounted) return;
      ColoringSnackbar.show(
        context,
        message: 'Could not complete sign in. Try guest mode or retry.',
        type: ColoringSnackbarType.error,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _continueAsGuest() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    ref.read(studioPreferencesProvider.notifier).triggerHaptic();
    try {
      await ref.read(authRepositoryProvider).signInAsGuest();
      if (!mounted) return;
      widget.onAuthenticated();
    } on StudioAuthException catch (e) {
      if (!mounted) return;
      ColoringSnackbar.show(
        context,
        message: e.message,
        type: ColoringSnackbarType.error,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;

    return Container(
      decoration: BoxDecoration(gradient: ext.screenGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          centerTitle: true,
          leading: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: IconButton(
              tooltip: 'Back',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.zero,
              icon: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cardSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: ext.hairlineBorder),
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.arrow_back_rounded, size: 20),
              ),
              onPressed: _submitting ? null : () => Navigator.pop(context),
            ),
          ),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.palette_rounded,
                  size: 16,
                  color: scheme.onPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Text('Dabble', style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: DabbleFadeSlideIn(
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: cardSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: ext.hairlineBorder),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _isSignUp
                                ? 'Create studio account'
                                : 'Welcome back',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Sync your colored pages and studio look across devices.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: ext.cardWellSurface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: ext.hairlineBorder),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _AuthModeTab(
                                    label: 'Sign in',
                                    selected: !_isSignUp,
                                    onTap: () {
                                      if (_submitting) return;
                                      ref
                                          .read(
                                            studioPreferencesProvider.notifier,
                                          )
                                          .triggerHaptic();
                                      setState(() => _isSignUp = false);
                                    },
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: _AuthModeTab(
                                    label: 'Sign up',
                                    selected: _isSignUp,
                                    onTap: () {
                                      if (_submitting) return;
                                      ref
                                          .read(
                                            studioPreferencesProvider.notifier,
                                          )
                                          .triggerHaptic();
                                      setState(() => _isSignUp = true);
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          AnimatedSize(
                            duration: DabbleMotion.surfaceEnterDuration,
                            curve: DabbleMotion.surfaceEnterCurve,
                            child: _isSignUp
                                ? Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: TextFormField(
                                      controller: _nameController,
                                      textInputAction: TextInputAction.next,
                                      decoration: const InputDecoration(
                                        labelText: 'Studio name',
                                        hintText: 'Your artist name',
                                      ),
                                      validator: (v) {
                                        if (!_isSignUp) return null;
                                        if (v == null || v.trim().isEmpty) {
                                          return 'Enter a studio name';
                                        }
                                        return null;
                                      },
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              hintText: 'artist@example.com',
                            ),
                            validator: (v) {
                              final clean = v?.trim() ?? '';
                              if (clean.isEmpty || !clean.contains('@')) {
                                return 'Enter a valid email address';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              hintText: 'At least 6 characters',
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.length < 6) {
                                return 'Password must be at least 6 characters';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          DabblePressScale(
                            pressedScale: 0.97,
                            enabled: !_submitting,
                            child: ElevatedButton(
                              onPressed: _submitting ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size.fromHeight(50),
                              ),
                              child: _submitting
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: scheme.onPrimary,
                                      ),
                                    )
                                  : Text(
                                      _isSignUp ? 'Create account' : 'Sign in',
                                    ),
                            ),
                          ),
                          if (widget.showGuestOption) ...[
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: Divider(color: ext.hairlineBorder),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  child: Text(
                                    'or',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                                Expanded(
                                  child: Divider(color: ext.hairlineBorder),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            DabblePressScale(
                              pressedScale: 0.97,
                              enabled: !_submitting,
                              child: OutlinedButton(
                                onPressed:
                                    _submitting ? null : _continueAsGuest,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(48),
                                ),
                                child: const Text('Skip & continue as guest'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _AuthModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: AnimatedContainer(
            duration: DabbleMotion.stateChangeDuration,
            curve: DabbleMotion.stateChangeCurve,
            constraints: const BoxConstraints(minHeight: 42),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? (isDark
                      ? AppColors.darkSurfaceContainer
                      : AppColors.surfaceLight)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              border: selected ? Border.all(color: ext.hairlineBorder) : null,
            ),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
