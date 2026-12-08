import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../../common/constants/view_text.dart';

/// Offline dialog — system fonts only (no google_fonts network fetch).
class ConnectivityError extends StatefulWidget {
  final Future<void> Function()? refreshAction;

  const ConnectivityError({super.key, this.refreshAction});

  @override
  State<ConnectivityError> createState() => _ConnectivityErrorState();
}

class _ConnectivityErrorState extends State<ConnectivityError> {
  bool _isRetrying = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final bodyColor = isDark ? Colors.white70 : const Color(0xFF5C5C5C);

    return PopScope(
      canPop: !_isRetrying,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.orange.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.wifi_off_rounded,
                  size: 36,
                  color: AppColors.orange,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                ViewText.noInternetTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                ViewText.noInternetMessage,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 15,
                  height: 1.45,
                  fontWeight: FontWeight.w400,
                  color: bodyColor,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: _isRetrying ? null : _onRetry,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: _isRetrying
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text(ViewText.retry),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onRetry() async {
    if (_isRetrying) return;
    setState(() => _isRetrying = true);
    try {
      await widget.refreshAction?.call();
    } catch (e, st) {
      debugPrint('ConnectivityError retry: $e\n$st');
    } finally {
      if (mounted) {
        setState(() => _isRetrying = false);
      }
    }
  }
}
