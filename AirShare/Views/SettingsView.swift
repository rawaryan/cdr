import SwiftUI
import CoreImage.CIFilterBuiltins

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var appLock = AppLockManager.shared
    @State private var portText: String = ""
    @State private var showPassword = false
    @State private var newPasscode: String = ""
    @State private var testTOTP: String = ""
    @State private var savedBanner: String?

    private let ciContext = CIContext()
    private let qrFilter = CIFilter.qrCodeGenerator()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Port")
                        Spacer()
                        TextField("8080", text: $portText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                            .onChange(of: portText) { newValue in
                                let filtered = newValue.filter { $0.isNumber }
                                if filtered != newValue { portText = filtered }
                                if let p = Int(filtered), (1024...65535).contains(p) {
                                    appState.port = p
                                }
                            }
                    }

                    if appState.isServerRunning {
                        Button {
                            dismissKeyboard()
                            appState.restartServerIfNeeded()
                            showNotice("Server restarted on port \(appState.effectivePort)")
                        } label: {
                            Label("Restart Server to Apply Port", systemImage: "arrow.triangle.2.circlepath")
                        }
                    }
                } header: {
                    Text("Network")
                } footer: {
                    Text("Choose a port between 1024 and 65535 (default: 8080).")
                }

                Section {
                    TextField("Subfolder (e.g. Downloads)", text: $appState.defaultSaveFolder)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                } header: {
                    Text("Default Save Folder")
                } footer: {
                    Text("Leave blank to save directly in On My iPhone → AirTransfer, or enter a subfolder name.")
                }

                Section {
                    Picker("App Lock Mode", selection: $appLock.lockModeRaw) {
                        ForEach(AppLockMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode.rawValue)
                        }
                    }

                    if appLock.lockMode != .off {
                        Toggle("Lock When Leaving App", isOn: $appLock.lockOnBackground)
                    }

                    if appLock.lockMode == .passcode || appLock.lockMode == .all {
                        HStack {
                            SecureField(appLock.savedPasscode.isEmpty ? "Set App Passcode" : "Change Passcode", text: $newPasscode)
                                .submitLabel(.done)
                            Button("Save") {
                                dismissKeyboard()
                                guard !newPasscode.isEmpty else { return }
                                appLock.savedPasscode = newPasscode
                                newPasscode = ""
                                showNotice("App Passcode saved")
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(newPasscode.isEmpty)
                        }
                    }

                    if appLock.lockMode == .authenticator || appLock.lockMode == .all {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Scan in Google Authenticator")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)

                            if let qr = generateQRCode(from: appLock.otpAuthURI) {
                                HStack {
                                    Spacer()
                                    Image(uiImage: qr)
                                        .interpolation(.none)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 150, height: 150)
                                        .padding(8)
                                        .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                                    Spacer()
                                }
                            }

                            Text("Secret: \(appLock.totpSecret)")
                                .font(.system(.caption2, design: .monospaced))
                                .textSelection(.enabled)

                            HStack(spacing: 10) {
                                Button("Copy Secret") {
                                    UIPasteboard.general.string = appLock.totpSecret
                                    showNotice("Authenticator secret copied")
                                }
                                .buttonStyle(.bordered)

                                Button("Regenerate") {
                                    appLock.regenerateTOTPSecret()
                                    showNotice("Generated new Authenticator key")
                                }
                                .buttonStyle(.bordered)
                            }

                            HStack {
                                TextField("Test 6-digit code", text: $testTOTP)
                                    .keyboardType(.numberPad)
                                Button("Verify") {
                                    dismissKeyboard()
                                    if appLock.verifyTOTP(code: testTOTP) {
                                        showNotice("Google Authenticator verified!")
                                    } else {
                                        showNotice("Invalid code — check time sync")
                                    }
                                    testTOTP = ""
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    if appLock.lockMode != .off {
                        Button {
                            appLock.lockIfNeeded(force: true)
                        } label: {
                            Label("Lock App Now", systemImage: "lock.fill")
                        }
                    }
                } header: {
                    Text("App Lock & Biometrics")
                } footer: {
                    Text("Protect AirTransfer with Face ID, a custom Passcode, Google Authenticator (offline 2FA), or all three combined.")
                }

                Section {
                    Toggle("Require Username & Password", isOn: $appState.requirePassword)

                    if appState.requirePassword {
                        TextField("Username", text: $appState.authUsername)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .submitLabel(.done)

                        HStack {
                            if showPassword {
                                TextField("Password", text: $appState.authPassword)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .submitLabel(.done)
                            } else {
                                SecureField("Password", text: $appState.authPassword)
                                    .submitLabel(.done)
                            }
                            Button {
                                showPassword.toggle()
                            } label: {
                                Image(systemName: showPassword ? "eye.slash" : "eye")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } header: {
                    Text("Web Login Protection")
                } footer: {
                    Text("Protects your IP:PORT web dashboard with HTTP Basic Auth.")
                }

                Section {
                    Toggle("Crypto Token Link", isOn: $appState.useCryptoToken)

                    if appState.useCryptoToken {
                        Toggle("Also require Username & Password", isOn: $appState.tokenRequiresAuth)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Active Token")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(appState.cryptoToken)
                                .font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled)
                        }

                        Button {
                            appState.regenerateCryptoToken()
                            showNotice("Generated new Crypto Token")
                        } label: {
                            Label("Regenerate Crypto Token", systemImage: "key.fill")
                        }

                        Button {
                            UIPasteboard.general.string = appState.serverURLString
                            showNotice("Token link copied")
                        } label: {
                            Label("Copy Token Link", systemImage: "doc.on.doc")
                        }
                    }
                } header: {
                    Text("Crypto Token Security")
                } footer: {
                    Text(appState.tokenRequiresAuth
                         ? "Visitors need BOTH the secret token link and your Username/Password."
                         : "Visitors with the secret token link can open the dashboard without entering a password.")
                }

                Section {
                    Toggle("Keep Running in Background", isOn: $appState.keepRunningInBackground)
                    Toggle("Keep Screen Awake", isOn: $appState.keepScreenAwake)
                } header: {
                    Text("Background & Display")
                } footer: {
                    Text("Keep Running in Background lets AirTransfer stay active even when you switch to another app or lock your iPhone.")
                }

                Section {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.white)
                                .frame(width: 42, height: 42)
                            Image("RocketLogo")
                                .resizable()
                                .renderingMode(.template)
                                .foregroundStyle(Color(red: 0.04, green: 0.55, blue: 0.42))
                                .scaledToFit()
                                .frame(width: 24, height: 24)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("AirTransfer v\(appState.appVersion)")
                                .font(.headline)
                            Text("Crafted by Bearfly Company")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)

                    Text("AirTransfer delivers zero-lag, private local Wi-Fi file, photo, contact, and clipboard transfers between your iPhone and desktop — with no cloud uploads or cable required.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let siteURL = URL(string: "https://airtransfer.in") {
                        Link(destination: siteURL) {
                            HStack {
                                Label("airtransfer.in", systemImage: "globe")
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("About")
                }

                if let banner = savedBanner {
                    Section {
                        Text(banner)
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        dismissKeyboard()
                    }
                }
            }
            .onAppear {
                portText = String(appState.effectivePort)
            }
        }
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private func showNotice(_ msg: String) {
        savedBanner = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            savedBanner = nil
        }
    }

    private func generateQRCode(from string: String) -> UIImage? {
        qrFilter.message = Data(string.utf8)
        guard let outputImage = qrFilter.outputImage else { return nil }
        let scaled = outputImage.transformed(by: CGAffineTransform(scaleX: 7, y: 7))
        guard let cgimg = ciContext.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgimg)
    }
}
