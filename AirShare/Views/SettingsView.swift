import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var portText: String = ""
    @State private var showPassword = false
    @State private var savedBanner: String?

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
                    Text("Login Protection")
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

                Section("About") {
                    HStack {
                        Text("App Version")
                        Spacer()
                        Text("AirTransfer v\(appState.appVersion)")
                            .foregroundStyle(.secondary)
                    }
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
}
