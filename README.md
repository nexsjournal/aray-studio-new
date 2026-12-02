<p align="center">
  <img src="Resources/AppIconMaster.png" width="128" alt="ARay Studio">
</p>

<h1 align="center">ARay Studio</h1>

<p align="center">
  <b>屏幕讲清楚，镜头也好看。</b><br>
  macOS 原生的录屏、人像美化与轻量剪辑工作台。
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-111111?style=flat-square" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Apple%20Silicon-arm64-111111?style=flat-square" alt="Apple Silicon">
  <img src="https://img.shields.io/badge/简体中文%20%7C%20English-111111?style=flat-square" alt="简体中文 | English">
  <img src="https://img.shields.io/badge/license-MIT-5aaeff?style=flat-square" alt="MIT License">
</p>

<p align="center">
  <a href="https://github.com/nexsjournal/aray-studio-new/releases">Releases</a>
  &nbsp;·&nbsp;
  <a href="#从源码构建">从源码构建</a>
  &nbsp;·&nbsp;
  <a href="https://github.com/nexsjournal/aray-studio-new/issues">反馈问题</a>
</p>

<p align="center">
  <img src="docs/images/editor.png" alt="ARay Studio 编辑器：画面预览、摄像头设置与多轨时间线">
</p>

ARay Studio 把「录屏」和「出镜」放进同一个工作台。它保留了完整的屏幕录制、多轨剪辑和导出能力，同时把摄像头画面做成了可实时调整的一层：不用绿幕，也不用先录完再进后期，人物背景、肤色和构图在录制时就能确定下来。

## 这一版的重点

- **实时背景替换**：用系统 Vision 在本地完成人像分割，可切换模糊、纯色、本地图片，或直接使用内置工作室背景。
- **六套内置场景**：意式风、原木风、海浪风、侘寂风、赛博风、新中式风。默认从意式风开始，原木风紧随其后。
- **自动色调匹配**：选择内置背景后，会自动开启色彩调整并套用对应的肤色方案；也可以在色温、色相、亮度、暗部、曝光和饱和度上继续微调，一键重置。
- **美颜与瘦脸**：磨皮、美白之外，新增下半脸几何收缩的瘦脸滑杆；人脸跟踪和遮罩做了时间平滑，减少边缘跳动和画面闪烁。
- **多种人物布局**：默认悬浮形状、并列 1/2、屏幕 2/3 + 人物 1/3、右下 1/5 圆角卡片；实时悬浮窗和录制后的初始构图会保持一致。
- **正确的合成层级**：摄像头画面位于屏幕之上、视觉特效之下，时间线里的动画、贴纸和叠加视频不会再被摄像头层盖住。

<p align="center">
  <img src="docs/images/motion.png" alt="ARay Studio 运镜：缩放焦点、曲线与时间线片段">
</p>

## 从录制到成片

<table>
  <tr>
    <td width="50%" valign="top">
      <b>录制</b><br>
      显示器、窗口、区域，或通过数据线连接 iPhone／iPad。可同时采集摄像头、麦克风与系统声音。
    </td>
    <td width="50%" valign="top">
      <b>出镜画面</b><br>
      人像抠像、背景替换、磨皮美白、瘦脸、色温与曝光调整；支持镜像和多种悬浮布局。
    </td>
  </tr>
  <tr>
    <td valign="top">
      <b>剪辑</b><br>
      分割、裁剪、重排、变速和恢复片段；缩略图与波形切换，边界自动吸附，标记点可快速找回口误和重点。
    </td>
    <td valign="top">
      <b>运镜与构图</b><br>
      光标跟随、手动缩放、屏幕 3D、倾斜透视与聚焦虚化；比例、裁切、圆角、阴影、背景和样机外框。
    </td>
  </tr>
  <tr>
    <td valign="top">
      <b>声音与字幕</b><br>
      系统声音、麦克风、音乐与音效分轨处理；双语字幕、字体与出场动画，支持 SRT 导入导出。
    </td>
    <td valign="top">
      <b>动效与素材</b><br>
      Rive 与 Motion 动效、贴纸、画中画视频和场景预设；素材箱引用原文件，修改参数即时生效。
    </td>
  </tr>
  <tr>
    <td valign="top">
      <b>导出</b><br>
      MP4 或 M4A；原始素材、1080p、1440p、4K；30／60 FPS。项目可继续打开编辑。
    </td>
    <td valign="top">
      <b>AI 与自动化</b><br>
      连接自己的 Codex 或 API Key 生成字幕、音乐和动效；也可通过 MCP 在 Claude Code、Codex 中编辑项目。
    </td>
  </tr>
