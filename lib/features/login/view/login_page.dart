import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_brand.dart';
import '../../../core/constants/asset_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/auth_screen_theme.dart';
import '../controller/login_controller.dart';
import '../widgets/auth_flow_shell.dart';
import '../widgets/auth_form_card.dart';
import '../widgets/auth_loading_button.dart';
import '../widgets/auth_logo.dart';
import '../widgets/divider_with_text.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final LoginController controller;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _passwordCtrl;

  @override
  void initState() {
    super.initState();
    controller = Get.find<LoginController>();
    _emailCtrl = TextEditingController();
    _passwordCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final s = controller.state;

    return AuthFlowShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: screenHeight * 0.04),
          Center(
            child: AuthLogo(
              assetPath: AssetPaths.brandLogo,
              height: screenHeight * 0.14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Welcome to ${AppBrand.fullName}',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AuthScreenTheme.textOnHeroBackground(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sign in to continue your practice',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: AuthScreenTheme.textOnHeroBackground(context)
                  .withValues(alpha: 0.75),
            ),
          ),
          SizedBox(height: screenHeight * 0.03),
          AuthFormCard(
            child: Obx(() {
              controller.state.fieldResetTick.value;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Sign In',
                    textAlign: TextAlign.center,
                    style: AuthScreenTheme.cardTitle(context).copyWith(
                      fontSize: 22,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    style: TextStyle(color: AuthScreenTheme.fieldText(context)),
                    decoration: AuthScreenTheme.inputDecoration(
                      context,
                      hint: 'Email',
                    ),
                    onChanged: controller.onEmailChanged,
                  ),
                  if (s.emailErrorText.value != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      s.emailErrorText.value!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: !s.passwordVisible.value,
                    style: TextStyle(color: AuthScreenTheme.fieldText(context)),
                    decoration: AuthScreenTheme.inputDecoration(
                      context,
                      hint: 'Password',
                      suffix: IconButton(
                        onPressed: controller.togglePasswordVisible,
                        icon: Icon(
                          s.passwordVisible.value
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AuthScreenTheme.subtitleOnCard(context),
                        ),
                      ),
                    ),
                    onChanged: controller.onPasswordChanged,
                  ),
                  if (s.passwordErrorText.value != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      s.passwordErrorText.value!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  AuthLoadingButton(
                    isLoading: s.isLoading.value,
                    onPressed: () => controller.submitLogin(context),
                    label: 'LOGIN',
                    color: AuthScreenTheme.primaryButtonBackground(context),
                    textColor: AuthScreenTheme.primaryButtonForeground(context),
                  ),
                  const SizedBox(height: 20),
                  DividerWithText(
                    label: 'OR',
                    lineColor: AuthScreenTheme.dividerLine(context),
                    textColor: AuthScreenTheme.dividerLabel(context),
                  ),
                  const SizedBox(height: 16),
                  if (Platform.isAndroid)
                    _SocialButton(
                      label: 'Continue with Google',
                      icon: Icons.g_mobiledata_rounded,
                      loading: s.isSocialLoading.value,
                      onPressed: s.isSocialLoading.value
                          ? null
                          : () => controller.handleGoogleSignIn(context),
                    ),
                  if (Platform.isIOS)
                    _SocialButton(
                      label: 'Continue with Apple',
                      icon: Icons.apple,
                      loading: s.isSocialLoading.value,
                      onPressed: s.isSocialLoading.value
                          ? null
                          : () => controller.handleAppleSignIn(context),
                      dark: true,
                    ),
                  const SizedBox(height: 16),
                  Text(
                    "Don't have an account?",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AuthScreenTheme.subtitleOnCard(context),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: controller.goToRegistration,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(
                          color: AuthScreenTheme.outlinedOnCardBorder(context),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        foregroundColor:
                            AuthScreenTheme.outlinedOnCardForeground(context),
                      ),
                      child: const Text(
                        'Sign Up',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.label,
    required this.icon,
    required this.loading,
    required this.onPressed,
    this.dark = false,
  });

  final String label;
  final IconData icon;
  final bool loading;
  final VoidCallback? onPressed;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: loading
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: dark ? AppColors.white : AppColors.textOnLight,
                ),
              )
            : Icon(icon, size: 22),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          backgroundColor: dark ? AppColors.black : AppColors.white,
          foregroundColor: dark ? AppColors.white : AppColors.textOnLight,
          side: BorderSide(
            color: dark ? AppColors.black : AppColors.borderLight,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}