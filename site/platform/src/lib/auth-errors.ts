import { type ErrorInfo, Errors } from "efa-error-ts";
import { AccountApiError } from "efa-platform-client-ts";

const EMAIL_PATTERN = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

/** Client-side email shape check (the server validates authoritatively). */
export function isValidAccountEmail(email: string): boolean {
    return EMAIL_PATTERN.test(email.trim());
}

/** Mirrors the server-side password policy (`min(10).max(128)`). */
export function isValidAccountPassword(password: string): boolean {
    return password.length >= 10 && password.length <= 128;
}

const CODE_PATTERN = /^[0-9]{6}$/;

/** Verification codes are exactly 6 ASCII digits. */
export function isValidAccountCode(code: string): boolean {
    return CODE_PATTERN.test(code);
}

/** Returns the registered presentation for an auth flow failure. */
export function accountErrorInfo(error: unknown): ErrorInfo {
    if (error instanceof AccountApiError) {
        if (error.errorInfo !== null) return error.errorInfo;
        // Only true transport failures (the request never reached the server)
        // warrant the network message; status-less local parsing failures of a
        // received response fall through to the generic message.
        if (error.transportFailure) return Errors.networkUnavailable();
    }
    return Errors.unexpected();
}
