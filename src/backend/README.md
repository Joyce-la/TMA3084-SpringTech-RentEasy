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

Team members must obtain the required credentials from an authorized team member.

### 3.1 Railway MySQL Setup

**Step 1: Login to Railway**

```bash
railway login
```

**Step 2: Link the Railway Project**

Navigate to the project root directory:

```bash
cd TMA3084-SpringTech-RentEasy
```

Link the shared Railway project if it has not been linked:

```bash
railway link
```

Select the RentEasy Railway project and its MySQL service.

**Step 3: Start MySQL SSH Tunnel**

```bash
railway connect MySQL --tunnel-only
```

Keep this terminal running while using the backend.

**Step 4: Configure Environment Variables**

Open another PowerShell terminal and navigate to the backend directory:

```powershell
cd src/backend

$env:MYSQL_HOST = "127.0.0.1"
$env:MYSQL_PORT = "YOUR_CURRENT_TUNNEL_PORT"
$env:MYSQL_USER = "root"
$env:MYSQL_DATABASE = "railway"
$env:MYSQL_PASSWORD = "YOUR_MYSQL_PASSWORD"
```

Replace the placeholder values with the actual database connection details.

**Note:** The tunnel port may change whenever the tunnel restarts. Update `MYSQL_PORT` accordingly.

### 3.2 Firebase Authentication Setup

RentEasy uses Firebase Authentication to verify user identity.

Obtain the authorized Firebase Admin SDK service account JSON file.

Store the file outside the Git repository.

Example:

```text
D:\RentEasy-secrets\firebase-service-account.json
```

Configure the environment variables:

```powershell
$env:GOOGLE_APPLICATION_CREDENTIALS = "PATH_TO_SERVICE_ACCOUNT_JSON"
$env:FIREBASE_PROJECT_ID = "YOUR_FIREBASE_PROJECT_ID"
```

The Firebase project ID must match the shared RentEasy Firebase project.

### 3.3 Gemini API Setup

RentEasy uses the Gemini API to generate AI Assistant responses.

Obtain an authorized Gemini API key and configure:

```powershell
$env:GEMINI_API_KEY = "YOUR_GEMINI_API_KEY"
$env:GEMINI_MODEL = "gemini-3.5-flash-lite"
```

### 3.4 AI Request Limit (Optional)

Configure the AI request limit:

```powershell
$env:AI_DAILY_LIMIT = "50"
```

Default limit: 50 requests per user.

**Note:** The current rate limiter uses in-memory storage. Its usage records reset when the backend restarts.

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

## 6. Run Tests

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

## 7. Troubleshooting

| Problem | Possible Solution |
|---|---|
| MySQL connection refused | Check whether the Railway SSH tunnel is running. |
| MySQL connection closed | Restart the tunnel and update `MYSQL_PORT`. |
| 401 Unauthorized | Obtain a new Firebase ID token. |
| 429 Too Many Requests | Check whether the AI request limit has been reached. |
| 502 AI Provider Error | Check Gemini API configuration and provider availability. |
| 503 AI Not Configured | Check the required environment variables. |

## 8. Security Notes

- Never commit API keys, passwords, tokens, or service account JSON files.
- Store sensitive credentials outside the Git repository.
- Do not expose Firebase Admin credentials in the Flutter application.
- Only authorized team members should access shared services.
- Share credentials securely with authorized team members only.

---
