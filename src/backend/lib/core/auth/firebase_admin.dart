import 'dart:io';

import 'package:firebase_admin_sdk/firebase_admin_sdk.dart';

/// Initializes and provides the Firebase Admin application.
class FirebaseAdmin {
  FirebaseAdmin._();

  static FirebaseApp? _app;

  /// Returns the initialized Firebase Admin application.
  ///
  /// Initializes the default app on the first call.
  static FirebaseApp get app {
    if (_app != null) {
      return _app!;
    }

    final credentialPath =
        Platform.environment['GOOGLE_APPLICATION_CREDENTIALS'];

    if (credentialPath == null || credentialPath.isEmpty) {
      throw StateError(
        'Missing GOOGLE_APPLICATION_CREDENTIALS environment variable.',
      );
    }

    final credentialFile = File(credentialPath);

    if (!credentialFile.existsSync()) {
      throw StateError(
        'Firebase service account file was not found.',
      );
    }

    final credential = Credential.fromServiceAccount(credentialFile);

    _app = FirebaseApp.initializeApp(
      options: AppOptions(
        credential: credential,
      ),
    );

    return _app!;
  }
}
