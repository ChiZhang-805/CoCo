import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import UIKit

struct ComposerView: View {
    @Environment(TaskStore.self) private var store
    @Environment(AISettings.self) private var ai
    @Environment(DroneDreamAccount.self) private var account
    @Environment(SpeechInput.self) private var speech
    @Environment(ReadingController.self) private var reading
    @Environment(\.cocoReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.openURL) private var openURL
    @ScaledMetric(relativeTo: .body) private var inputSize = 16.0
    @FocusState private var focused: Bool
    @State private var draftBeforeSpeech = ""
    @State private var dictationChatID: UUID?
    @State private var filesPresented = false
    @State private var photosPresented = false
    @State private var photo: PhotosPickerItem?
    @State private var importing = false
    @State private var promptsPresented = false
    @State private var importIssue: String?
    let isObscured: Bool

    var body: some View {
        @Bindable var store = store
        VStack(alignment: .leading, spacing: 8) {
            if store.currentChat.selectedReplyStyle != .automatic {
                Text("\(store.currentChat.selectedReplyStyle.rawValue) replies")
                    .font(.caption).foregroundStyle(Color("SecondaryText"))
                    .accessibilityIdentifier("chat-reply-style")
            }
            if let issue = reading.issue {
                HStack {
                    Text(issue).font(.footnote)
                    Spacer()
                    Button("Dismiss reading error", systemImage: "xmark") { reading.issue = nil }.labelStyle(.iconOnly).frame(width: 44, height: 44)
                }.foregroundStyle(Color("SecondaryText"))
            }
            if reading.messageID != nil {
                HStack {
                    Label(reading.isPaused ? "Reading paused" : "Reading aloud", systemImage: "speaker.wave.2").font(.footnote)
                    Spacer()
                    Button(reading.isPaused ? "Resume reading" : "Pause reading", systemImage: reading.isPaused ? "play.fill" : "pause.fill") { reading.togglePause() }
                        .labelStyle(.iconOnly).frame(width: 44, height: 44)
                    Button("Stop reading", systemImage: "xmark") { reading.stop() }.labelStyle(.iconOnly).frame(width: 44, height: 44)
                }.padding(.horizontal, 12).background(Color("Surface"), in: .rect(cornerRadius: 18))
            }
            if let issue = speech.issue { microphoneError(issue) }
            if let importIssue {
                HStack {
                    Text(importIssue).font(.footnote)
                    Spacer()
                    Button("Dismiss attachment error", systemImage: "xmark") { self.importIssue = nil }
                        .labelStyle(.iconOnly).font(.system(size: 20)).frame(width: 44, height: 44)
                }
                .foregroundStyle(Color("SecondaryText"))
            }
            VStack(spacing: 8) {
                if let reference = store.currentChat.draftReference { ReferenceView(reference: reference, remove: { store.removeQuote() }) }
                if !store.currentChat.attachments.isEmpty {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(store.currentChat.attachments) { file in
                                AttachmentChip(file: file, remove: { store.removeAttachment(file) }).frame(maxWidth: 280)
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                }
                if importing {
                    HStack(spacing: 8) {
                        if reduceMotion { Image(systemName: "doc").accessibilityHidden(true) }
                        else { ProgressView().controlSize(.small).accessibilityHidden(true) }
                        Text("Adding file…").font(.footnote)
                    }
                    .foregroundStyle(Color("SecondaryText"))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 6)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("importing-attachment")
                }
                TextField("Message CoCo", text: $store.draft,
                          prompt: Text("Message CoCo").foregroundStyle(Color("SecondaryText")), axis: .vertical)
                    .font(.system(size: inputSize))
                    .lineLimit(1...(typeSize.isAccessibilitySize ? 3 : 4))
                    .focused($focused)
                    .padding(.horizontal, 6)
                    .padding(.top, 6)
                    .accessibilityLabel("Message CoCo")
                    .accessibilityIdentifier("request-field")
                    .onChange(of: store.draft) { store.saveDraft() }
                HStack(spacing: 4) {
                    attachmentMenu
                    Spacer(minLength: 4)
                    Button(action: toggleSpeech) {
                        Label(speech.isRecording ? "Stop listening" : "Dictate", systemImage: speech.isRecording ? "stop.fill" : "mic")
                            .labelStyle(.iconOnly).font(.system(size: 20)).frame(width: 44, height: 44)
                            .symbolEffect(.variableColor, isActive: speech.isRecording && !reduceMotion)
                    }
                    .buttonStyle(.plain)
                    .disabled(speech.isRequesting || importing)
                    .accessibilityIdentifier("microphone")
                    Button(action: { if store.generatingChatID == store.selectedChatID { store.stopGeneration() } else { submit() } }) {
                        Label(store.generatingChatID == store.selectedChatID ? "Stop reply" : "Send message", systemImage: store.generatingChatID == store.selectedChatID ? "stop.fill" : "arrow.up")
                            .labelStyle(.iconOnly).font(.system(size: 18, weight: .semibold)).frame(width: 30, height: 30)
                    }
                    .buttonStyle(.glassProminent).buttonBorderShape(.circle)
                    .frame(minWidth: 44, minHeight: 44)
                    .tint(Color("PrimaryFill")).foregroundStyle(Color("PrimaryText"))
                    .disabled((!store.canSend && store.generatingChatID != store.selectedChatID) || speech.isRequesting || importing)
                    .accessibilityIdentifier("submit-task")
                }
                .font(.body)
            }
            .padding(10)
            .background(Color("Surface"), in: .rect(cornerRadius: 26))
            if let project = store.projects.first(where: { $0.id == store.currentChat.projectID }) {
                Text("\(project.name) · \((project.notes ?? []).filter(\.isEnabled).count) reference notes enabled")
                    .font(.caption2).foregroundStyle(Color("SecondaryText")).lineLimit(2)
            }
            Text(store.currentChat.attachments.isEmpty ? ((ai.configuration.enabled ? ai.isReady : account.isReady) ? "AI · Recent context only · Check important details" : "On this iPhone · AI not connected") : "\(store.currentChat.attachments.count)/4 files · Extract text to send")
                .font(.caption2).foregroundStyle(Color("SecondaryText"))
                .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("composer")
        .sheet(isPresented: $promptsPresented) { LibraryView(initialSection: "Prompts") }
        .photosPicker(isPresented: $photosPresented, selection: $photo, matching: .images)
        .fileImporter(isPresented: $filesPresented, allowedContentTypes: [.pdf, .plainText, .image]) { result in
            let chatID = store.selectedChatID
            importing = true
            Task {
                defer { importing = false }
                do {
                    let url = try result.get()
                    let file = try await AttachmentStorage.shared.importFile(url)
                    store.addAttachment(file, to: chatID)
                } catch { importIssue = error.localizedDescription }
            }
        }
        .onChange(of: photo) {
            guard let photo else { return }
            let chatID = store.selectedChatID
            importing = true
            Task {
                defer { importing = false; self.photo = nil }
                do {
                    guard let data = try await photo.loadTransferable(type: Data.self) else { throw AttachmentStorage.ImportError.unsupported }
                    let type = photo.supportedContentTypes.first ?? .image
                    let file = try await AttachmentStorage.shared.save(data, name: "Photo.\(type.preferredFilenameExtension ?? "image")", type: type)
                    store.addAttachment(file, to: chatID)
                } catch { importIssue = error.localizedDescription }
            }
        }
        .onChange(of: speech.transcript) {
            guard dictationChatID == store.selectedChatID, !speech.transcript.isEmpty else { return }
            store.draft = draftBeforeSpeech + (draftBeforeSpeech.isEmpty ? "" : " ") + speech.transcript
        }
        .onChange(of: isObscured) { if isObscured { focused = false } }
        .onChange(of: store.selectedChatID) { focused = false; importIssue = nil }
        .sensoryFeedback(.selection, trigger: speech.isRecording)
    }

    private var attachmentMenu: some View {
        Menu {
            Button("Photos", systemImage: "photo") { focused = false; photosPresented = true }.disabled(store.currentChat.attachments.count >= 4)
            Button("Choose File…", systemImage: "folder") { focused = false; filesPresented = true }.disabled(store.currentChat.attachments.count >= 4)
            Divider()
            Button("Prompt shortcuts", systemImage: "text.bubble") { focused = false; promptsPresented = true }
            Button("Demo Receipt", systemImage: "doc.text") { addDemoReceipt() }.disabled(store.currentChat.attachments.count >= 4)
        } label: {
            Label("Add attachment", systemImage: "plus").labelStyle(.iconOnly).font(.system(size: 20)).frame(width: 44, height: 44)
        }
        .disabled(importing)
        .accessibilityIdentifier("add-attachment")
    }

    private func microphoneError(_ issue: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(issue, systemImage: "mic.slash").font(.callout)
            if speech.permissionDenied {
                HStack {
                    Button("Keep typing") { focused = true; speech.issue = nil }
                    Spacer()
                    Button("Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
                }.buttonStyle(.bordered)
            }
        }
        .padding(12).background(Color("Surface"), in: .rect(cornerRadius: 20))
        .accessibilityIdentifier("microphone-error")
    }

    private func addDemoReceipt() {
        let chatID = store.selectedChatID
        importing = true
        Task {
            defer { importing = false }
            do { store.addAttachment(try await AttachmentStorage.shared.demoReceipt(), to: chatID) }
            catch { importIssue = error.localizedDescription }
        }
    }

    private func toggleSpeech() {
        if speech.isRecording { speech.stop() }
        else {
            focused = false
            reading.stop()
            draftBeforeSpeech = store.draft
            dictationChatID = store.selectedChatID
            Task { await speech.start() }
        }
    }

    private func submit() { speech.stop(); focused = false; store.submit(settings: ai, account: account) }
}
