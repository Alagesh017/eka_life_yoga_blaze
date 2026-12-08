import 'package:get/get.dart';

class LoginState {
  final email = ''.obs;
  final password = ''.obs;

  final emailErrorText = RxnString();
  final passwordErrorText = RxnString();

  final isLoading = false.obs;
  final isSocialLoading = false.obs;
  final agreeToTerms = true.obs;
  final passwordVisible = false.obs;

  final emailHasFocus = false.obs;
  final passwordHasFocus = false.obs;

  final fieldResetTick = 0.obs;

  void resetFields() {
    email.value = '';
    password.value = '';
    agreeToTerms.value = true;
    emailErrorText.value = null;
    passwordErrorText.value = null;
    fieldResetTick.value++;
  }
}