import 'package:firebase_ui_auth/firebase_ui_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tekartik_app_flutter_bloc/bloc_provider.dart';
import 'package:tekartik_app_rx_utils/app_rx_utils.dart';
import 'package:tekartik_firebase_auth_flutter/auth_flutter.dart';
import 'package:tekartik_firebase_flutter_ui_auth/ui_auth.dart';

import '../firebase_ui_auth_service_flutter.dart';
import '../legacy_material.dart';
import 'auth_screen_utils.dart';

/// Debug username
String? gDebugUsername;

/// Debug password
String? gDebugPassword;

/// Auth login screen (native firebase_ui_auth [SignInScreen]).
class AuthFlutterLoginScreen extends StatefulWidget {
  /// Options (register switch).
  final FirebaseUiAuthOptions options;

  /// Auth login screen
  const AuthFlutterLoginScreen({
    super.key,
    this.options = firebaseUiAuthOptionsDefault,
  });

  @override
  State<AuthFlutterLoginScreen> createState() => _AuthFlutterLoginScreenState();
}

class _AuthFlutterLoginScreenState extends State<AuthFlutterLoginScreen> {
  @override
  void initState() {
    super.initState();
    firebaseUiAuthEnsureProviders();

    authFlutterScreenPopWhen(
      this,
      // Not for an anonymous user: they came to get an account.
      when: (authState) => authState.hasAccount,
    );
  }

  @override
  Widget build(BuildContext context) {
    var bloc = BlocProvider.of<AuthScreenBloc>(context);
    return ValueStreamBuilder(
      stream: bloc.state,
      builder: (context, snapshot) {
        return legacyMaterialScreen(
          SignInScreen(
            auth: bloc.firebaseAuth.nativeInstance,
            showAuthActionSwitch: widget.options.registerEnabled,
            actions: [
              SignedOutAction((context) {
                if (context.mounted) {
                  Navigator.pop(context);
                }
              }),
              ...authFlutterAccountActions(bloc, options: widget.options),
            ],
          ),
        );
      },
    );
  }
}

/// Auth login screen
Widget authFlutterLoginScreen({
  FirebaseAuth? firebaseAuth,
  FirebaseUiAuthOptions options = firebaseUiAuthOptionsDefault,
}) => BlocProvider(
  blocBuilder: () => AuthScreenBloc(firebaseAuth: firebaseAuth),
  child: AuthFlutterLoginScreen(options: options),
);
