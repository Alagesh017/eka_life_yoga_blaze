/// Product-facing UI toggles for staged releases.
///
/// Set [hideSubscriptionUi] to `false` when subscription / plan flows return.
class ProductUiConfig {
  ProductUiConfig._();

  /// Hides subscription/plan surfaces and unlocks plan-gated content in the UI.
  static const bool hideSubscriptionUi = true;

  /// Backend marks yoga/routines unavailable when the user's plan excludes them.
  static bool planGatedContentAvailable(bool backendAvailable) {
    if (hideSubscriptionUi) return true;
    return backendAvailable;
  }
}
