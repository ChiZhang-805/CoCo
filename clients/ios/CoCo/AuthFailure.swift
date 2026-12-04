import Foundation

struct AuthFailure: LocalizedError, Sendable {
    let code: String
    let status: Int
    var endsSession: Bool {
        ["refresh_token_not_found", "refresh_token_already_used", "session_not_found", "session_expired", "bad_jwt", "user_not_found", "user_banned"].contains(code) || status == 401
    }
    var errorDescription: String? {
        switch code {
        case "invalid_credentials": "Email or password is incorrect. You can also use an email code."
        case "email_not_confirmed": "Confirm your email before signing in."
        case "weak_password": "Choose a stronger password with at least 8 characters."
        case "user_already_exists", "email_exists": "Try signing in to your existing account."
        case "otp_expired": "This code is invalid or expired. Request a new one."
        case "signup_disabled", "email_provider_disabled": "Email registration is unavailable. Try your existing account."
        case "captcha_failed": "Additional verification is required. Open DroneDream to continue."
        case "over_email_send_rate_limit", "over_request_rate_limit", "rate_limit": "Too many attempts. Please wait before trying again."
        default:
            if endsSession { "Your session has expired. Sign in again." }
            else if status == 429 { "Too many attempts. Please wait before trying again." }
            else if status >= 500 { "Sign-in is temporarily unavailable. Please try again." }
            else { "Couldn’t sign in. Check your details and try again." }
        }
    }
}
