//
//  SpeechListener.swift
//  Chopnow
//

import Foundation
import Observation
import Speech
import AVFoundation

/// Listens to the microphone and turns what it hears into text.
@Observable
final class SpeechListener {
    enum Problem: Equatable {
        /// The person has not allowed the microphone or speech recognition.
        case notAllowed
        /// Speech recognition cannot run here, e.g. no microphone or no recogniser.
        case unavailable
    }

    /// What has been heard so far in the current turn.
    private(set) var transcript = ""
    private(set) var isListening = false
    private(set) var problem: Problem?

    private let capture = SpeechCapture()
    /// When the transcript last changed, to spot a pause.
    private var lastHeardAt = Date.now

    /// How long a pause ends the turn, in seconds.
    private static let pauseLength = 1.6
    /// How long to wait for someone to start talking, in seconds.
    private static let patience = 8.0

    /// Listens for one turn and returns what was said once the person pauses.
    /// Returns nil if nothing was heard, listening was stopped, or it cannot listen.
    func listenForOneTurn() async -> String? {
        transcript = ""
        problem = nil

        guard await SpeechCapture.authorize() else {
            problem = .notAllowed
            return nil
        }

        let updates: AsyncStream<SpeechCapture.Update>
        do {
            updates = try await capture.start()
        } catch {
            problem = .unavailable
            return nil
        }
        isListening = true
        lastHeardAt = .now

        // End the turn after a pause, or if no one speaks at all.
        let watchdog = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(200))
                guard let self, self.isListening else { return }
                let quiet = Date.now.timeIntervalSince(self.lastHeardAt)
                if quiet > (self.transcript.isEmpty ? Self.patience : Self.pauseLength) {
                    await self.capture.finishAudio()
                    return
                }
            }
        }

        var hasFailed = false
        for await update in updates {
            switch update {
            case .heard(let text, let isFinal):
                if text != transcript {
                    transcript = text
                    lastHeardAt = .now
                }
                if isFinal {
                    break
                }
            case .failed:
                hasFailed = true
            }
        }

        watchdog.cancel()
        isListening = false
        await capture.stop()

        let heard = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        if heard.isEmpty, hasFailed {
            // The recogniser gave up without hearing anything.
            problem = .unavailable
        }
        return heard.isEmpty ? nil : heard
    }

    /// Stops listening straight away.
    func stop() {
        isListening = false
        Task {
            await capture.stop()
        }
    }
}

/// The microphone and the recogniser. Audio hardware calls can block and their callbacks
/// arrive on system queues, so all of this stays off the main thread.
nonisolated final class SpeechCapture: @unchecked Sendable {
    enum Update: Sendable {
        case heard(String, isFinal: Bool)
        /// Recognition ended with an error.
        case failed
    }

    enum Failure: Error {
        case noRecognizer
        case noMicrophone
    }

    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    /// Guards `request` and `task`, which are touched from more than one thread.
    private let lock = NSLock()

    /// Asks for the microphone and speech recognition if needed. True if both are allowed.
    @concurrent
    static func authorize() async -> Bool {
        let speech = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
        guard speech else { return false }
        return await AVAudioApplication.requestRecordPermission()
    }

    /// Starts the microphone and the recogniser, and returns what is heard as it changes.
    @concurrent
    func start() async throws -> AsyncStream<Update> {
        tearDown()

        guard let recognizer = SFSpeechRecognizer() ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US")),
              recognizer.isAvailable else {
            throw Failure.noRecognizer
        }

        let audio = AVAudioSession.sharedInstance()
        try audio.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audio.setActive(true, options: .notifyOthersOnDeactivation)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            throw Failure.noMicrophone
        }
        // The newer tap API hands over read-only buffers, which the recogniser's request
        // cannot take yet, so this stays on the original one.
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }

        let (updates, continuation) = AsyncStream.makeStream(of: Update.self)
        let task = recognizer.recognitionTask(with: request) { result, error in
            if let result {
                continuation.yield(.heard(result.bestTranscription.formattedString, isFinal: result.isFinal))
                if result.isFinal {
                    continuation.finish()
                }
            }
            if error != nil {
                continuation.yield(.failed)
                continuation.finish()
            }
        }

        lock.withLock {
            self.request = request
            self.task = task
        }

        engine.prepare()
        do {
            try engine.start()
        } catch {
            tearDown()
            throw error
        }
        return updates
    }

    /// Stops the microphone and lets the recogniser finish with what it has.
    @concurrent
    func finishAudio() async {
        if engine.isRunning {
            engine.stop()
        }
        lock.withLock { request }?.endAudio()
    }

    /// Stops everything straight away.
    @concurrent
    func stop() async {
        tearDown()
    }

    private func tearDown() {
        if engine.isRunning {
            engine.stop()
        }
        engine.inputNode.removeTap(onBus: 0)
        let (request, task) = lock.withLock {
            let current = (self.request, self.task)
            self.request = nil
            self.task = nil
            return current
        }
        request?.endAudio()
        task?.cancel()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