</table>

## 录制前可以先做

1. 在摄像头设置里选一个背景，或导入自己的房间、海报、纯色画面。
2. 让内置背景自动匹配肤色；如果现场灯光不同，再微调色温、曝光和饱和度。
3. 打开美颜，按需要调整磨皮、美白和瘦脸。
4. 选择悬浮、并列或右下卡片布局，确认录制时的画面关系。
5. 开始录制；背景和色调会随摄像头画面实时生效，并在编辑和导出时保持一致。

## 小技巧

- 录制时按 <kbd>⌃</kbd><kbd>⌥</kbd><kbd>M</kbd> 留下剪辑标记，之后在时间线上找回口误或重点。
- 悬浮备忘录可以当提词器用，它不会被录进画面。
- 在时间线上用 <kbd>⌘</kbd><kbd>C</kbd>／<kbd>⌘</kbd><kbd>V</kbd> 复制效果片段，<kbd>⌘</kbd><kbd>⇧</kbd><kbd>V</kbd> 只粘贴属性。
- 完整快捷键见菜单栏「显示 → 快捷键速查」。

## 开始使用

1. 从 [Releases](https://github.com/nexsjournal/aray-studio-new/releases) 获取构建包，或按下方步骤从源码构建。
2. 按引导开启屏幕录制与辅助功能权限，麦克风和摄像头按需授权。
3. 界面语言在「设置 → 通用」中切换，即时生效。

> [!NOTE]
> 当前开发版使用 Apple Development 签名，尚未经过 Apple 公证。首次打开如被拦截，请在「系统设置 → 隐私与安全性」中点「仍要打开」（[Apple 说明](https://support.apple.com/zh-cn/102445)）。请只从本仓库的 Releases 下载。

## 从源码构建

<details>
<summary>需要 Apple Silicon Mac、Xcode 26+ 和你自己的 Apple Development 证书</summary>

<br>

```bash
git clone https://github.com/nexsjournal/aray-studio-new.git
cd aray-studio-new

# 找到自己证书的 40 位 SHA-1 指纹
security find-identity -v -p codesigning

ARAY_SIGNING_IDENTITY="<SHA-1 指纹>" bash build-app.sh
```

- 脚本完成 Release 编译，组装图标、字体、本地化、背景素材与 Sparkle，并签名整个 App。产物默认安装到 `/Applications/ARay Studio.app`（无写权限时回退到 `~/Applications`），便于在“应用程序”、Spotlight 和 Launchpad 中直接搜索。单独 `swift build` 不会生成 `.app`。
- 开发版与正式版的偏好和系统权限相互独立，也不接收正式版更新。
- Xcode 不在 `/Applications` 时，用 `DEVELOPER_DIR` 指定位置。首次构建需要联网下载 Sparkle。

</details>

## 设计规范

- [设计规范](docs/design-system.md)：颜色、字体、间距、图标、组件、模块与交互规则。
- [Design Tokens 页面](docs/design-tokens.html)：可直接在浏览器打开的可视化参考，支持明暗主题切换。
- [Design Tokens JSON](docs/design-tokens.json)：机器可读的 token 源；修改 UI 时先查这里，新增 token 需同步三份文件。

## 许可与沿革

源代码采用 [MIT License](LICENSE)。随附字体遵循其自身许可，见 [字体说明](Resources/Fonts/README.md)。

ARay Studio 基于上游项目的 MIT 许可代码继续开发：录制、剪辑和时间线底座来自上游；人像背景、自动色调、美颜瘦脸、镜头布局与合成层级修复为 ARay Studio 新增。
