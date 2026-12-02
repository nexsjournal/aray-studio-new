import Foundation

/// One saved OpenAI-compatible endpoint. Chat and media settings both reuse
/// the catalog, while their keys live in separate keychain accounts.
struct APIProviderProfile: Codable, Identifiable, Equatable, Sendable {
    var id: String
    var name: String
    var baseURL: String
    var model: String
    var isBuiltIn = false
}

enum APIProviderCatalog {
    static let builtIns: [APIProviderProfile] = [
        APIProviderProfile(id: "mimo", name: "小米 MiMo",
                           baseURL: "https://api.xiaomimimo.com/v1", model: "", isBuiltIn: true),
        APIProviderProfile(id: "qwen", name: "通义千问",
                           baseURL: "https://dashscope.aliyuncs.com/compatible-mode/v1", model: "", isBuiltIn: true),
        APIProviderProfile(id: "kimi", name: "Kimi（月之暗面）",
                           baseURL: "https://api.moonshot.cn/v1", model: "", isBuiltIn: true),
        APIProviderProfile(id: "deepseek", name: "DeepSeek",
                           baseURL: "https://api.deepseek.com", model: "deepseek-v4-flash", isBuiltIn: true),
        APIProviderProfile(id: "doubao", name: "豆包",
                           baseURL: "https://ark.cn-beijing.volces.com/api/v3", model: "", isBuiltIn: true),
        APIProviderProfile(id: "hunyuan", name: "元宝 · 混元",
                           baseURL: "https://api.hunyuan.cloud.tencent.com/v1", model: "", isBuiltIn: true),
        APIProviderProfile(id: "minimax", name: "MiniMax",
                           baseURL: "https://api.minimax.io/v1", model: "", isBuiltIn: true),
        APIProviderProfile(id: "step", name: "Step 阶跃星辰",
                           baseURL: "https://api.stepfun.com/v1", model: "", isBuiltIn: true),
        APIProviderProfile(id: "glm", name: "GLM 智谱",
                           baseURL: "https://open.bigmodel.cn/api/paas/v4", model: "", isBuiltIn: true),
        APIProviderProfile(id: "openai", name: "OpenAI",
                           baseURL: "https://api.openai.com/v1", model: "gpt-4.1", isBuiltIn: true),
        APIProviderProfile(id: "openrouter", name: "OpenRouter",
                           baseURL: "https://openrouter.ai/api/v1", model: "", isBuiltIn: true),
    ]

    static func matchingURL(_ value: String) -> APIProviderProfile? {
        let url = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !url.isEmpty else { return nil }
        return builtIns.first { profile in
            url == profile.baseURL || url.hasPrefix(profile.baseURL + "/")
        }
    }
}

/// Configuration for a generation endpoint. It is intentionally separate
/// from the chat profile: a video editor may chat with one vendor and render
/// images or clips with another.
struct APIMediaModelConfig: Codable, Equatable, Sendable {
    var providerName = ""
    var baseURL = ""
    var model = ""

    var isEmpty: Bool {
        baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var summary: String {
        guard !isEmpty else { return appLocalized("未配置") }
        let vendor = providerName.isEmpty ? appLocalized("自定义") : providerName
        return "\(vendor) · \(model)"
    }
}

enum APIMediaRole: String, Sendable {
    case image, video

    var keychainAccount: String { "media.\(rawValue).key" }
    var defaultsKey: String { "media.\(rawValue).config" }
}
