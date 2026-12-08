import '../../yoga/bindings/yoga_bindings.dart';

/// Home feature — delegates yoga/home stack registration.
class HomeBindings {
  HomeBindings._();

  static void registerServices() => YogaBindings.registerServices();

  static void registerControllers() => YogaBindings.registerControllers();
}