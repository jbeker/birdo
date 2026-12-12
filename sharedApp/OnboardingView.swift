//
//  OnboardingView.swift
//  birdo
//
//  First-launch setup: explains the app and collects a working server URL.
//  Shared by macOS and iOS.
//

import SwiftUI
#if os(iOS)
import WidgetKit
#endif

struct OnboardingView: View {
    @AppStorage(AppGroup.serverURLKey, store: AppGroup.defaults) private var serverBaseURL = ""
    @AppStorage(AppGroup.demoModeKey, store: AppGroup.defaults) private var demoMode = false

    @State private var urlText = ""
    @State private var isTesting = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "bird.fill")
                .font(.system(size: 44))
                .foregroundStyle(.tint)
            Text("Welcome to birdo")
                .font(.title2.bold())
            Text("birdo shows which birds your BirdNET-Go station is hearing right now — live species cards with photos, the microphone that heard them, and playback of the recorded clips.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            serverField
            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
            Button(action: connect) {
                if isTesting {
                    ProgressView()
                        .controlSize(.small)
                        .frame(minWidth: 60)
                } else {
                    Text("Connect")
                        .frame(minWidth: 60)
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(isTesting || urlText.trimmingCharacters(in: .whitespaces).isEmpty)
            #if os(iOS)
            VStack(spacing: 4) {
                Button("Try a demo") {
                    demoMode = true  // flips the app to the main view
                }
                .disabled(isTesting)
                Text("No server yet? See birdo with sample birds.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 8)
            #endif
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: 480, maxHeight: .infinity)
        .frame(maxWidth: .infinity)
    }

    private var serverField: some View {
        TextField("Server URL", text: $urlText, prompt: Text(verbatim: "https://birdnet.example.com"))
            .textFieldStyle(.roundedBorder)
            .disabled(isTesting)
            .onSubmit(connect)
            #if os(iOS)
            .keyboardType(.URL)
            .textContentType(.URL)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            #endif
    }

    private func connect() {
        guard !isTesting else { return }
        errorMessage = nil
        isTesting = true
        Task {
            do {
                let base = try await ServerValidation.validate(serverURL: urlText)
                serverBaseURL = base.absoluteString  // flips the app to the main view
                #if os(iOS)
                WidgetCenter.shared.reloadAllTimelines()
                #endif
            } catch {
                errorMessage = error.localizedDescription
            }
            isTesting = false
        }
    }
}

#Preview {
    OnboardingView()
        .frame(width: 340, height: 440)
}
