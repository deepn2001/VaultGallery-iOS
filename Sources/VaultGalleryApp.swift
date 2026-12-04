import SwiftUI
import LocalAuthentication

@main
struct VaultGalleryApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = VaultStore()
    @State private var isUnlocked = false
    @State private var authError: String?

    var body: some Scene {
        WindowGroup {
            Group {
                if isUnlocked {
                    ContentView(store: store, onLock: { isUnlocked = false })
                } else {
                    LockScreenView(authError: authError, onUnlock: authenticate)
                        .onAppear {
                            authenticate()
                        }
                }
            }
            .preferredColorScheme(.dark)
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .background {
                    isUnlocked = false
                }
            }
        }
    }

    private func authenticate() {
        let context = LAContext()
        var error: NSError?
        let reason = "Unlock your private photo gallery"

        if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, err in
                DispatchQueue.main.async {
                    if success {
                        authError = nil
                        isUnlocked = true
                    } else {
                        authError = err?.localizedDescription ?? "Authentication failed"
                    }
                }
            }
        } else {
            authError = error?.localizedDescription ?? "Passcode or Face ID unavailable"
        }
    }
}

struct LockScreenView: View {
    let authError: String?
    let onUnlock: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 56))
                .foregroundStyle(.indigo)
            Text("Vault Gallery")
                .font(.title2.bold())
            Text("Separate from Apple Photos")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let authError {
                Text(authError)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            Button(action: onUnlock) {
                Label("Unlock with Face ID", systemImage: "faceid")
                    .font(.headline)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(.indigo, in: Capsule())
                    .foregroundStyle(.white)
            }
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}
