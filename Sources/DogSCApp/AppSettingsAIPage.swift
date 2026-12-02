import AppKit
import SwiftUI

/// Settings → AI: which AI the editor talks to, its model and effort, and
/// the connection state of every provider. Everything reads and writes
/// `AgentChatModel.shared`, the same state the AI panel uses.
struct AppSettingsAIPage: View {
    @ObservedObject private var chat = AgentChatModel.shared
    @ObservedObject private var integrations = AgentIntegrations.shared
    @State private var showsAPIKeySheet = false
    @State private var apiSheetStartsAdding = false
    @State private var showsImageModelSheet = false
    @State private var showsVideoModelSheet = false
    @State private var copiedInstructions = false

    private static let cliProviders: [AgentChatModel.Provider] = [.codex, .claude, .gemini]
    private static let cardHeight: CGFloat = 116

    var body: some View {
        SettingsPageHeader(title: "AI", lead: "AI 剪辑、字幕和动效用哪一家")
        SettingsGroup {
            SettingsRow("默认 AI", detail: "对话里也可以随时切换", last: true) {
                SettingsMenu(defaultAITitle) {
                    ForEach(AgentChatModel.Provider.allCases) { candidate in
                        Button {
                            if chat.provider == nil { chat.connect(candidate) } else { chat.switchProvider(to: candidate) }
                        } label: {
                            if chat.provider == candidate {
                                Label(candidate.title, systemImage: "checkmark")
                            } else {
                                Text(candidate.title)
                            }
                        }
                        .disabled(!isSelectable(candidate))
                    }
                }
                .disabled(chat.isRunning)
                .accessibilityLabel(appLocalized("默认 AI"))
            }
            .padding(.bottom, -6)
            if chat.provider != nil {
                SettingsRow("模型", last: true) { modelMenu }
                if !efforts.isEmpty {
                    SettingsRow("思考强度", detail: "越高越慢、越仔细", last: true) {
                        AppSegmentedChoice(
                            options: efforts,
                            selection: Binding(
                                get: { currentEffort },
                                set: { chat.setCLIEffort($0) }
                            ),
                            label: { AgentChatModel.effortName($0) },
                            optionMinWidth: 52
                        )
                    }
                }
                Rectangle()
                    .fill(EditorTheme.chrome(0.075))
                    .frame(height: 1)
            }
        }
        SettingsGroup("连接") {
            VStack(spacing: 8) {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 8, alignment: .top), count: 3),
                    spacing: 8
                ) {
                    ForEach(Self.cliProviders) { candidate in
                        connectionCard(candidate)
                    }
                }
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 8, alignment: .top), count: 3),
                    spacing: 8
                ) {
                    ForEach(chat.configuredAPIProviders) { provider in
                        apiProviderCard(provider)
                    }
                    addAPIProviderCard
                }
            }
            .padding(.vertical, 8)
        }
        SettingsGroup("媒体生成") {
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 8, alignment: .top), count: 3),
                spacing: 8
            ) {
                mediaModelCard(role: .image, title: "生图模型",
                               config: chat.imageModelConfig, showsSheet: $showsImageModelSheet)
                mediaModelCard(role: .video, title: "生视频模型",
                               config: chat.videoModelConfig, showsSheet: $showsVideoModelSheet)
            }
            .padding(.vertical, 8)
        }
        SettingsGroup("在其他 AI 工具中使用 ARay Studio") {
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 8, alignment: .top), count: 3),
                spacing: 8
            ) {
                ForEach([AgentIntegrations.Target.codex, .claude, .gemini, .kimi, .opencode, .deepseek]) { target in
                    integrationCard(target)
                }
                copyInstructionsCard
            }
            .padding(.vertical, 8)
        }
        .onAppear {
            integrations.refresh()
            for candidate in Self.cliProviders
            where chat.isAvailable(candidate) && chat.account(for: candidate) == .unknown {
                chat.refreshAccount(candidate)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            for candidate in Self.cliProviders where chat.account(for: candidate) == .signingIn {
                chat.refreshAccount(candidate)
            }
        }
        .sheet(isPresented: $showsAPIKeySheet) {
            SettingsAPIKeySheet(chat: chat, startsAdding: apiSheetStartsAdding)
        }
        .sheet(isPresented: $showsImageModelSheet) {
            SettingsMediaModelSheet(chat: chat, role: .image)
        }
        .sheet(isPresented: $showsVideoModelSheet) {
            SettingsMediaModelSheet(chat: chat, role: .video)
        }
    }

    private func isSelectable(_ candidate: AgentChatModel.Provider) -> Bool {
        candidate == .api ? chat.hasStoredKey : chat.isAvailable(candidate)
    }

    private var defaultAITitle: String {
        if chat.provider == .api {
            return chat.apiProvider(id: chat.apiProviderID)?.name ?? appLocalized("第三方服务商")
        }
        return chat.provider?.title ?? appLocalized("未选择")
    }

    // MARK: Model

    @ViewBuilder
    private var modelMenu: some View {
        if chat.provider == .api {
            SettingsMenu(chat.apiModel.isEmpty ? appLocalized("模型") : chat.apiModel) {
                if chat.apiModels.isEmpty {
                    Button(appLocalized("读取模型列表")) { chat.loadAPIModels() }
                } else {
                    ForEach(chat.apiModels, id: \.self) { model in
                        Button(model) {
                            chat.apiModel = model
                            UserDefaults.standard.set(model, forKey: "agent.api.model")
                        }
                    }
                }
            }
            .onAppear { if chat.apiModels.isEmpty, chat.hasStoredKey { chat.loadAPIModels() } }
        } else {
            SettingsMenu(chat.selectedCLIModel.map { model in
                chat.effortLabel.isEmpty ? model.name : "\(model.name) · \(chat.effortLabel)"
            } ?? appLocalized("默认模型")) {
                ForEach(chat.cliModels) { model in
                    Button {
                        chat.selectCLIModel(model)
                    } label: {
                        if chat.selectedCLIModel?.slug == model.slug {
                            Label(model.name, systemImage: "checkmark")
                        } else {
                            Text(model.name)
                        }
                    }
                }
            }
            .disabled(chat.cliModels.isEmpty)
            .onAppear { if chat.provider == .codex, chat.codexModels.isEmpty { chat.loadCodexModels() } }
        }
    }

    private var efforts: [String] {
        guard chat.provider != .api else { return [] }
        return chat.selectedCLIModel?.efforts ?? []
    }

    private var currentEffort: String {
        let effort = chat.cliEffort
        return efforts.contains(effort) ? effort : (chat.selectedCLIModel?.defaultEffort ?? "")
    }

    // MARK: Connections

    private func connectionCard(_ candidate: AgentChatModel.Provider) -> some View {
        let installed = connectionInstalled(candidate)
        let account = connectionAccount(candidate)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(candidate.title)
                    .font(.appUI(size: 12.5, weight: .semibold))
                    .foregroundStyle(EditorTheme.primaryText)
                    .lineLimit(1)
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Circle().fill(connectionTint(installed: installed, account: account))
                        .frame(width: 5, height: 5)
                    Text(connectionStatus(installed: installed, account: account))
                        .font(.appUI(size: 10, weight: .medium))
                        .foregroundStyle(connectionTint(installed: installed, account: account))
                        .lineLimit(1)
                }
            }
            Text(connectionDetail(installed: installed, account: account)
                ?? appLocalized("未检测到命令行工具"))
                .font(.appUI(size: 10))
                .foregroundStyle(EditorTheme.tertiaryText)
                .lineLimit(2, reservesSpace: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 0)
            if installed, account == .signedOut || account == .signingIn {
                Button(appLocalized(account == .signedOut ? "登录" : "已登录")) {
                    if candidate == .gemini {
                        NSWorkspace.shared.open(URL(fileURLWithPath: "/Applications/Antigravity.app"))
                    } else if account == .signedOut {
                        chat.signIn(candidate)
                    } else {
                        chat.refreshAccount(candidate)
                    }
                }
                .buttonStyle(.appSheet)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: Self.cardHeight, maxHeight: Self.cardHeight,
               alignment: .topLeading)
        .background(EditorTheme.chrome(0.035), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(EditorTheme.chrome(0.09), lineWidth: 1)
        }
    }

    private func apiProviderCard(_ provider: APIProviderProfile) -> some View {
        let active = provider.id == chat.apiProviderID
        return VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(provider.name)
                    .font(.appUI(size: 12.5, weight: .semibold))
                    .foregroundStyle(EditorTheme.primaryText)
                    .lineLimit(1)
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Circle().fill(EditorTheme.success)
                        .frame(width: 5, height: 5)
                    Text(appLocalized(active ? "使用中" : "已保存"))
                        .font(.appUI(size: 10, weight: .medium))
                        .foregroundStyle(EditorTheme.success)
                        .lineLimit(1)
                }
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(provider.model.isEmpty ? appLocalized("模型未选") : provider.model)
                    .font(.appUI(size: 10))
                    .foregroundStyle(EditorTheme.tertiaryText)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(provider.baseURL)
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(EditorTheme.tertiaryText.opacity(0.8))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Spacer(minLength: 0)
            Button(appLocalized("设置")) {
                chat.selectAPIProvider(id: provider.id)
                apiSheetStartsAdding = false
                showsAPIKeySheet = true
            }
            .buttonStyle(.appSheet)
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: Self.cardHeight, maxHeight: Self.cardHeight,
               alignment: .topLeading)
        .background(EditorTheme.chrome(active ? 0.07 : 0.035),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(active ? EditorTheme.accent.opacity(0.6) : EditorTheme.chrome(0.09), lineWidth: 1)
        }
    }

    private var addAPIProviderCard: some View {
        Button {
            apiSheetStartsAdding = true
            showsAPIKeySheet = true
        } label: {
            VStack(spacing: 8) {
                AppLineIcon(kind: .plus, size: 18)
                    .foregroundStyle(EditorTheme.secondaryText)
                Text(appLocalized("添加"))
                    .font(.appUI(size: 11.5, weight: .medium))
                    .foregroundStyle(EditorTheme.secondaryText)
            }
            .frame(maxWidth: .infinity, minHeight: Self.cardHeight, maxHeight: Self.cardHeight)
            .background(EditorTheme.chrome(0.02), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(EditorTheme.chrome(0.12),
                                  style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
        }
        .buttonStyle(.plain)
        .appButtonKeyboardFocus(in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func mediaModelCard(
        role: APIMediaRole,
        title: String,
        config: APIMediaModelConfig,
        showsSheet: Binding<Bool>
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(appLocalized(title))
                    .font(.appUI(size: 12.5, weight: .semibold))
                    .foregroundStyle(EditorTheme.primaryText)
                    .lineLimit(1)
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Circle().fill(config.isEmpty ? EditorTheme.tertiaryText : EditorTheme.success)
                        .frame(width: 5, height: 5)
                    Text(appLocalized(config.isEmpty ? "未配置" : "已配置"))
                        .font(.appUI(size: 10, weight: .medium))
                        .foregroundStyle(config.isEmpty ? EditorTheme.tertiaryText : EditorTheme.success)
                        .lineLimit(1)
                }
            }
            Text(config.isEmpty ? appLocalized("尚未配置接口") : config.summary)
                .font(.appUI(size: 10))
                .foregroundStyle(EditorTheme.tertiaryText)
                .lineLimit(2, reservesSpace: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 0)
            Button(appLocalized("配置…")) { showsSheet.wrappedValue = true }
                .buttonStyle(.appSheet)
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: Self.cardHeight, maxHeight: Self.cardHeight,
               alignment: .topLeading)
        .background(EditorTheme.chrome(0.035), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(EditorTheme.chrome(0.09), lineWidth: 1)
        }
    }

    private func connectionStatus(installed: Bool, account: AgentChatModel.CodexAccount) -> String {
        guard installed else { return appLocalized("未安装") }
        return switch account {
        case .signedIn: appLocalized("已连接")
        case .signedOut: appLocalized("未登录")
        case .signingIn: appLocalized("登录中")
        case .checking, .unknown: appLocalized("检查中")
        }
    }

    private func connectionInstalled(_ candidate: AgentChatModel.Provider) -> Bool {
        if candidate == .gemini {
            return FileManager.default.fileExists(atPath: "/Applications/Antigravity.app")
                || FileManager.default.fileExists(
                    atPath: FileManager.default.homeDirectoryForCurrentUser
                        .appendingPathComponent(".gemini/antigravity").path
                )
        }
        return chat.isAvailable(candidate)
    }

    private func connectionAccount(_ candidate: AgentChatModel.Provider) -> AgentChatModel.CodexAccount {
        guard candidate == .gemini else { return chat.account(for: candidate) }
        guard connectionInstalled(candidate) else { return .unknown }
        let state = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".gemini/antigravity/antigravity_state.pbtxt")
        guard let text = try? String(contentsOf: state, encoding: .utf8) else {
            return .signedOut
        }
        return text.contains("POST_ONBOARDING_STEP_TYPE_USAGE_MODE") ? .signedIn : .signedOut
    }

    private func connectionTint(installed: Bool, account: AgentChatModel.CodexAccount) -> Color {
        guard installed else { return EditorTheme.tertiaryText }
        switch account {
        case .signedIn: return EditorTheme.success
        case .signedOut: return EditorTheme.destructiveText
        case .signingIn, .checking, .unknown: return EditorTheme.secondaryText
        }
    }

    // MARK: Other AIs

    private func integrationCard(_ target: AgentIntegrations.Target) -> some View {
        let state = integrations.state(target)
        let detail: String? = switch state {
        case .notInstalled: nil
        case .disconnected: "连接后，在它里面就能直接编辑打开的项目"
        case .outdated: "连接信息过期了，点“更新”"
        case .connected: target.skillFolder == nil ? "已添加 ARay Studio 工具，使用说明随工具一起提供" : "已添加 ARay Studio 工具和技能"
        case .working: "正在处理…"
        case .failed(let message): message
        }
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(target.title)
                    .font(.appUI(size: 12.5, weight: .semibold))
                    .foregroundStyle(EditorTheme.primaryText)
                    .lineLimit(1)
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Circle().fill(integrationTint(state))
                        .frame(width: 5, height: 5)
                    Text(integrationStatus(state))
                        .font(.appUI(size: 10, weight: .medium))
                        .foregroundStyle(integrationTint(state))
                        .lineLimit(1)
                }
            }
            Text(detail ?? appLocalized("未安装"))
                .font(.appUI(size: 10))
                .foregroundStyle(EditorTheme.tertiaryText)
                .lineLimit(2, reservesSpace: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 0)
            switch state {
            case .disconnected, .failed:
                Button(appLocalized("连接")) { integrations.connect(target) }
                    .buttonStyle(.appSheet)
            case .outdated:
                Button(appLocalized("更新")) { integrations.connect(target) }
                    .buttonStyle(.appSheet)
            case .connected:
                Button(appLocalized("移除")) { integrations.disconnect(target) }
                    .buttonStyle(.appSheetGhost)
            case .working:
                ProgressView().controlSize(.small)
            case .notInstalled:
                EmptyView()
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: Self.cardHeight, maxHeight: Self.cardHeight,
               alignment: .topLeading)
        .background(EditorTheme.chrome(0.035), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(EditorTheme.chrome(0.09), lineWidth: 1)
        }
        .help(appLocalized("在它自己的用户配置里添加名为 dogsc 的 MCP 服务器，并安装 dogsc-editor 技能；使用时 ARay Studio 需要保持打开。"))
    }

    private func integrationStatus(_ state: AgentIntegrations.State) -> String {
        switch state {
        case .notInstalled: appLocalized("未安装")
        case .disconnected: appLocalized("未连接")
        case .outdated: appLocalized("需更新")
        case .connected: appLocalized("已连接")
        case .working: appLocalized("处理中")
        case .failed: appLocalized("连接失败")
        }
    }

    private func integrationTint(_ state: AgentIntegrations.State) -> Color {
        switch state {
        case .connected: EditorTheme.success
        case .outdated, .failed: EditorTheme.destructiveText
        case .working: EditorTheme.secondaryText
        case .notInstalled, .disconnected: EditorTheme.tertiaryText
        }
    }

    private var copyInstructionsCard: some View {
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(AgentChatModel.installInstructions, forType: .string)
            copiedInstructions = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { copiedInstructions = false }
        } label: {
            VStack(spacing: 8) {
                AppLineIcon(kind: .list, size: 18)
                    .foregroundStyle(EditorTheme.secondaryText)
                Text(appLocalized(copiedInstructions ? "已复制" : "复制说明"))
                    .font(.appUI(size: 11.5, weight: .medium))
                    .foregroundStyle(EditorTheme.secondaryText)
            }
            .frame(maxWidth: .infinity, minHeight: Self.cardHeight, maxHeight: Self.cardHeight)
            .background(EditorTheme.chrome(0.02), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(EditorTheme.chrome(0.12),
                                  style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
        }
        .buttonStyle(.plain)
        .appButtonKeyboardFocus(in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func connectionDetail(installed: Bool, account: AgentChatModel.CodexAccount) -> String? {
        guard installed else { return nil }
        switch account {
        case .signedIn: return "已登录"
        case .signedOut: return "在终端或浏览器中登录后即可使用"
        case .signingIn: return "完成登录后点“已登录”"
        case .checking, .unknown: return "检查中…"
        }
    }
}

/// A separate generation endpoint, kept apart from the chat provider.
private struct SettingsMediaModelSheet: View {
    @ObservedObject var chat: AgentChatModel
    let role: APIMediaRole

    @Environment(\.dismiss) private var dismiss
    @State private var providerName: String
    @State private var baseURL: String
    @State private var model: String
    @State private var apiKey = ""

    init(chat: AgentChatModel, role: APIMediaRole) {
        self.chat = chat
        self.role = role
        let config = chat.mediaConfig(role)
        _providerName = State(initialValue: config.providerName)
        _baseURL = State(initialValue: config.baseURL)
        _model = State(initialValue: config.model)
    }

    private var title: String {
        role == .image ? appLocalized("生图模型") : appLocalized("生视频模型")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(title).font(.appUI(size: 17, weight: .semibold))
                Spacer()
                Button { dismiss() } label: { AppLineIcon(kind: .close, size: 16) }
                    .buttonStyle(.editorDismissIcon(size: 28))
                    .accessibilityLabel(appLocalized("关闭"))
            }
            Text("单独保存一个生成接口。当前先保存配置，生成入口尚未接入。")
                .font(.appUI(size: 12.5))
                .foregroundStyle(EditorTheme.tertiaryText)
                .padding(.bottom, 8)
            SettingsRow("服务商", detail: "选择后自动填地址，模型可手改") {
                SettingsMenu(providerName.isEmpty ? appLocalized("自定义") : providerName) {
                    ForEach(APIProviderCatalog.builtIns) { provider in
                        Button(provider.name) {
                            providerName = provider.name
                            baseURL = provider.baseURL
                        }
                    }
                    Divider()
                    Button(appLocalized("自定义")) {
                        providerName = appLocalized("自定义")
                    }
                }
            }
            SettingsRow("名称") {
                textField(appLocalized("厂商名称"), text: $providerName, width: 260)
            }
            SettingsRow("地址") {
                textField("https://api.example.com/v1", text: $baseURL, width: 260)
            }
            SettingsRow("Key") {
                SecureField(chat.hasMediaKey(role) ? appLocalized("已保存") : "sk-…", text: $apiKey)
                    .textFieldStyle(.plain).font(.appUI(size: 13))
                    .padding(.horizontal, 10).frame(width: 260, height: 30)
                    .background(EditorTheme.chrome(0.045), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            SettingsRow("模型", detail: "填接口的模型 ID", last: true) {
                textField("model-id", text: $model, width: 220)
            }
            HStack(spacing: 10) {
                if chat.hasMediaKey(role) {
                    Button(appLocalized("删除 Key")) { chat.forgetMediaKey(role) }
                        .buttonStyle(.appSheetGhost)
                }
                Spacer()
                Button(appLocalized("取消")) { dismiss() }
                    .buttonStyle(.appSheet(.ghost, large: true))
                Button(appLocalized("保存")) {
                    chat.saveMediaConfig(
                        role,
                        providerName: providerName,
                        baseURL: baseURL,
                        model: model,
                        key: apiKey
                    )
                    dismiss()
                }
                .buttonStyle(.appSheet(.primary, large: true))
                .keyboardShortcut(.defaultAction)
                .disabled(baseURL.trimmingCharacters(in: .whitespaces).isEmpty
                    || model.trimmingCharacters(in: .whitespaces).isEmpty
                    || (apiKey.isEmpty && !chat.hasMediaKey(role)))
            }
            .padding(.top, 16)
        }
        .padding(.horizontal, 22).padding(.vertical, 18)
        .frame(width: 500)
        .background(EditorTheme.panelSurface)
        .appControlFocusAppearance()
        .onExitCommand { dismiss() }
    }

    private func textField(_ placeholder: String, text: Binding<String>, width: CGFloat) -> some View {
        TextField(placeholder, text: text)
            .textFieldStyle(.plain).font(.appUI(size: 13))
            .padding(.horizontal, 10).frame(width: width, height: 30)
            .background(EditorTheme.chrome(0.045), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

/// The OpenAI-compatible endpoint: address, key (kept in the keychain),
/// model. The same fields the AI panel's setup used.
private struct SettingsAPIKeySheet: View {
    @ObservedObject var chat: AgentChatModel

    @Environment(\.dismiss) private var dismiss
    @State private var apiKey = ""
    @State private var providerName: String
    @State private var isEditingName = false
    @State private var isAddingProvider: Bool
    @State private var draftBaseURL = "https://api.openai.com/v1"
    @State private var draftModel = ""
    @FocusState private var nameFocused: Bool

    init(chat: AgentChatModel, startsAdding: Bool = false) {
        self.chat = chat
        _providerName = State(initialValue: startsAdding
            ? appLocalized("第三方服务商")
            : (chat.apiProvider(id: chat.apiProviderID)?.name ?? appLocalized("第三方服务商")))
        _isAddingProvider = State(initialValue: startsAdding)
    }

    private var dropdownTitle: String {
        guard !isAddingProvider,
              let provider = chat.apiProvider(id: chat.apiProviderID)
        else { return appLocalized("自定义") }
        return provider.name
    }

    private var dropdownIsPlaceholder: Bool {
        isAddingProvider || chat.apiProvider(id: chat.apiProviderID) == nil
    }

    private var baseURLBinding: Binding<String> {
        isAddingProvider ? $draftBaseURL : $chat.apiBaseURL
    }

    private var modelBinding: Binding<String> {
        isAddingProvider ? $draftModel : $chat.apiModel
    }

    private var canSave: Bool {
        !apiKey.isEmpty || (!isAddingProvider && chat.hasStoredKey)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Group {
                    if isEditingName {
                        TextField(appLocalized("第三方服务商"), text: $providerName)
                            .textFieldStyle(.plain)
                            .font(.appUI(size: 17, weight: .semibold))
                            .focused($nameFocused)
                            .onSubmit { nameFocused = false }
                            .padding(.horizontal, 12)
                            .frame(width: 280, height: 36)
                            .background(EditorTheme.chrome(0.045),
                                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(EditorTheme.chrome(0.18), lineWidth: 1)
                            }
                            .accessibilityLabel(appLocalized("第三方服务商"))
                    } else {
                        Text(providerName.isEmpty ? appLocalized("第三方服务商") : providerName)
                            .font(.appUI(size: 17, weight: .semibold))
                            .foregroundStyle(EditorTheme.primaryText)
                            .lineLimit(1)
                            .onTapGesture {
                                isEditingName = true
                                DispatchQueue.main.async { nameFocused = true }
                            }
                            .help(appLocalized("点击修改名称"))
                    }
                }
                Spacer(minLength: 8)
                Button { dismiss() } label: { AppLineIcon(kind: .close, size: 16) }
                    .buttonStyle(.editorDismissIcon(size: 28))
                    .accessibilityLabel(appLocalized("关闭"))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text("第三方服务商使用 OpenAI 兼容接口。Key 只保存在本机钥匙串里。")
                .font(.appUI(size: 12.5))
                .foregroundStyle(EditorTheme.tertiaryText)
                .padding(.bottom, 8)
            SettingsRow("服务商", detail: "每个厂商独立保存地址、模型和 Key") {
                SettingsMenu(
                    dropdownTitle,
                    titleColor: dropdownIsPlaceholder ? EditorTheme.tertiaryText : nil
                ) {
                    ForEach(chat.apiProviders) { provider in
                        Button(provider.name) {
                            nameFocused = false
                            isAddingProvider = false
                            chat.selectAPIProvider(id: provider.id)
                            providerName = provider.name
                            apiKey = ""
                        }
                    }
                    Divider()
                    Button(appLocalized("添加自定义厂商…")) {
                        nameFocused = false
                        isAddingProvider = true
                        providerName = appLocalized("第三方服务商")
                        draftBaseURL = "https://api.openai.com/v1"
                        draftModel = ""
                        apiKey = ""
                    }
                }
            }
            SettingsRow("地址") {
                TextField("https://api.openai.com/v1", text: baseURLBinding)
                    .textFieldStyle(.plain).font(.appUI(size: 13))
                    .padding(.horizontal, 10).frame(width: 260, height: 30)
                    .background(EditorTheme.chrome(0.045), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            SettingsRow("Key") {
                SecureField(
                    isAddingProvider
                        ? "sk-…"
                        : (chat.hasStoredKey ? appLocalized("已保存") : "sk-…"),
                    text: $apiKey
                )
                    .textFieldStyle(.plain).font(.appUI(size: 13))
                    .padding(.horizontal, 10).frame(width: 260, height: 30)
                    .background(EditorTheme.chrome(0.045), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            SettingsRow("模型", last: true) {
                if isAddingProvider || chat.apiModels.isEmpty {
                    TextField("gpt-4.1", text: modelBinding)
                        .textFieldStyle(.plain).font(.appUI(size: 13))
                        .padding(.horizontal, 10).frame(width: 180, height: 30)
                        .background(EditorTheme.chrome(0.045), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                } else {
                    SettingsMenu(modelBinding.wrappedValue.isEmpty
                        ? appLocalized("模型") : modelBinding.wrappedValue) {
                        ForEach(chat.apiModels, id: \.self) { model in
                            Button(model) { modelBinding.wrappedValue = model }
                        }
                    }
                }
                if !isAddingProvider {
                    Button {
                        chat.loadAPIModels(apiKey: apiKey)
                    } label: {
                        if chat.apiModelsState == .checking { ProgressView().controlSize(.mini) } else { Text("读取列表") }
                    }
                    .buttonStyle(.appSheetGhost)
                    .disabled(apiKey.isEmpty && !chat.hasStoredKey)
                }
            }
            if !isAddingProvider,
               let provider = chat.apiProvider(id: chat.apiProviderID), !provider.isBuiltIn {
                SettingsRow("当前厂商", detail: "只删除这个自定义厂商，不影响内置项", last: true) {
                    Button(appLocalized("删除厂商"), role: .destructive) {
                        chat.removeAPIProvider(id: provider.id)
                        apiKey = ""
                    }
                    .buttonStyle(.appSheetGhost)
                }
            }
            HStack(spacing: 10) {
                if !isAddingProvider, chat.hasStoredKey {
                    Button(appLocalized("删除 Key")) { chat.forgetKey() }
                        .buttonStyle(.appSheetGhost)
                }
                Spacer()
                Button(appLocalized("取消")) { dismiss() }.buttonStyle(.appSheet(.ghost, large: true))
                Button(appLocalized("保存并连接")) {
                    if isAddingProvider {
                        chat.addCustomAPIProvider(name: providerName)
                        chat.apiBaseURL = draftBaseURL
                        chat.apiModel = draftModel
                    } else {
                        chat.renameAPIProvider(id: chat.apiProviderID, name: providerName)
                    }
                    chat.connect(.api, apiKey: apiKey)
                    apiKey = ""
                    dismiss()
                }
                .buttonStyle(.appSheet(.primary, large: true))
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
            }
            .padding(.top, 16)
        }
        .padding(.horizontal, 22).padding(.vertical, 18)
        .frame(width: 500)
        .background {
            EditorTheme.panelSurface
                .contentShape(Rectangle())
                .onTapGesture { nameFocused = false }
        }
        .appControlFocusAppearance()
        .onExitCommand { dismiss() }
        .onChange(of: apiKey) { _, key in
            if !isAddingProvider, key.count > 20 { chat.loadAPIModels(apiKey: key) }
        }
        .onChange(of: nameFocused) { _, focused in
            if !focused { isEditingName = false }
        }
    }

}

/// Settings → 快捷键: the editor's real shortcuts, read-only.
struct AppSettingsShortcutsPage: View {
    private struct Entry: Identifiable {
        let action: String
        let keys: [String]
        var id: String { action }
    }

    private let groups: [(String, [Entry])] = [
        ("播放", [
            Entry(action: "播放 / 暂停", keys: ["空格"]),
            Entry(action: "逐帧", keys: ["←", "→"]),
            Entry(action: "前后移动 5 帧", keys: ["⇧←", "⇧→"]),
        ]),
        ("剪辑", [
            Entry(action: "选择 / 切割工具", keys: ["A", "B"]),
            Entry(action: "在播放头切开", keys: ["S"]),
            Entry(action: "波纹删除前 / 后", keys: ["Q", "W"]),
            Entry(action: "删除选中项", keys: ["D", "Delete"]),
            Entry(action: "复制 / 粘贴效果片段", keys: ["⌘C", "⌘V"]),
            Entry(action: "粘贴属性", keys: ["⌘⇧V"]),
        ]),
        ("通用", [
            Entry(action: "让 AI 修改", keys: ["⌘K"]),
            Entry(action: "导出", keys: ["⌘E"]),
            Entry(action: "导出选中的主片段", keys: ["⌥X"]),
            Entry(action: "撤销 / 重做", keys: ["⌘Z", "⌘⇧Z"]),
            Entry(action: "显示 / 隐藏素材面板", keys: ["⌥⌘L"]),
            Entry(action: "导入录屏项目", keys: ["⌥⌘I"]),
            Entry(action: "快捷键速查", keys: ["⌘/"]),
            Entry(action: "设置", keys: ["⌘,"]),
        ]),
    ]

    var body: some View {
        SettingsPageHeader(title: "快捷键", lead: "编辑器里最常用的操作")
        ForEach(groups, id: \.0) { title, entries in
            SettingsGroup(title) {
                ForEach(entries) { entry in
                    SettingsRow(entry.action, last: entry.id == entries.last?.id) {
                        HStack(spacing: 4) {
                            ForEach(entry.keys, id: \.self) { SettingsKeyCap(key: $0) }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(entry.keys.map(appLocalized).joined(separator: " "))
                    }
                }
            }
        }
    }
}
