import SwiftUI

struct AskView: View {
    @Environment(TaskStore.self) private var store
    @Environment(SpeechInput.self) private var speech
    @Environment(\.dynamicTypeSize) private var typeSize
    let isObscured: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if store.currentChat.messages.isEmpty { welcome }
                    else {
                        ForEach(store.currentChat.messages) { message in
                            ChatMessageView(message: message, chatID: store.currentChat.id).id(message.id)
                        }
                    }
                    Color.clear.frame(height: 1).id("chat-bottom")
                }
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 20)
                .padding(.vertical, 20)
            }
            .defaultScrollAnchor(store.currentChat.messages.isEmpty ? .top : .bottom, for: .initialOffset)
            .accessibilityIdentifier("chat-scroll")
            .scrollDismissesKeyboard(.interactively)
            .background(Color("Background"))
            .safeAreaInset(edge: .bottom, spacing: 0) {
                ComposerView(isObscured: isObscured)
                    .frame(maxWidth: 640)
                    .padding(.horizontal, 12)
                    .padding(.top, 8)
                    .padding(.bottom, 8)
                    .frame(maxWidth: .infinity)
                    .background(Color("Background"))
            }
            .onChange(of: store.currentChat.messages.count) { _, _ in
                if let last = store.currentChat.messages.last { proxy.scrollTo(last.id, anchor: .top) }
            }
            .onChange(of: store.focusRequestID) { _, _ in
                if let id = store.focusMessageID { proxy.scrollTo(id, anchor: .top) }
            }
            .onChange(of: store.selectedChatID) { _, _ in
                if let id = store.focusMessageID { proxy.scrollTo(id, anchor: .top) }
                else { proxy.scrollTo("chat-bottom", anchor: .bottom) }
            }
        }
    }

    private var welcome: some View {
        VStack(spacing: 20) {
            if !typeSize.isAccessibilitySize {
                RobotArtwork(listening: speech.isRecording).frame(height: 145).padding(.top, 44)
                Text(speech.isRecording ? "I’m listening" : "What can I help with?")
                    .font(.system(.title2, design: .rounded, weight: .semibold))
                    .multilineTextAlignment(.center)
            }
            if !typeSize.isAccessibilitySize || store.draft.isEmpty {
                Button(action: store.useSample) {
                    HStack(spacing: 12) {
                        Image(systemName: "cup.and.saucer").foregroundStyle(Color("AccentColor"))
                        Text("Milk tea pickup").font(.callout)
                        Spacer()
                        Text("Demo").font(.caption).foregroundStyle(Color("SecondaryText"))
                        Image(systemName: "arrow.up.left").font(.caption).accessibilityHidden(true)
                    }
                    .padding(16)
                    .background(Color("Surface"), in: .rect(cornerRadius: 18))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("sample-task")
            }
        }
        .frame(maxWidth: .infinity)
    }
}
