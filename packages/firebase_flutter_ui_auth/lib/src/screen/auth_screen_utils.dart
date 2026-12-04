import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart'
    as fba
    show FirebaseAuthException;
import 'package:firebase_ui_auth/firebase_ui_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tekartik_app_flutter_bloc/bloc_provider.dart';
import 'package:tekartik_firebase_auth_flutter/auth_flutter.dart';
import 'package:tekartik_firebase_flutter_ui_auth/ui_auth.dart';

/// Pops the screen of [state] with the user the first time the auth state
/// matches [when].
void authFlutterScreenPopWhen(
  State state, {
  required bool Function(AuthScreenBlocState authState) when,
}) {
  scheduleMicrotask(() async {
    if (!state.mounted) {
      return;
    }
    var bloc = BlocProvider.of<AuthScreenBloc>(state.context);
    await for (var authState in bloc.state) {
      if (when(authState)) {
        if (state.mounted) {
          _popRoute(state.context, authState.user);
        }
        return;
      }
    }
  });
}

/// Pops the route of [context] with [result]: its own route, even when
/// another is above it (the email verification screen opened at sign up,
/// [FirebaseUiAuthOptions.sendEmailVerificationOnRegister]), the top route
/// otherwise.
void _popRoute(BuildContext context, Object? result) {
  var navigator = Navigator.of(context);
  var route = ModalRoute.of(context);
  if (route != null && route.isActive && !route.isCurrent) {
    navigator.removeRoute(route, result);
  } else {
    navigator.pop(result);
  }
}

/// The actions of the native sign in and register screens; with
/// [FirebaseUiAuthOptions.sendEmailVerificationOnRegister] in [options], an
/// account created with an email and a password opens the email
/// verification screen (which sends the email).
List<FirebaseUIAction> authFlutterAccountActions(
  AuthScreenBloc bloc, {
  FirebaseUiAuthOptions options = firebaseUiAuthOptionsDefault,
}) => [
  _anonymousUpgradedAction(bloc, options),
  _existingAccountAction(bloc),
  if (options.sendEmailVerificationOnRegister) _userCreatedAction(bloc),
];

/// An anonymous user signing up keeps its uid (the account is linked to
/// it): no auth state change, reload the user so the screens see the
/// account; an email to verify then (a Google account has it verified).
FirebaseUIAction _anonymousUpgradedAction(
  AuthScreenBloc bloc,
  FirebaseUiAuthOptions options,
) => AuthStateChangeAction<CredentialLinked>((context, state) {
  var navigator = Navigator.of(context);
  unawaited(() async {
    var user = await bloc.firebaseAuth.reloadCurrentUser();
    if (options.sendEmailVerificationOnRegister) {
      _openEmailVerification(navigator, bloc, user);
    }
  }());
});

/// An account created with an email and a password: its email to verify.
FirebaseUIAction _userCreatedAction(AuthScreenBloc bloc) =>
    AuthStateChangeAction<UserCreated>((context, state) {
      _openEmailVerification(
        Navigator.of(context),
        bloc,
        bloc.firebaseAuth.currentUser,
      );
    });

/// Opens the email verification screen over the screen that opened the
/// sign in, for [user] when its email is not verified: the sign in and
/// register screens pop their own route once the account exists, it stays.
/// The native screen sends the email when it opens.
void _openEmailVerification(
  NavigatorState navigator,
  AuthScreenBloc bloc,
  User? user,
) {
  if (user == null ||
      user.isAnonymous ||
      user.emailVerified ||
      (user.email ?? '').isEmpty ||
      !navigator.mounted) {
    return;
  }
  unawaited(
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            authFlutterEmailVerificationScreen(firebaseAuth: bloc.firebaseAuth),
      ),
    ),
  );
}

/// An anonymous user signing in with a provider (Google) to an account that
/// exists already: flutterfire links the credential to the anonymous user,
/// which fails as it is in use; sign in to that account instead (the user
/// changes).
FirebaseUIAction _existingAccountAction(AuthScreenBloc bloc) =>
    AuthStateChangeAction<AuthFailed>((context, state) {
      var exception = state.exception;
      if (exception is! fba.FirebaseAuthException ||
          exception.code != 'credential-already-in-use') {
        return;
      }
      var credential = exception.credential;
      if (credential == null) {
        return;
      }
      unawaited(() async {
        try {
          await bloc.firebaseAuth.nativeInstance.signInWithCredential(
            credential,
          );
        } catch (e) {
          debugPrint('sign in to the existing account failed: $e');
        }
      }());
    });
