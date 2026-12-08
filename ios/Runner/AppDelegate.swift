import Flutter
import UIKit
import AuthenticationServices

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var pendingResult: FlutterResult?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    if let registrar = self.registrar(forPlugin: "PoseLandmarkerPlugin") {
      PoseLandmarkerPlugin.register(with: registrar)
    }

    let controller = window?.rootViewController as! FlutterViewController
    let channel = FlutterMethodChannel(
      name: "com.dce.educer/social_auth",
      binaryMessenger: controller.binaryMessenger
    )

    channel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
      guard let self = self else { return }

      switch call.method {
      case "signInWithApple":
        self.pendingResult = result
        self.signInWithApple()
      case "signOut":
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func signInWithApple() {
    if #available(iOS 13.0, *) {
      let appleIDProvider = ASAuthorizationAppleIDProvider()
      let request = appleIDProvider.createRequest()
      request.requestedScopes = [.fullName, .email]

      let authorizationController = ASAuthorizationController(authorizationRequests: [request])
      authorizationController.delegate = self
      authorizationController.presentationContextProvider = self
      authorizationController.performRequests()
    } else {
      pendingResult?(FlutterError(
        code: "UNSUPPORTED_VERSION",
        message: "Apple Sign In requires iOS 13.0 or later",
        details: nil
      ))
      pendingResult = nil
    }
  }
}

@available(iOS 13.0, *)
extension AppDelegate: ASAuthorizationControllerDelegate {
  func authorizationController(
    controller: ASAuthorizationController,
    didCompleteWithAuthorization authorization: ASAuthorization
  ) {
    guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential else {
      pendingResult?(FlutterError(code: "SIGN_IN_FAILED", message: "Invalid Apple credential", details: nil))
      pendingResult = nil
      return
    }

    var displayName: String?
    if let fullName = appleIDCredential.fullName {
      var nameParts: [String] = []
      if let givenName = fullName.givenName, !givenName.isEmpty { nameParts.append(givenName) }
      if let familyName = fullName.familyName, !familyName.isEmpty { nameParts.append(familyName) }
      if !nameParts.isEmpty { displayName = nameParts.joined(separator: " ") }
    }

    var idTokenString: String?
    if let identityToken = appleIDCredential.identityToken,
       let tokenString = String(data: identityToken, encoding: .utf8) {
      idTokenString = tokenString
    }

    let userData: [String: Any?] = [
      "id": appleIDCredential.user,
      "email": appleIDCredential.email,
      "displayName": displayName,
      "photoUrl": nil,
      "idToken": idTokenString,
    ]

    pendingResult?(userData)
    pendingResult = nil
  }

  func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
    pendingResult?(FlutterError(code: "SIGN_IN_FAILED", message: error.localizedDescription, details: nil))
    pendingResult = nil
  }
}

@available(iOS 13.0, *)
extension AppDelegate: ASAuthorizationControllerPresentationContextProviding {
  func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
    return window!
  }
}