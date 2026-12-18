import Foundation
import LocalAuthentication
import CryptoKit
import Security
import SwiftUI

enum AppLockMode: String, CaseIterable, Identifiable {
    case off = "Off"
    case faceID = "Face ID"
    case passcode = "Passcode"
    case authenticator = "Google Authenticator"
    case all = "All (Face ID + Passcode + 2FA)"

    var id: String { rawValue }
}

final class AppLockManager: ObservableObject {
    static let shared = AppLockManager()

    @Published var isLocked: Bool = false
    @Published var biometricVerified: Bool = false
    @Published var authError: String?

    @AppStorage("appLockMode") var lockModeRaw: String = AppLockMode.off.rawValue
    @AppStorage("lockOnBackground") var lockOnBackground: Bool = true

    private let passcodeKey = "com.airtransfer.appPasscode"
    private let totpSecretKey = "com.airtransfer.totpSecret"

    var lockMode: AppLockMode {
        get { AppLockMode(rawValue: lockModeRaw) ?? .off }
        set {
            lockModeRaw = newValue.rawValue
            objectWillChange.send()
        }
    }

    var needsFaceID: Bool {
        lockMode == .faceID || lockMode == .all
    }

    var needsPasscode: Bool {
        (lockMode == .passcode || lockMode == .all) && !savedPasscode.isEmpty
    }

    var needsAuthenticator: Bool {
        lockMode == .authenticator || lockMode == .all
    }

    var savedPasscode: String {
        get { readKeychain(account: passcodeKey) ?? "" }
        set {
            saveKeychain(account: passcodeKey, value: newValue)
            objectWillChange.send()
        }
    }

    var totpSecret: String {
        get {
            if let existing = readKeychain(account: totpSecretKey), !existing.isEmpty {
                return existing
            }
            let fresh = Self.generateBase32Secret()
            saveKeychain(account: totpSecretKey, value: fresh)
            return fresh
        }
        set {
            saveKeychain(account: totpSecretKey, value: newValue)
            objectWillChange.send()
        }
    }

    var otpAuthURI: String {
        "otpauth://totp/AirTransfer:iPhone?secret=\(totpSecret)&issuer=AirTransfer&digits=6&period=30"
    }

    private init() {
        lockIfNeeded(force: true)
    }

    func regenerateTOTPSecret() {
        totpSecret = Self.generateBase32Secret()
    }

    func lockIfNeeded(force: Bool = false) {
        guard lockMode != .off else {
            isLocked = false
            return
        }
        if force || lockOnBackground {
            if lockMode == .passcode && savedPasscode.isEmpty {
                isLocked = false
                return
            }
            biometricVerified = false
            authError = nil
            isLocked = true
        }
    }

    func authenticateBiometrics(completion: ((Bool) -> Void)? = nil) {
        let context = LAContext()
        var error: NSError?
        let reason = "Unlock AirTransfer"

        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, evalError in
                DispatchQueue.main.async {
                    if success {
                        self.biometricVerified = true
                        self.authError = nil
                        if self.lockMode == .faceID {
                            self.isLocked = false
                        }
                        completion?(true)
                    } else {
                        self.authError = evalError?.localizedDescription ?? "Biometric authentication failed"
                        completion?(false)
                    }
                }
            }
        } else if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, evalError in
                DispatchQueue.main.async {
                    if success {
                        self.biometricVerified = true
                        self.authError = nil
                        if self.lockMode == .faceID {
                            self.isLocked = false
                        }
                        completion?(true)
                    } else {
                        self.authError = evalError?.localizedDescription ?? "Authentication failed"
                        completion?(false)
                    }
                }
            }
        } else {
            DispatchQueue.main.async {
                self.authError = error?.localizedDescription ?? "Face ID / Passcode unavailable on this device"
                completion?(false)
            }
        }
    }

    func attemptUnlock(passcode: String, totpCode: String) -> Bool {
        authError = nil

        if needsFaceID && !biometricVerified {
            authError = "Please verify Face ID / Touch ID first."
            return false
        }

        if needsPasscode && passcode != savedPasscode {
            authError = "Incorrect Passcode."
            return false
        }

        if needsAuthenticator && !verifyTOTP(code: totpCode) {
            authError = "Invalid Google Authenticator 6-digit code."
            return false
        }

        isLocked = false
        biometricVerified = false
        authError = nil
        return true
    }

    // MARK: - RFC 6238 TOTP (Google Authenticator compatible)

    func verifyTOTP(code: String, window: Int = 1) -> Bool {
        let cleaned = code.filter { $0.isNumber }
        guard cleaned.count == 6, let secretData = Self.base32Decode(totpSecret) else {
            return false
        }
        let counter = UInt64(Date().timeIntervalSince1970) / 30
        for offset in -window...window {
            let step = Int64(counter) + Int64(offset)
            if step >= 0, Self.generateTOTP(secret: secretData, counter: UInt64(step)) == cleaned {
                return true
            }
        }
        return false
    }

    private static func generateTOTP(secret: Data, counter: UInt64) -> String {
        var bigEndianCounter = counter.bigEndian
        let counterData = Data(bytes: &bigEndianCounter, count: MemoryLayout<UInt64>.size)
        let key = SymmetricKey(data: secret)
        let hmac = HMAC<Insecure.SHA1>.authenticationCode(for: counterData, using: key)
        let hash = Array(hmac)
        let offset = Int(hash[hash.count - 1] & 0x0f)
        let truncated = (UInt32(hash[offset] & 0x7f) << 24)
            | (UInt32(hash[offset + 1]) << 16)
            | (UInt32(hash[offset + 2]) << 8)
            | UInt32(hash[offset + 3])
        let otp = truncated % 1_000_000
        return String(format: "%06u", otp)
    }

    private static func generateBase32Secret(byteCount: Int = 20) -> String {
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")
        var bytes = [UInt8](repeating: 0, count: byteCount)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        var result = ""
        for b in bytes {
            result.append(alphabet[Int(b) % alphabet.count])
        }
        return result
    }

    private static func base32Decode(_ input: String) -> Data? {
        let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567"
        var lookup: [Character: UInt8] = [:]
        for (i, c) in alphabet.enumerated() { lookup[c] = UInt8(i) }

        let cleaned = input.uppercased().filter { $0 != "=" && !$0.isWhitespace }
        var buffer: UInt32 = 0
        var bitsLeft = 0
        var data = Data()

        for char in cleaned {
            guard let val = lookup[char] else { return nil }
            buffer = (buffer << 5) | UInt32(val)
            bitsLeft += 5
            if bitsLeft >= 8 {
                bitsLeft -= 8
                data.append(UInt8((buffer >> bitsLeft) & 0xff))
            }
        }
        return data
    }

    // MARK: - Keychain Helpers

    private func saveKeychain(account: String, value: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        guard !value.isEmpty else { return }
        var addQuery = query
        addQuery[kSecValueData as String] = data
        SecItemAdd(addQuery as CFDictionary, nil)
    }

    private func readKeychain(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
