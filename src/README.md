# Source Codes
## Complete source code

## Frontend API integration

`ApiClient` provides shared HTTP, backend URL, and ID-token handling.
`PaymentsApi` contains only Payments endpoints and data mapping. Other modules
can add their own API files on top of `ApiClient`; Fleet has not been migrated.

Set the backend URL when running Flutter:

```bash
flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

The backend requires Firebase ID tokens except in local development when both
`APP_ENV=development` and `SKIP_AUTH=true` are set. The current Flutter login is
not connected to Firebase Auth, so authenticated deployments must pass an
ID-token callback through `RentEasyApp.apiIdTokenProvider`; do not embed a token
in the app.