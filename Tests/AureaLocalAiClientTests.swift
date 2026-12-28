// Tests for AureaLocalAiClient (2026-12-27,
// preparing): only loopback / home-LAN endpoints,
// no credentials in the URL, secret-looking text
// never sent, and the wire format parses both
// probe shapes. Network itself is not exercised
// here; failure handling is covered through the
// pure validation + parse layer.
import Foundation

typealias LA = AureaLocalAiClient

func validBase(_ raw: String) -> String {
    if case .valid(let base) = LA.validate(raw) {
        return base
    }
    return "REJECTED:\(raw)"
}

func expectRejected(_ raw: String) {
    if case .rejected = LA.validate(raw) {
        expect(true)
    } else {
        expect(false, "should reject \(raw)")
    }
    expect(!LA.isConfigured(raw), raw)
}

// Empty means 未接続・準備中 (the default).
expectEqual(LA.validate(""), .notConfigured)
expectEqual(LA.validate("  "), .notConfigured)
expect(!LA.isConfigured(""))
expect(LA.statusText("").contains("未接続・準備中"))

// Loopback and home LAN are accepted and normalised.
expectEqual(validBase("http://127.0.0.1:11434"),
            "http://127.0.0.1:11434")
expectEqual(validBase("http://127.5.0.9:8080/"),
            "http://127.5.0.9:8080")
expectEqual(validBase("http://localhost:11434/v1"),
            "http://localhost:11434")
expectEqual(validBase("http://[::1]:11434/v1/"),
            "http://[::1]:11434")
expectEqual(validBase("http://10.0.0.5:11434"),
            "http://10.0.0.5:11434")
expectEqual(validBase("http://172.16.0.5"),
            "http://172.16.0.5")
expectEqual(validBase("http://172.31.255.1:1234"),
            "http://172.31.255.1:1234")
expectEqual(validBase("https://192.168.1.10:8443"),
            "https://192.168.1.10:8443")
expect(LA.statusText("http://192.168.1.10:11434")
    .contains("AUREA AIモデル"))

// External hosts are refused, including lookalikes.
for raw in [
    "http://8.8.8.8:11434",
    "https://example.com",
    "https://aureaswap.com",
    "http://172.32.0.1:11434",
    "http://172.15.0.1:11434",
    "http://192.169.1.1:11434",
    "http://169.254.1.1:11434",
    "http://100.64.0.1:11434",
    "http://0.0.0.0:11434",
    "http://my-pc.local:11434",
    "http://[fe80::1]:11434",
    "http://[fd00::1]:11434",
    "http://010.0.0.1:11434",
    "http://192.168.1.999:11434",
] {
    expectRejected(raw)
}

// Credentials, query, fragment, odd scheme/path.
for raw in [
    "http://user:pass@192.168.1.10:11434",
    "http://user@127.0.0.1:11434",
    "http://192.168.1.10:11434/?key=abc",
    "http://192.168.1.10:11434/#frag",
    "ftp://192.168.1.10",
    "192.168.1.10:11434",
    "http://192.168.1.10:11434/admin",
    "not a url",
] {
    expectRejected(raw)
}
expect(LA.statusText("https://example.com")
    .contains("使えません"))

// Secret-looking text is never sent, LAN or not.
expect(LA.looksSecret("password=hunter2secret"))
expect(LA.looksSecret("パスワードは abcdefgh です"))
expect(LA.looksSecret("sk-1234567890abcdefghij"))
expect(LA.looksSecret("カード 4111 1111 1111 1111"))
expect(!LA.looksSecret("今日の夕飯の献立を考えて"))
expect(!LA.looksSecret("この文章を要約して"))

// Probe shapes parse; ids stay internal.
expectEqual(
    LA.parseModelIds(Data(
        #"{"data":[{"id":"model-a"},{"id":"model-b"}]}"#
            .utf8)),
    ["model-a", "model-b"])
expectEqual(
    LA.parseModelIds(Data(
        #"{"models":[{"name":"local-model:latest"}]}"#
            .utf8)),
    ["local-model:latest"])
expectEqual(LA.parseModelIds(Data("{}".utf8)), [])
expectEqual(LA.parseModelIds(Data("not json".utf8)),
            [])

// Chat reply parses, blank is nil.
expectEqual(
    LA.parseChatReply(Data(
        #"{"choices":[{"message":{"role":"assistant","content":"こんにちは！"}}]}"#
            .utf8)),
    "こんにちは！")
expectEqual(
    LA.parseChatReply(Data(
        #"{"choices":[{"message":{"content":"line1\nline2"}}]}"#
            .utf8)),
    "line1\nline2")
expect(LA.parseChatReply(Data(
    #"{"choices":[{"message":{"content":""}}]}"#
        .utf8)) == nil)
expect(LA.parseChatReply(Data("{}".utf8)) == nil)

// Request body is a single turn: system + user only.
if let body = LA.chatRequestBody(
    model: "internal-id", userText: "要約して"),
   let root = (try? JSONSerialization.jsonObject(
       with: body)) as? [String: Any],
   let messages = root["messages"]
       as? [[String: Any]] {
    expectEqual(root["model"] as? String,
                "internal-id")
    expectEqual(messages.count, 2)
    expectEqual(messages[0]["role"] as? String,
                "system")
    expect((messages[0]["content"] as? String ?? "")
        .contains("AUREA（緑の龍）"))
    expectEqual(messages[1]["content"] as? String,
                "要約して")
    expectEqual(root["stream"] as? Bool, false)
} else {
    expect(false, "chat request body encodes")
}

// Public copy names only AUREA AIモデル.
for text in [LA.notConnectedText, LA.connectedText,
             LA.rejectedText, LA.failedText,
             LA.secretText] {
    expect(!text.contains("Ollama"), text)
    expect(!text.contains("LM Studio"), text)
    expect(!text.lowercased().contains("openai"),
           text)
}
expect(LA.connectedText.contains("クラウドへは送りません"))

finish("AureaLocalAiClientTests")
