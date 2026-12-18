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
                VStack(spacing: 18) {
                    statusCard
                    connectionCard
                    controlsCard
                    statsCard
                }
                .padding()
            }
            .navigationTitle("AirShare")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        appState.refreshNetworkInfo()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
        }
    }

    private var statusCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(appState.isServerRunning ? Color.green.opacity(0.18) : Color.gray.opacity(0.18))
                    .frame(width: 52, height: 52)
                Image(systemName: appState.isServerRunning ? "antenna.radiowaves.left.and.right" : "wifi.slash")
                    .font(.title2)
                    .foregroundStyle(appState.isServerRunning ? .green : .secondary)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(appState.isServerRunning ? "Wi-Fi Server Active" : "Server Stopped")
                    .font(.headline)
                Text(appState.isServerRunning
                     ? "Open the URL below in your PC browser"
                     : (appState.serverError ?? "Tap Start Server to begin sharing"))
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
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var connectionCard: some View {
        VStack(spacing: 14) {
            Text("PC Browser Address")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(appState.serverURLString)
                .font(.system(.title3, design: .monospaced).bold())
                .textSelection(.enabled)

            if let qrImage = generateQRCode(from: appState.serverURLString) {
                Image(uiImage: qrImage)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 150, height: 150)
                    .padding(10)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
            }

            HStack(spacing: 12) {
                Button {
                    UIPasteboard.general.string = appState.serverURLString
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        copied = false
                    }
                } label: {
                    Label(copied ? "Copied!" : "Copy URL", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var controlsCard: some View {
        VStack(spacing: 12) {
            Toggle(isOn: $appState.keepScreenAwake) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Keep Screen Awake")
                        .font(.body.weight(.medium))
                    Text("Prevents iOS from pausing the Wi-Fi server during transfers")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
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
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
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
        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
    }

    private func generateQRCode(from string: String) -> UIImage? {
        filter.message = Data(string.utf8)
        guard let outputImage = filter.outputImage else { return nil }
        let scaled = outputImage.transformed(by: CGAffineTransform(scaleX: 8, y: 8))
        guard let cgimg = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgimg)
    }
}
