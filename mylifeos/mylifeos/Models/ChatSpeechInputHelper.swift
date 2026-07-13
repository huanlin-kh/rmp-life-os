//
//  ChatSpeechInputHelper.swift
//  mylifeos
//
//  聊天语音转文字（Speech 框架）。
//

import AVFoundation
import Combine
import Speech
import SwiftUI

@MainActor
final class ChatSpeechRecognizer: ObservableObject {
    @Published var transcript = ""
    @Published var isRecording = false
    @Published var authorizationDenied = false

    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    func requestAuthorization() async -> Bool {
        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        guard speechStatus == .authorized else {
            authorizationDenied = true
            return false
        }

        let micGranted: Bool
        if #available(iOS 17.0, *) {
            micGranted = await AVAudioApplication.requestRecordPermission()
        } else {
            micGranted = await withCheckedContinuation { continuation in
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            }
        }
        if !micGranted { authorizationDenied = true }
        return micGranted
    }

    func startRecording() throws {
        stopRecording()
        transcript = ""

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest else { return }
        recognitionRequest.shouldReportPartialResults = true

        let inputNode = audioEngine.inputNode
        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self else { return }
            if let result {
                Task { @MainActor in
                    self.transcript = result.bestTranscription.formattedString
                }
            }
            if error != nil || (result?.isFinal == true) {
                Task { @MainActor in
                    self.stopRecording()
                }
            }
        }

        let format = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            recognitionRequest.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()
        isRecording = true
    }

    func stopRecording() {
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

struct ChatVoiceInputSheet: View {
    @ObservedObject var recognizer: ChatSpeechRecognizer
    let onConfirm: (String) -> Void
    let onDismiss: () -> Void

    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("说出你的想法，会自动转为文字")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color(red: 0.42, green: 0.50, blue: 0.62))
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)

                TextField("按住下方按钮说话，或直接输入…", text: $draft, axis: .vertical)
                    .font(.system(size: 15, weight: .medium))
                    .lineLimit(3 ... 8)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color(red: 0.96, green: 0.98, blue: 1.0))
                    )
                    .focused($focused)

                Button {
                    if recognizer.isRecording {
                        recognizer.stopRecording()
                        if !recognizer.transcript.isEmpty {
                            draft = recognizer.transcript
                        }
                    } else {
                        Task {
                            let ok = await recognizer.requestAuthorization()
                            guard ok else { return }
                            try? recognizer.startRecording()
                        }
                    }
                } label: {
                    VStack(spacing: 8) {
                        Image(systemName: recognizer.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                            .font(.system(size: 52, weight: .regular))
                            .foregroundStyle(recognizer.isRecording ? Color.red : Color(red: 0.13, green: 0.45, blue: 0.92))
                        Text(recognizer.isRecording ? "点击停止" : "点击说话")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(red: 0.38, green: 0.46, blue: 0.56))
                    }
                }
                .buttonStyle(.plain)

                if recognizer.authorizationDenied {
                    Text("请在系统设置中允许麦克风和语音识别权限")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.red.opacity(0.8))
                        .multilineTextAlignment(.center)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .navigationTitle("语音输入")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        recognizer.stopRecording()
                        onDismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("填入") {
                        recognizer.stopRecording()
                        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !text.isEmpty else { return }
                        onConfirm(text)
                    }
                    .fontWeight(.semibold)
                    .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onChange(of: recognizer.transcript) { _, newValue in
                if recognizer.isRecording, !newValue.isEmpty {
                    draft = newValue
                }
            }
            .onAppear { focused = true }
            .onDisappear { recognizer.stopRecording() }
        }
        .presentationDetents([.medium])
    }
}
