#if !LAB_PAD
import Foundation

/// A spoken turn with AUREA over the gadget's own Noise session (MuseVoice.swift has the formats): the reply
/// subscription opens first, then the note goes up; each finished reply is handed to `onReply` as it arrives.
enum MuseVoiceOutcome: Equatable {
    case replied(count: Int)
    case noReply
    case failed(String)
}

extension MuseBridge {
    func voiceTurn(pcm16k: [Int16], onHeard: @escaping @MainActor (String) -> Void,
                   onReply: @escaping @MainActor (String) -> Void) async -> MuseVoiceOutcome {
        guard let session = activeSession, connected else { return .failed(String(localized: "Not connected to AUREA")) }
        PilotPerformance.timeline.emitEvent("Voice recording finished")
        let body = await Task.detached(priority: .userInitiated) { [nodeId] in
            MuseVoiceNote.body(nodeId: nodeId, pcm16k: pcm16k)
        }.value
        guard !Task.isCancelled, activeSession === session, connected else {
            return .failed(String(localized: "Not connected to AUREA"))
        }
        return await session.voiceTurn(body: body,
                                       onHeard: onHeard, onReply: onReply)
    }
}

/// The event names (no text) of the last turn's subscription, for diagnosing a turn that got no reply.
@MainActor var museVoiceEventsSeen: [String] = []
/// Debug builds: the VMs AUREA listed at the last connection (id prefix, default, preferred), for device tests.
@MainActor var museVMsSeen: [String] = []
/// Debug builds: the edge's Proxy-Status of the last refused connection.
@MainActor var museHandshakeProxyStatus = ""

extension ActiveNoiseSession {
    /// Seconds AUREA may take to start answering, and the quiet after its last reply that ends the turn (it may
    /// say more than once while it works the phone).
    static let replyTimeout = 60.0
    static let settleAfterReply = 4.0

    @MainActor
    func voiceTurn(body: Data, onHeard: @escaping @MainActor (String) -> Void,
                   onReply: @escaping @MainActor (String) -> Void) async -> MuseVoiceOutcome {
        guard let ws, let transport else { return .failed(String(localized: "Not connected to AUREA")) }
        func headers(accept: String) -> [MuseHeader] {
            [MuseHeader(key: "x-request-id", value: "advpilot-\(UUID().uuidString.lowercased())"),
             MuseHeader(key: "x-app-id", value: "hatch-web"),
             MuseHeader(key: "content-type", value: "application/json"),
             MuseHeader(key: "accept", value: accept)]
        }

        var turn = MuseChatTurn()
        museVoiceEventsSeen = []
        var pending = Data()
        var subscribed = true
        var lastReply: Date?
        var heardShown = ""
        let subscription: (streamId: Int64, frames: [Data])
        do {
            subscription = try transport.encryptHttpRequest(method: "POST", path: "/chat/subscribe", body: Data("{}".utf8),
                                                            headers: headers(accept: "application/x-ndjson"))
        } catch {
            return .failed(String(localized: "Cannot start receiving the reply"))
        }
        let sub = subscription.streamId
        func take(_ data: Data) {
            pending.append(data)
            while let newline = pending.firstIndex(of: 0x0A) {
                let line = String(decoding: pending[pending.startIndex..<newline], as: UTF8.self)
                pending.removeSubrange(pending.startIndex...newline)
                guard let row = MuseChatRow.parse(line) else { continue }
                if museVoiceEventsSeen.count < 40 { museVoiceEventsSeen.append(row.event) }
                if let reply = turn.accept(row) {
                    lastReply = Date()
                    onReply(reply)
                }
                if !turn.heard.isEmpty, turn.heard != heardShown {
                    heardShown = turn.heard
                    onHeard(turn.heard)
                }
            }
        }
        streamHandlers[sub] = { frame in
            switch frame.payload {
            case .response(let resp):
                if !(200..<300).contains(resp.status) { subscribed = false }
                take(resp.body)
                if resp.endBody { subscribed = false }
            case .bodyChunk(let chunk):
                take(chunk.data)
                if chunk.endBody { subscribed = false }
            case .reset:
                subscribed = false
            case .request, nil:
                break
            }
        }
        defer {
            streamHandlers.removeValue(forKey: sub)
            if let frames = try? transport.encryptReset(streamId: sub, reason: "turn over") {
                Task { for f in frames { try? await ws.send(.data(f)) } }
            }
        }
        do {
            for f in subscription.frames { try await ws.send(.data(f)) }
        } catch {
            return .failed(String(localized: "Cannot start receiving the reply"))
        }

        // The note, answered with its message id.
        let note: (streamId: Int64, frames: [Data])
        do {
            note = try transport.encryptHttpRequest(method: "POST", path: "/chat/stream", body: body,
                                                    headers: headers(accept: "application/json"))
        } catch {
            return .failed(String(localized: "Cannot send your voice"))
        }
        PilotPerformance.timeline.emitEvent("Voice request ready")
        let (status, ackBody) = await exchange(note, over: ws, timeout: 20)
        guard (200..<300).contains(status), let ack = MuseChatAck.parse(ackBody) else {
            return .failed(status == 0 ? String(localized: "No answer from AUREA") : String(localized: "AUREA did not accept it (\(Int(status)))"))
        }
        PilotPerformance.timeline.emitEvent("Voice acknowledged")
        let early = turn.acknowledged(ack)
        // What AUREA heard may have come before the acknowledgement, with or before an early reply.
        if !turn.heard.isEmpty, turn.heard != heardShown {
            heardShown = turn.heard
            onHeard(turn.heard)
        }
        for reply in early {
            lastReply = Date()
            onReply(reply)
        }

        // Replies, until AUREA has been quiet for a while after its last one.
        let began = Date()
        while !Task.isCancelled, subscribed {
            try? await Task.sleep(for: .milliseconds(200))
            if let lastReply {
                if Date().timeIntervalSince(lastReply) >= Self.settleAfterReply { break }
            } else if Date().timeIntervalSince(began) >= Self.replyTimeout {
                break
            }
        }
        return turn.replies.isEmpty ? .noReply : .replied(count: turn.replies.count)
    }
}
#endif
