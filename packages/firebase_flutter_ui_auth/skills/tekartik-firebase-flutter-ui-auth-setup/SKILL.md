---
name: tekartik-firebase-flutter-ui-auth-setup
description: >-
  Use when wiring the native Firebase UI auth screens (firebase_ui_auth
  SignInScreen, RegisterScreen, ForgotPasswordScreen, ProfileScreen) into a
  Flutter app through tekartik_firebase_flutter_ui_auth: provider
  configuration, FirebaseUiAuthServiceFlutter, options and localization.
---

# tekartik_firebase_flutter_ui_auth setup

Adapter exposing the official `firebase_ui_auth` / `firebase_ui_oauth_google`
screens behind the `FirebaseUiAuthService` interface of
`tekartik_firebase_ui_auth`, so app code can switch between the native
screens (production) and the pure Flutter screens (local/offline backends)
without changes.

## Guidelines

* Only use this package with a `FirebaseAuth` created by
  `tekartik_firebase_auth_flutter` (it needs `nativeInstance`). For local
  sdb/sembast/REST backends use `FirebaseUiAuthServiceBasic` from
  `tekartik_firebase_ui_auth` instead.
* Call `firebaseUiAuthServiceFlutter.configureProviders(...)` once, after
  `Firebase.initializeApp` and before showing any screen. Pass
  `googleAuthClientId` to add Google sign-in, `apple: true` to add Sign in
  with Apple (the App Store asks for it next to Google in an iOS app,
  guideline 4.8: the Apple provider enabled in the firebase project, the
  "Sign in with Apple" capability in the iOS/macOS app; the web flow, on the
  web and android, also needs a Services ID in that provider),
  `noEmailPassword: true` to drop the email provider. On Android, Google
  sign-in needs the web client id as its server client id
  (`googleAuthServerClientId`, which defaults there to
  `googleAuthClientId`): no `google-services.json` is needed, a generated
  android project works, given the Android app registered in the firebase
  project (its `FirebaseOptions`) with the SHA-1 of the signing key (which
  creates the Android OAuth client). The providers are only configured by the first native
  auth screen built through the package (lazy, so that Google Sign-In does
  not start, nor set its `g_state` cookie, before the user opens one): do
  not read `FirebaseUIAuth.providersFor` or build native `firebase_ui_auth`
  screens directly.
* On the web, `google_sign_in_web` still loads Google's script
  (`accounts.google.com/gsi/client`) at startup, without a cookie: list it
  in the app's privacy policy.
* Keep a single `FirebaseUiAuthService` variable in the app (for example
  `globalAuthFlutterUiService`) assigned to `firebaseUiAuthServiceFlutter`
  (native) or `firebaseUiAuthServiceBasic` (local) depending on the flavor,
  and build every screen through it.
* Use `FirebaseUiAuthServiceFlutter(options: FirebaseUiAuthOptions(...))`
  to customize: `registerEnabled: false` hides the native "Register" switch
  of the sign-in screen and the create account button of the auth screen.
* Account deletion (the App Store and Google Play ask for it): an app with
  data on its server passes `deleteAccount` in the options, its own flow
  (confirm, server api deleting the data and the user, sign out). The auth
  screen shows a "Delete account" row, and the native profile screen's
  "Delete account" button runs it; without it that button deletes the auth
  user alone, the server data stays behind. Signed in with Apple, call
  `firebaseUiAuthRevokeAppleSignIn(firebaseAuth: auth)` first (iOS/macOS):
  Apple asks once more, and the tokens are revoked as the App Store asks.
* `authScreen()` is the shared material auth screen (welcome / account
  details) from `tekartik_firebase_ui_auth`; `loginScreen()`,
  `registerScreen()`, `lostPasswordScreen()`, `profileScreen()` and
  `emailVerificationScreen()` are the native screens: sign in and register
  pop once signed in with an account, profile and email verification on
  sign out. With `FirebaseUiAuthOptions(sendEmailVerificationOnRegister:
  true)` given to `FirebaseUiAuthServiceFlutter(options: ...)`, an account
  created with an email and a password opens the native email verification
  screen, which sends the email. For "Sign in and join", pass
  `authScreen(authContinue: FirebaseUiAuthContinue(label: 'Join'))` (or
  `pushAuthScreenToContinue`): see the `tekartik_firebase_ui_auth` skill.
* Add both localization delegates to the `MaterialApp`:
  `FirebaseUiAuthServiceBasicLocalizations.delegate` (auth screen) and
  `FirebaseUILocalizations.delegate` from `firebase_ui_localizations`
  (native screens), plus the global material delegates. Build the app on
  `package:material_ui/material_ui.dart` (Flutter beta deprecates
  `package:flutter/material.dart`): the native screens, still on flutter
  material, are hosted through a compatibility bridge.
* Platforms: Android, iOS, macOS and the web (native Firebase Auth); on Linux
  and Windows use `FirebaseUiAuthServiceBasic` with a REST or local auth.
* Do not import `firebase_ui_auth` screens directly in app code; go through
  the service so the local flavor keeps working.
* To develop against the Firebase emulators, call
  `auth.nativeInstance.useAuthEmulator(host, port, automaticHostMapping: true)`
  right after creating the auth (`automaticHostMapping` maps localhost to
  10.0.2.2 on the Android emulator) and enable cleartext HTTP in the Android
  manifest. `example/ui_auth_emulator_example` in the repository does this
  with a `demo-` placeholder project id and switches to the REST backend plus
  the basic screens on linux/windows.

## Examples

### Initialization

```dart
import 'package:firebase_core/firebase_core.dart' as native;
import 'package:material_ui/material_ui.dart';
import 'package:tekartik_firebase_auth_flutter/auth_flutter.dart';
import 'package:tekartik_firebase_flutter/firebase_flutter.dart';
import 'package:tekartik_firebase_flutter_ui_auth/ui_auth.dart';
import 'package:tekartik_firebase_ui_auth/ui_auth.dart';

late FirebaseAuth globalFirebaseAuth;
FirebaseUiAuthService globalAuthFlutterUiService = firebaseUiAuthServiceFlutter;

Future<void> initFirebase() async {
  await native.Firebase.initializeApp();
  var app = firebaseFlutter.app();
  globalFirebaseAuth = authServiceFlutter.auth(app);
  globalAuthFlutterUiService = const FirebaseUiAuthServiceFlutter(
    options: FirebaseUiAuthOptions(registerEnabled: false),
  );
  (globalAuthFlutterUiService as FirebaseUiAuthServiceFlutter)
      .configureProviders(
        firebaseAuth: globalFirebaseAuth,
        googleAuthClientId: 'xxx.apps.googleusercontent.com',
      );
}

Future<void> openAuth(BuildContext context) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) =>
        globalAuthFlutterUiService.authScreen(firebaseAuth: globalFirebaseAuth),
  ),
);
```

### Localization

```dart
import 'package:firebase_ui_localizations/firebase_ui_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tekartik_firebase_ui_auth/ui_auth.dart';

const localizationsDelegates = [
  FirebaseUiAuthServiceBasicLocalizations.delegate,
  FirebaseUILocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];
```
