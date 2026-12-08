import '../../login/bindings/login_bindings.dart';

/// @deprecated Use [LoginBindings].
class AuthBindings {
  AuthBindings._();

  static void registerServices() => LoginBindings.registerServices();

  static void registerControllers() => LoginBindings.registerControllers();
}