//
//  GeminiLiveVoiceClient.swift
//  ServiceApp — Real-time bidirectional voice client for Gemini 4 Live (v1beta)
//  Uses short-lived ephemeral tokens issued by ServiceApp Elastic Beanstalk backend.
//

import Foundation
import AVFoundation

final class GeminiLiveVoiceClient: NSObject {

    enum State {
        case disconnected
        case connecting
        case connected
        case error(String)
    }

    var onStateChanged: ((State) -> Void)?
    var onTranscript: ((_ isAI: Bool, _ text: String) -> Void)?
    var onSpeakingChanged: ((_ isAISpeaking: Bool) -> Void)?

    private var webSocket: URLSessionWebSocketTask?
    private var urlSession: URLSession?
    private let audioEngine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let playbackFormat = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 24000, channels: 1, interleaved: true)!
    private var isRunning = false
    private var isMuted = false
    private var tokenInfo: ReceptionistAPI.LiveTokenResponse?

    func setMuted(_ muted: Bool) {
        isMuted = muted
    }

    func start(with token: ReceptionistAPI.LiveTokenResponse) {
        stop()
        tokenInfo = token
        isRunning = true
        notifyState(.connecting)

        guard let url = URL(string: token.webSocketUrl) else {
            notifyState(.error("Invalid Gemini Live WebSocket URL"))
            return
        }

        do {
            try configureAudioSessionAndEngine()
        } catch {
            notifyState(.error("Microphone/Audio error: \(error.localizedDescription)"))
            return
        }

        let session = URLSession(configuration: .default)
        urlSession = session
        let task = session.webSocketTask(with: url)
        webSocket = task
        task.resume()

        sendSetup(token: token)
        receiveLoop()
    }

    func stop() {
        isRunning = false
        webSocket?.cancel(with: .normalClosure, reason: nil)
        webSocket = nil
        urlSession?.invalidateAndCancel()
        urlSession = nil

        audioEngine.inputNode.removeTap(onBus: 0)
        if playerNode.isPlaying { playerNode.stop() }
        if audioEngine.isRunning { audioEngine.stop() }
        notifyState(.disconnected)
    }

    private func notifyState(_ state: State) {
        DispatchQueue.main.async { [weak self] in
            self?.onStateChanged?(state)
        }
    }

    private func configureAudioSessionAndEngine() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .voiceChat, options: [.defaultToSpeaker, .allowBluetooth])
        try session.setPreferredSampleRate(16000)
        try session.setActive(true)

        if !audioEngine.attachedNodes.contains(playerNode) {
            audioEngine.attach(playerNode)
            audioEngine.connect(playerNode, to: audioEngine.mainMixerNode, format: playbackFormat)
        }

        let inputNode = audioEngine.inputNode
        if #available(iOS 13.0, *) {
            try? inputNode.setVoiceProcessingEnabled(true)
        }
        let inputFormat = inputNode.outputFormat(forBus: 0)
        guard let targetFormat = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: true),
              let converter = AVAudioConverter(from: inputFormat, to: targetFormat) else {
            throw NSError(domain: "GeminiLiveVoiceClient", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to initialize 16kHz PCM converter"])
        }

        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1600, format: inputFormat) { [weak self] buffer, _ in
            guard let self, self.isRunning, !self.isMuted else { return }
            let ratio = targetFormat.sampleRate / inputFormat.sampleRate
            let outFrames = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 1
            guard let converted = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: outFrames) else { return }

            var error: NSError?
            var consumed = false
            converter.convert(to: converted, error: &error) { _, outStatus in
                if consumed {
                    outStatus.pointee = .noDataNow
                    return nil
                }
                consumed = true
                outStatus.pointee = .haveData
                return buffer
            }
            guard error == nil, converted.frameLength > 0, let ptr = converted.int16ChannelData else { return }
            let byteCount = Int(converted.frameLength) * MemoryLayout<Int16>.size
            let data = Data(bytes: ptr[0], count: byteCount)
            self.sendAudioChunk(data)
        }

        audioEngine.prepare()
        try audioEngine.start()
        playerNode.play()
    }

    private func sendSetup(token: ReceptionistAPI.LiveTokenResponse) {
        let setup: [String: Any] = [
            "setup": [
                "model": token.model,
                "generationConfig": [
                    "responseModalities": ["AUDIO"],
                    "speechConfig": [
                        "voiceConfig": [
                            "prebuiltVoiceConfig": [
                                "voiceName": token.voiceName
                            ]
                        ],
                        "languageCode": token.voiceLanguage
                    ]
                ],
                "systemInstruction": [
                    "parts": [["text": token.systemInstruction]]
                ],
                "inputAudioTranscription": [:],
                "outputAudioTranscription": [:]
            ]
        ]
        sendJSON(setup)
    }

    private func sendAudioChunk(_ pcm16k: Data) {
        let msg: [String: Any] = [
            "realtimeInput": [
                "audio": [
                    "data": pcm16k.base64EncodedString(),
                    "mimeType": "audio/pcm;rate=16000"
                ]
            ]
        ]
        sendJSON(msg)
    }

    private func sendJSON(_ obj: [String: Any]) {
        guard isRunning,
              let ws = webSocket,
              let data = try? JSONSerialization.data(withJSONObject: obj),
              let text = String(data: data, encoding: .utf8) else { return }
        ws.send(.string(text)) { _ in }
    }

    private func receiveLoop() {
        webSocket?.receive { [weak self] result in
            guard let self, self.isRunning else { return }
            switch result {
            case .failure(let err):
                self.notifyState(.error(err.localizedDescription))
            case .success(let message):
                switch message {
                case .string(let text):
                    self.handleServerText(text)
                case .data(let data):
                    if let text = String(data: data, encoding: .utf8) {
                        self.handleServerText(text)
                    }
                @unknown default:
                    break
                }
                self.receiveLoop()
            }
        }
    }

    private func handleServerText(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }

        if json["setupComplete"] != nil {
            notifyState(.connected)
            // Trigger natural greeting immediately once connected
            sendJSON([
                "realtimeInput": [
                    "text": "The call just connected. Greet the caller warmly now."
                ]
            ])
            return
        }

        guard let serverContent = json["serverContent"] as? [String: Any] else { return }

        // Barge-in: caller interrupted Sofia -> stop buffered playback immediately
        if (serverContent["interrupted"] as? Bool) == true {
            playerNode.stop()
            playerNode.play()
            DispatchQueue.main.async { [weak self] in self?.onSpeakingChanged?(false) }
        }

        if let inputTr = serverContent["inputTranscription"] as? [String: Any],
           let txt = inputTr["text"] as? String, !txt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            DispatchQueue.main.async { [weak self] in self?.onTranscript?(false, txt.trimmingCharacters(in: .whitespacesAndNewlines)) }
        }

        if let outputTr = serverContent["outputTranscription"] as? [String: Any],
           let txt = outputTr["text"] as? String, !txt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            DispatchQueue.main.async { [weak self] in self?.onTranscript?(true, txt.trimmingCharacters(in: .whitespacesAndNewlines)) }
        }

        if let modelTurn = serverContent["modelTurn"] as? [String: Any],
           let parts = modelTurn["parts"] as? [[String: Any]] {
            for part in parts {
                if let inlineData = part["inlineData"] as? [String: Any],
                   let b64 = inlineData["data"] as? String,
                   let pcm24k = Data(base64Encoded: b64) {
                    schedulePcm24kPlayback(pcm24k)
                }
            }
        }

        if (serverContent["turnComplete"] as? Bool) == true {
            DispatchQueue.main.async { [weak self] in self?.onSpeakingChanged?(false) }
        }
    }

    private func schedulePcm24kPlayback(_ pcm24k: Data) {
        let frameCount = UInt32(pcm24k.count / MemoryLayout<Int16>.size)
        guard frameCount > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: playbackFormat, frameCapacity: frameCount),
              let dst = buffer.int16ChannelData else { return }
        buffer.frameLength = frameCount
        pcm24k.withUnsafeBytes { raw in
            if let src = raw.baseAddress {
                memcpy(dst[0], src, Int(frameCount) * MemoryLayout<Int16>.size)
            }
        }
        if !playerNode.isPlaying { playerNode.play() }
        DispatchQueue.main.async { [weak self] in self?.onSpeakingChanged?(true) }
        playerNode.scheduleBuffer(buffer, completionHandler: nil)
    }
}
