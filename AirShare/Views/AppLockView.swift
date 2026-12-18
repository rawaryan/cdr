import SwiftUI

struct AppLockView: View {
    @ObservedObject var lockManager = AppLockManager.shared
    @State private var passcodeInput: String = ""
    @State private var totpInput: String = ""

    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 22) {
                    Spacer(minLength: 36)

                    ZStack {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color.white)
                            .frame(width: 74, height: 74)
                            .shadow(color: Color.black.opacity(0.18), radius: 14, x: 0, y: 6)
                        Image("RocketLogo")
                            .resizable()
                            .renderingMode(.template)
                            .foregroundStyle(Color(red: 0.04, green: 0.55, blue: 0.42))
                            .scaledToFit()
                            .frame(width: 42, height: 42)
                    }

                    VStack(spacing: 6) {
                        Text("AirTransfer Locked")
                            .font(.title2.bold())
                        Text(lockManager.lockMode.rawValue)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.accentColor.opacity(0.16), in: Capsule())
                            .foregroundStyle(Color.accentColor)
                    }

                    VStack(spacing: 14) {
                        if lockManager.needsFaceID {
                            Button {
                                lockManager.authenticateBiometrics()
                            } label: {
                                HStack {
                                    Image(systemName: lockManager.biometricVerified ? "checkmark.circle.fill" : "faceid")
                                        .font(.title3)
                                    Text(lockManager.biometricVerified ? "Face ID Verified" : "Unlock with Face ID")
                                        .font(.headline)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(lockManager.biometricVerified ? .green : .accentColor)
                        }

                        if lockManager.needsPasscode {
                            SecureField("Enter App Passcode", text: $passcodeInput)
                                .textFieldStyle(.roundedBorder)
                                .submitLabel(.done)
                        }

                        if lockManager.needsAuthenticator {
                            TextField("6-digit Google Authenticator Code", text: $totpInput)
                                .textFieldStyle(.roundedBorder)
                                .keyboardType(.numberPad)
                                .onChange(of: totpInput) { val in
                                    let digits = val.filter { $0.isNumber }
                                    if digits.count > 6 {
                                        totpInput = String(digits.prefix(6))
                                    } else if digits != val {
                                        totpInput = digits
                                    }
                                }
                        }

                        if let err = lockManager.authError {
                            Text(err)
                                .font(.caption)
                                .foregroundStyle(.red)
                                .multilineTextAlignment(.center)
                        }

                        if lockManager.needsPasscode || lockManager.needsAuthenticator {
                            Button {
                                dismissKeyboard()
                                if lockManager.attemptUnlock(passcode: passcodeInput, totpCode: totpInput) {
                                    passcodeInput = ""
                                    totpInput = ""
                                }
                            } label: {
                                Label("Unlock AirTransfer", systemImage: "lock.open.fill")
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding(20)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                    Spacer()
                }
                .padding(.horizontal, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { dismissKeyboard() }
            }
        }
        .onAppear {
            if lockManager.needsFaceID && !lockManager.biometricVerified {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    lockManager.authenticateBiometrics()
                }
            }
        }
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
