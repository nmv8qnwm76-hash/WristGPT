import SwiftUI

struct SettingsView: View {
    @State private var serverURL = UserDefaults.standard.string(forKey: "serverURL") ?? ""
    @State private var token = WatchKeychain.load()
    @State private var saved = false

    var body: some View {
        Form {
            Section("Connection") {
                TextField("https://your-server", text: $serverURL)
                    .textContentType(.URL)
                    .autocorrectionDisabled()
                SecureField("Watch token", text: $token)
            }
            Button(saved ? "Saved" : "Save") {
                UserDefaults.standard.set(serverURL.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "serverURL")
                WatchKeychain.save(token.trimmingCharacters(in: .whitespacesAndNewlines))
                saved = true
            }
            .tint(.green)
        }
        .navigationTitle("Settings")
    }
}
