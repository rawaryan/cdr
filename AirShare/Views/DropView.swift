import SwiftUI

struct DropView: View {
    @EnvironmentObject var appState: AppState
    @State private var draftText: String = ""
    @FocusState private var isInputFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    TextField("Send text or link to PC...", text: $draftText, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(1...4)
                        .focused($isInputFocused)

                    Button("Send") {
                        let trimmed = draftText.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        appState.addDrop(text: trimmed, sender: UIDevice.current.name)
                        draftText = ""
                        isInputFocused = false
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()

                List {
                    if appState.drops.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "paperplane")
                                .font(.system(size: 38))
                                .foregroundStyle(.secondary)
                            Text("No Drops Yet")
                                .font(.headline)
                            Text("Send notes or links between your iPhone and PC browser.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 36)
                    } else {
                        ForEach(appState.drops) { item in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(item.text)
                                    .font(.body)
                                    .textSelection(.enabled)

                                HStack {
                                    Text("\(item.sender) • \(item.time)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Button("Copy") {
                                        UIPasteboard.general.string = item.text
                                    }
                                    .font(.caption.bold())
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("Clipboard & Drop")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        isInputFocused = false
                    }
                }
                if !appState.drops.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Clear", role: .destructive) {
                            appState.clearDrops()
                        }
                    }
                }
            }
        }
    }
}
