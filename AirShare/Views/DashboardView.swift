import SwiftUI
import CoreImage.CIFilterBuiltins

struct DashboardView: View {
    @EnvironmentObject var appState: AppState
    @State private var copied = false

    private let context = CIContext()
    private let filter = CIFilter.qrCodeGenerator()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    premiumHeader
                    statusCard
                    connectionCard
                    securityBadges
                    statsCard
                }
                .padding()
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var premiumHeader: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(Color.white)
                    .frame(width: 52, height: 52)
                    .shadow(color: Color.black.opacity(0.18), radius: 8, x: 0, y: 4)
                Image("RocketLogo")
                    .resizable()
                    .renderingMode(.template)
                    .foregroundStyle(Color(red: 0.04, green: 0.55, blue: 0.42))
                    .scaledToFit()
                    .frame(width: 30, height: 30)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text("AirTransfer")
                        .font(.title2.bold())
                    Text("v\(appState.appVersion)")
                        .font(.caption2.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.accentColor.opacity(0.18), in: Capsule())
                        .foregroundStyle(Color.accentColor)
                }
                Text("Local Wi-Fi Mode • Bearfly Company")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                appState.refreshNetworkInfo()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.body.weight(.semibold))
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial, in: Circle())
            }
        }
        .padding(.top, 4)
    }

    private var statusCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(appState.isServerRunning ? Color.green.opacity(0.18) : Color.gray.opacity(0.18))
                    .frame(width: 48, height: 48)
                Image(systemName: appState.isServerRunning ? "wifi" : "wifi.slash")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(appState.isServerRunning ? .green : .secondary)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(appState.isServerRunning ? "Wi-Fi Server Active" : "Server Stopped")
                    .font(.headline)
                Text(appState.isServerRunning
                     ? "Open the URL below in your PC browser"
                     : (appState.serverError ?? "Tap Start to launch local Wi-Fi server"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button(appState.isServerRunning ? "Stop" : "Start") {
                appState.toggleServer()
            }
            .buttonStyle(.borderedProminent)
            .tint(appState.isServerRunning ? .red : .green)
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var connectionCard: some View {
        VStack(spacing: 14) {
            Text(appState.useCryptoToken ? "PC Browser Address (Crypto Token)" : "PC Browser Address")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(appState.serverURLString)
                .font(.system(.callout, design: .monospaced).bold())
                .multilineTextAlignment(.center)
                .textSelection(.enabled)

            if let qrImage = generateQRCode(from: appState.serverURLString) {
                Image(uiImage: qrImage)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 145, height: 145)
                    .padding(10)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            Button {
                UIPasteboard.general.string = appState.serverURLString
                copied = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    copied = false
                }
            } label: {
                Label(copied ? "Copied!" : "Copy Link", systemImage: copied ? "checkmark" : "doc.on.doc")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var securityBadges: some View {
        HStack(spacing: 8) {
            badge(text: "Port \(appState.effectivePort)", icon: "network", active: true)
            badge(text: appState.requirePassword ? "Pass ON" : "No Pass",
                  icon: appState.requirePassword ? "lock.fill" : "lock.open",
                  active: appState.requirePassword)
            badge(text: appState.keepRunningInBackground ? "BG ON" : "BG OFF",
                  icon: "bolt.fill",
                  active: appState.keepRunningInBackground)
        }
    }

    private func badge(text: String, icon: String, active: Bool) -> some View {
        Label(text, systemImage: icon)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .background(active ? Color.accentColor.opacity(0.15) : Color.secondary.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .foregroundStyle(active ? Color.accentColor : .secondary)
    }

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Session Activity")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack {
                statBox(title: "Shared Files", value: "\(appState.files.count)")
                statBox(title: "Transfers", value: "\(appState.transferCount)")
            }

            Text("Last: \(appState.lastActivityText)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func statBox(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.title2.bold())
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func generateQRCode(from string: String) -> UIImage? {
        filter.message = Data(string.utf8)
        guard let outputImage = filter.outputImage else { return nil }
        let scaled = outputImage.transformed(by: CGAffineTransform(scaleX: 8, y: 8))
        guard let cgimg = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgimg)
    }
}
