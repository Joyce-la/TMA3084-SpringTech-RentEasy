# RentEasy Backend

[![style: dart frog lint][dart_frog_lint_badge]][dart_frog_lint_link]
[![Powered by Dart Frog](https://img.shields.io/endpoint?url=https://tinyurl.com/dartfrog-badge)](https://dart-frog.dev)

Backend application for the RentEasy system, developed using Dart Frog.

The backend provides:

- Firebase Authentication
- Gemini AI Assistant
- Railway MySQL Database Connection
- AI Chat API
- AI Request Rate Limiting

[dart_frog_lint_badge]: https://img.shields.io/badge/style-dart_frog_lint-1DF9D2.svg
[dart_frog_lint_link]: https://pub.dev/packages/dart_frog_lint

---

## 1. Prerequisites

Check installed versions:

```bash
dart --version
flutter --version
node --version
npm --version
railway --version
```

## 2. Install Dependencies

Navigate to the backend directory:

```bash
cd src/backend
```

Install dependencies:

```bash
dart pub get
```

Install Dart Frog CLI if it is not already installed:

```bash
dart pub global activate dart_frog_cli
```

## 3. Configure Shared Services

RentEasy uses shared team resources:

- **Railway MySQL** – shared database
- **Firebase Authentication** – user authentication
- **Gemini API** – AI Assistant

### 3.1 Create .env File

Copy the example file:

```powershell
Copy-Item .env.example .env
```

Open `.env` and fill in the required credentials:

```env
# Railway MySQL
MYSQL_HOST=127.0.0.1
MYSQL_PORT=YOUR_CURRENT_TUNNEL_PORT
MYSQL_USER=root
MYSQL_PASSWORD=YOUR_MYSQL_PASSWORD
MYSQL_DATABASE=railway

# Firebase
GOOGLE_APPLICATION_CREDENTIALS=PATH_TO_SERVICE_ACCOUNT_JSON
FIREBASE_PROJECT_ID=renteasy-g02-t20

# Gemini
GEMINI_API_KEY=YOUR_GEMINI_API_KEY
GEMINI_MODEL=gemini-3.5-flash-lite

# AI Assistant
AI_DAILY_LIMIT=50
```

Obtain the required credentials from an authorized team member.

Store the Firebase service account JSON file outside the Git repository.

## 4. Run Backend Server

Before starting the backend, ensure that:

- Railway MySQL tunnel is running.
- MySQL environment variables are configured.
- Firebase credentials are configured.
- Gemini API key is configured.

Navigate to the backend directory:

```bash
cd src/backend
```

Start the development server:

```bash
dart_frog dev
```

Backend URL:

```text
http://localhost:8080
```

## 5. Test Backend Connection

### 5.1 MySQL Connection Test

Open the following URL in a browser:

```text
http://localhost:8080/
```

Expected response:

```json
{
  "status": "success",
  "message": "MySQL connected successfully!",
  "mysql_version": "8.4.13"
}
```

The MySQL version may differ depending on the database environment.

### 5.2 AI Assistant API Test

**Endpoint:**

```text
POST http://localhost:8080/ai_assistant/chat
```

**Request Headers:**

```text
Content-Type: application/json
Authorization: Bearer YOUR_FIREBASE_ID_TOKEN
```

**Request Body:**

```json
{
  "message": "Hello, what can you help me with?"
}
```

**Expected Response:**

```json
{
  "success": true,
  "data": {
    "reply": "Hello! I am the RentEasy AI Assistant..."
  }
}
```

A valid Firebase ID token is required to access the AI Assistant endpoint.

## 6. Payments API notes

Create one receipt with one or more allocations using `POST /payments/records`:

```json
{
  "receipt_number": "RCT-20261210-001",
  "total_amount": 150,
  "payment_method": "bank_transfer",
  "allocations": [
    {
      "invoice_id": 7,
      "payment_type": "rental",
      "payment_amount": 100
    },
    {
      "invoice_id": 7,
      "deposit_id": 3,
      "payment_type": "deposit",
      "payment_amount": 50
    }
  ]
}
```

The allocation amounts must add up to `total_amount`. Include both IDs on a
deposit allocation when it should count toward the invoice's paid amount. The
backend calculates invoice totals from the rental and deposit records. Get the
full receipt and all its allocations from `GET /payments/transactions/:id`.

The one-time database change is in
`migrations/20261210_add_payment_transactions.sql`. Apply it before deploying
this backend version. Full deposit refunds require `eligible_to_refund`; a
partial refund requires the deposit to be `checking` and its deduction record
to reconcile with the refund amount.

The Payments scheduler checks due deposits every minute. When the three-day
checking period ends, it changes the deposit to `eligible_to_refund` and adds
an in-app reminder. The app reads reminders from `GET /payments/reminders` and
marks one read with `POST /payments/reminders/:reminderId/read`. Filter unread
items by `read_at: null`. Apply `migrations/20261210_add_reminder_read_at.sql`
to an existing database before deploying this reminder API.

## 7. Run Tests

Navigate to the backend directory:

```bash
cd src/backend
```

Run static analysis:

```bash
dart analyze
```

Run all tests:

```bash
dart test
```

Both commands should complete successfully before submitting backend changes.

## 8. Troubleshooting

| Problem | Possible Solution |
|---|---|
| MySQL connection refused | Check whether the Railway SSH tunnel is running. |
| MySQL connection closed | Restart the tunnel and update `MYSQL_PORT`. |
| 401 Unauthorized | Obtain a new Firebase ID token. |
| 429 Too Many Requests | Check whether the AI request limit has been reached. |
| 502 AI Provider Error | Check Gemini API configuration and provider availability. |
| 503 AI Not Configured | Check the required environment variables. |

## 9. Security Notes

- Never commit API keys, passwords, tokens, or service account JSON files.
- Store sensitive credentials outside the Git repository.
- Do not expose Firebase Admin credentials in the Flutter application.
- Only authorized team members should access shared services.
- Share credentials securely with authorized team members only.

---
