# Current Flutter Registration and Verification Flow

## Summary

Registration is split into verification and password creation.

1. `RegisterScreen` submits name and email only.
2. `VerifyEmailScreen` opens with the email prefilled.
3. The user can:
   - tap the email link, which opens the app with a secure token, or
   - enter the 6-digit email code
4. Flutter receives a short-lived `completionToken`.
5. The verification screen changes to password and confirm-password fields.
6. Completing registration calls `POST /auth/register/complete`.
7. The backend creates the user and Flutter stores the returned JWT session.

## Layer Changes

- `RegisterScreen`: no password fields or password submission
- `VerifyEmailScreen`: automatic link verification, code fallback, password completion
- `AuthProvider`: start registration, code/token verification, complete registration
- `AuthRepository`: maps registration completion to session storage
- `AuthApiService`: calls register, verify, resend, complete, and login endpoints
- `main.dart`: handles `sharecart://verify-email?token=` and `https://sharecart.app/verify-email?token=`

## API Contracts

### Start

```json
{
  "name": "Paul",
  "email": "paul@example.com"
}
```

### Verify by code

```json
{
  "email": "paul@example.com",
  "code": "483921"
}
```

### Verify by link

The app extracts `token` from the deep link and calls:

```text
GET /auth/verify-email?token={token}
```

Both verification methods return `completionToken`.

### Complete

```json
{
  "completionToken": "short-lived-token",
  "password": "SecurePassword123"
}
```

The response is an `AuthResponseModel`; Flutter persists the JWT normally.

## UX Rules

- Do not show a manual long-token field.
- Auto-submit the code after six digits are entered.
- Show code expiry and resend feedback.
- Keep password fields hidden until email verification succeeds.
- A verified legacy account without a completion token returns to login instead of asking for another password.
- Registration retry with a pending email sends a refreshed verification message rather than creating a duplicate user.

## Deep Links

Supported:

- `sharecart://verify-email?token=...`
- `https://sharecart.app/verify-email?token=...`

Production HTTPS links require a valid Android Asset Links file and iOS Universal Links association.

## Tests

Existing Flutter tests plus auth response parsing cover the normal flow. Add widget coverage for:

- registration to verification
- six-digit completion
- link verification
- password confirmation
- login after session creation

