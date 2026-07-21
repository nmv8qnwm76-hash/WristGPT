import SwiftUI
import Observation
import WatchKit

struct Message: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

@MainActor
@Observable
final class ChatModel {
    var draft = ""
    var messages: [Message] = []
    var isLoading = false
    var error: String?

    private var previousResponseId: String?
    private let service = ChatService()

    func send() async {
        let question = draft.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !question.isEmpty, !isLoading else {
            return
        }

        draft = ""
        messages.append(
            Message(text: question, isUser: true)
        )

        isLoading = true
        error = nil

        do {
            let reply = try await service.send(
                message: question,
                previousResponseId: previousResponseId
            )

            previousResponseId = reply.responseId

            messages.append(
                Message(
                    text: reply.answer,
                    isUser: false
                )
            )
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    func newChat() {
        messages = []
        previousResponseId = nil
        error = nil
    }
}

struct ContentView: View {
    @State private var model = ChatModel()
    @State private var performedInitialInput = false
    @State private var inputIsBeingPresented = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 8) {
                        if model.messages.isEmpty {
                            VStack(spacing: 8) {
                                Image(
                                    systemName: "waveform.circle.fill"
                                )
                                .font(.system(size: 42))
                                .foregroundStyle(.green)

                                Text("What can I help with?")
                                    .font(.headline)
                                    .multilineTextAlignment(.center)

                                Text("Start speaking.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 16)
                        }

                        ForEach(model.messages) { message in
                            Text(message.text)
                                .font(.system(size: 15))
                                .padding(9)
                                .frame(
                                    maxWidth: .infinity,
                                    alignment: .leading
                                )
                                .background(
                                    message.isUser
                                        ? Color.green.opacity(0.23)
                                        : Color.gray.opacity(0.2)
                                )
                                .clipShape(
                                    RoundedRectangle(
                                        cornerRadius: 12
                                    )
                                )
                                .id(message.id)
                        }

                        if model.isLoading {
                            ProgressView("Thinking…")
                                .font(.caption)
                                .padding(8)
                        }

                        if let error = model.error {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                                .padding(8)
                        }
                    }
                }
                .onChange(of: model.messages.count) { _, _ in
                    if let last = model.messages.last {
                        withAnimation {
                            proxy.scrollTo(
                                last.id,
                                anchor: .bottom
                            )
                        }
                    }
                }
            }

            HStack(spacing: 6) {
                TextField(
                    "Ask anything",
                    text: $model.draft
                )
                .submitLabel(.send)
                .onSubmit {
                    Task {
                        await model.send()
                    }
                }

                Button {
                    Task {
                        await model.send()
                    }
                } label: {
                    Image(
                        systemName: "arrow.up.circle.fill"
                    )
                }
                .buttonStyle(.plain)
                .font(.title2)
                .disabled(
                    model.draft.isEmpty ||
                    model.isLoading
                )
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        model.newChat()
                    } label: {
                        Image(systemName: "plus")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .navigationTitle("WristGPT")
        }
        .onAppear {
            guard !performedInitialInput else {
                return
            }

            performedInitialInput = true
            startAutomaticDictation()
        }
        .onOpenURL { url in
            guard
                url.scheme == "wristgpt",
                url.host == "dictate"
            else {
                return
            }

            startAutomaticDictation()
        }
    }

    private func startAutomaticDictation() {
        guard !inputIsBeingPresented else {
            return
        }

        inputIsBeingPresented = true

        Task { @MainActor in
            try? await ContinuousClock().sleep(
                for: .milliseconds(500)
            )

            guard let controller =
                WKApplication.shared()
                    .visibleInterfaceController
            else {
                inputIsBeingPresented = false
                return
            }

            let results =
                await controller.presentTextInputController(
                    withSuggestions: nil,
                    allowedInputMode: .plain
                )

            inputIsBeingPresented = false

            guard let question =
                results?.first as? String
            else {
                return
            }

            model.draft = question
            await model.send()
        }
    }
}
