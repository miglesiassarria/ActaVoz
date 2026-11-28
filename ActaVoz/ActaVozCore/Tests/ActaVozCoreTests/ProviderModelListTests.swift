import XCTest
@testable import ActaVozCore

private final class ListTransport: HTTPTransport, @unchecked Sendable {
    var requests: [URLRequest] = []
    var body: Any = ["data": [["id": "modelo-b"], ["id": "modelo-a"]]]
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        requests.append(request)
        let data = try JSONSerialization.data(withJSONObject: body)
        return (data, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    }
}

final class ProviderModelListTests: XCTestCase {
    func testOpenAIListUsesModelsEndpoint() async throws {
        let transport = ListTransport()
        let client = ProviderHTTPClient(
            connection: ProviderConnection(name: "OpenAI", kind: .openAI, defaultModel: ""),
            secret: "sk-test",
            transport: transport
        )
        let models = try await client.listModels()
        XCTAssertEqual(models, ["modelo-a", "modelo-b"])
        XCTAssertEqual(transport.requests.first?.url?.path, "/v1/models")
        XCTAssertEqual(transport.requests.first?.value(forHTTPHeaderField: "Authorization"), "Bearer sk-test")
    }

    func testOllamaListUsesTags() async throws {
        let transport = ListTransport()
        transport.body = ["models": [["name": "qwen3:8b"], ["name": "llama3:8b"]]]
        let client = ProviderHTTPClient(
            connection: ProviderConnection(name: "Ollama", kind: .ollama, defaultModel: ""),
            secret: nil,
            transport: transport
        )
        let models = try await client.listModels()
        XCTAssertEqual(models, ["llama3:8b", "qwen3:8b"])
        XCTAssertEqual(transport.requests.first?.url?.path, "/api/tags")
    }

    func testClaudeListUsesModelsEndpointAndHeaders() async throws {
        let transport = ListTransport()
        let client = ProviderHTTPClient(
            connection: ProviderConnection(name: "Claude", kind: .claude, defaultModel: ""),
            secret: "claude-key",
            transport: transport
        )
        _ = try await client.listModels()
        XCTAssertEqual(transport.requests.first?.url?.path, "/v1/models")
        XCTAssertEqual(transport.requests.first?.value(forHTTPHeaderField: "x-api-key"), "claude-key")
        XCTAssertEqual(transport.requests.first?.value(forHTTPHeaderField: "anthropic-version"), "2023-06-01")
    }

    func testOpenCodeBaseURL() {
        XCTAssertEqual(ProviderKind.openCodeGo.defaultBaseURL, "https://opencode.ai/zen/go/v1")
    }

    func testOllamaDefaultURL() {
        XCTAssertEqual(ProviderKind.ollama.defaultBaseURL, "http://127.0.0.1:11434")
    }
}
