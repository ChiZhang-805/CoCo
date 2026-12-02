# CoCo native iPhone flow

以 `../CoCo.xcodeproj` 的原生 SwiftUI App 为准；原生截图由同一工程在 iPhone 15 Plus 模拟器上生成。旧 HTML、CSS 和网页 PNG 不再作为预览或验收依据。

目标设备为 **iPhone 15 Plus / iOS 26.5.2**。工程最低 iOS 26，CI 使用 Xcode 26.6 与 iOS 26.5 模拟器。系统补丁、显示缩放、字号和玻璃合成仍需真机复核，不能保证与 26.5.2 逐像素一致。当前暂停 TestFlight、签名和 App 创建。

## 原生画框

以下均为源代码 `11ee69bd408324058ba98fb0b805183d9c0e7ca4` 在 [Actions 46907451536](https://github.com/ChiZhang-805/CoCo/actions/runs/46907451536) 中导出的原始 1290 × 2796 PNG，没有重新绘制或网页替代。主流程四张来自同一次 `testNativePagesAndRecovery`，串起同一条 Milk tea pickup 演示。

| 输入与真实键盘 | 聊天内任务进度 |
| --- | --- |
| ![16pt 输入与键盘](native/one-handed.png) | ![同一奶茶 Demo 任务卡](native/task-chat.png) |

| 左侧历史栏 | 右上角会话菜单 |
| --- | --- |
| ![历史与任务入口](native/sidebar.png) | ![原生会话菜单](native/chat-menu.png) |

补充画框：[附件入口](native/attachment-menu.png)、[系统文件选择器](native/file-picker.png)、[附件草稿](native/attachment-draft.png)、[原生文件预览](native/attachment-preview.png)、[历史搜索](native/history-search.png)、[浅色首页](native/ask-light.png)、[深色草稿](native/ask-dark.png)、[订单确认](native/order-review.png)。

侧栏补充：[置顶与日期分组](native/sidebar-history.png)、[深色侧栏](native/sidebar-dark.png)、[最大辅助字号侧栏](native/sidebar-large-text.png)。

恢复与辅助功能检查：[前台恢复](native/task-restored.png)、[拒绝麦克风](native/microphone-denied.png)、[最大辅助字号任务](native/dynamic-type.png)、[最大辅助字号订单](native/order-review-large.png)。辅助字号画框刻意使用系统最大档，不是默认字号。

19 张归档截图与该运行的 XCTest 附件逐字节一致；下载的 `coco-native-screenshots` 压缩包 SHA-256 为 `1bf6155f66bf551421dfa35ead4dbb5126f645a3bbf5fbf376306249c7032809`。

## 移动端参考与取舍

| 参考 | 已核对的交互 | CoCo 的采用方式 |
| --- | --- | --- |
| [ChatGPT 经典移动端](https://help.openai.com/en/articles/8142208-using-the-chatgpt-mobile-app-classic-experience)、[历史搜索](https://help.openai.com/en/articles/10056348-finding-your-chats-projects-and-files-in-chatgpt) | 侧栏历史与搜索、会话管理 | 聊天为主屏；侧栏管理历史，不占用底部输入空间 |
| [Claude 文件入口](https://support.claude.com/en/articles/8241126-upload-files-to-claude)、[移动语音](https://support.claude.com/en/articles/11101966-use-voice-mode) | 输入区旁的加号、附件与语音入口 | 加号、文本、听写、发送保持相邻；听写不会切换到另一套会话 |
| [Gemini iPhone 附件](https://support.google.com/gemini/answer/14903178?co=GENIE.Platform%3DiOS) | 底部文本框内添加文件、照片 | 使用系统选择器，发送前显示附件，可预览、移除 |

这不是三款 App 某一版本的像素复制。官方产品存在版本与账户差异，例如 [ChatGPT 新版](https://help.openai.com/en/articles/20001723-using-the-new-experience-in-the-chatgpt-mobile-app) 正在分批提供不同导航。CoCo 取其聊天、历史、输入的常见组织方式；任务卡和确认边界为自己的产品设计。

## 页面与操作

| 区域 | 行为 |
| --- | --- |
| 主聊天 | 用户气泡、CoCo 消息、任务卡使用同一消息流；没有底部三标签栏 |
| 输入框 | 默认 16pt 系统字体，1–4 行后内部滚动；加号在左，听写和圆形发送键在右；随真实键盘避让 |
| 左侧栏 | 点左上角或从屏幕左边缘右滑打开；搜索聊天标题、消息、草稿及附件名；Pinned / Today / Yesterday / Earlier；Tasks 筛选含任务的会话；设备与设置固定在底部 |
| 右上角 ⋯ | 原生下拉菜单：New Chat、Rename Chat、Pin/Unpin Chat、Delete Chat；删除需要确认，仍有运行中演示任务时不可删除 |
| 附件 | Photos、Choose File、Demo Receipt；系统 PhotosPicker / 文件选择器 / Quick Look；支持照片、PDF、纯文本，每条最多 4 个、每个最多 20MB |
| 任务卡 | 奶茶路线、当前阶段、用户确认／商户／机器人分别显示；Review order 打开原生确认 Sheet；详情展开同一任务 UUID |
| 设备 | 原创机器人图、真实的 No robot connected 状态；不模拟电量或飞行遥测 |

侧栏采用 SwiftUI 的 ScrollView、LazyVStack、TextField 与 Button；背景贴住屏幕左侧并延伸至上下边缘，文字和控制保留系统安全区。去掉浮卡圆角和白色列表分块，顶部为新建聊天与搜索，中部为可滚动历史，底部为设备与设置。当前会话使用局部圆角底色、较重字重和无障碍选中语义；任务状态留在会话标题下方。点击遮罩、关闭按钮、左滑或 VoiceOver Escape 可关闭。右上角菜单由点击 ⋯ 打开；系统从右上角下滑的控制中心手势保留。

**任务闭环。** 选择 Milk tea pickup，将同一条示例指令放入草稿，发送后生成 `processing → awaitingApproval → awaitingMerchant` 的明确模拟任务，或由用户取消。地点 Student Center → Library entrance，金额 CNY 18。用户确认只记录用户确认，商户和机器人仍 pending，不显示完成百分比。任务卡始终关联一个 UUID，前台恢复不会重新提交。

**当前能力。** 自由消息可保存并进入历史，但不接真实 AI 回复、文件分析、支付、下单、设备或后端。只有完整的示例指令启动奶茶演示，其他文本不会被误当成已执行的奶茶任务。附件复制到 App 私有目录，明确显示 On this iPhone / Files aren’t uploaded；Demo Receipt 是可实际预览的本地演示文本。更换会话、重启、拒绝麦克风均保留草稿。删除会话同时移除本地附件；取消任务必须明确操作。

## 组件与视觉规则

先参考 Apple [Landmarks Liquid Glass 示例](https://developer.apple.com/documentation/swiftui/landmarks-building-an-app-with-liquid-glass)，按组件核对 HIG。

| 组件 | 选择与依据 |
| --- | --- |
| 文字 | 输入与消息以 16pt 为常规基准，图标保持紧凑且保留 44pt 点击范围；`@ScaledMetric` 随系统 Dynamic Type 缩放；标题以 title2 / inline 为主。[Typography](https://developer.apple.com/design/human-interface-guidelines/typography) |
| 导航与侧栏 | NavigationStack、Toolbar、原生 Menu；侧栏有按钮和边缘手势，不让手势成为唯一入口。[Sidebars](https://developer.apple.com/design/human-interface-guidelines/sidebars)、[Menus](https://developer.apple.com/design/human-interface-guidelines/menus) |
| 透明与实色 | 系统导航、菜单与主按钮承担玻璃；聊天、输入框、任务卡和确认按钮底部为实色，避免文字透叠。[Materials](https://developer.apple.com/design/human-interface-guidelines/materials) |
| 输入与附件 | 原生多行 TextField；PhotosPicker、fileImporter 获取用户选定文件后复制进私有目录，成对释放 security-scoped 访问；Quick Look 预览。[Text fields](https://developer.apple.com/design/human-interface-guidelines/text-fields)、[PhotosPicker](https://developer.apple.com/documentation/photosui/photospicker)、[fileImporter](https://developer.apple.com/documentation/swiftui/view/fileimporter(ispresented:allowedcontenttypes:oncompletion:)) |
| 按钮 | 图形紧凑但触控范围至少 44pt；发送箭头取代宽大的 Start demo 按钮，Demo 状态在输入区和消息中持续可见。[Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons) |
| 辅助字号 | 保留用户系统设置；最大辅助字号收起装饰插画，输入最多展示三行，任务可滚动，订单明细纵向显示，侧栏任务筛选独立一行避免挤断文字。大字号截图是压力检查，不代表默认字体 |
| 动效 | 抽屉 220ms，系统 Menu / Sheet / 按钮按压，处理符号脉冲和确认触感；Reduce Motion 关闭附加移动与脉冲。[Motion](https://developer.apple.com/design/human-interface-guidelines/motion) |
| 图像 | SF Symbols；复用项目原创 robot.png、icon.png，欢迎图缩至 145pt；无新增第三方插画 |

颜色集中在 Asset Catalog：浅色 Background `#FFF9F3` / Surface `#F0E9E3`；深色 `#171225` / `#241B3B`；主操作 `#FF9E24` 配深色文字。常规正文使用系统主文字色，辅助色为 `#6E6573` / `#B9ABCC`。保留根 README 的暖橙与紫蓝关系以及英文产品文案。

技能使用已安装的 `ui-ux-pro-max`、`apple-design`、`swiftui-pro`。2026-11-19 查询的相关候选中，[UI/UX Pro Max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) 为 151,845 星，`wshobson/agents` 为 42,713 星，`twostraws/SwiftUI-Agent-Skill` 为 6,592 星；前者已装配并保留 MIT 许可。这是当日候选仓库比较，不是全 GitHub 的实时排名保证。

## 原生运行与验证

在 Mac 打开 `clients/ios/CoCo.xcodeproj`，选择 Scheme `CoCo`、iPhone 15 Plus 后 Run；命令行入口 `bash Build.sh`。不需要 Node、WebView 或第三方 UI 包。

`.github/workflows/ios-native.yml` 编译未签名模拟器 App 并运行 XCUITest。`coco-native-screenshots` 为原生 PNG；`coco-native-iphone-15-plus` 包含 xcresult 和日志。本地下载放在忽略的 `clients/ios/Build/`。本轮上述运行的原生编译及五项 XCUITest 全部通过。

自动检查覆盖聊天键盘、行内任务恢复与确认、会话搜索/置顶/任务筛选、边缘滑动、侧栏底部入口位置与触控范围、原生文件选择器取消、附件预览与重启恢复、权限拒绝、最大 Dynamic Type 与深色外观（含侧栏）。真实照片库/iCloud 文件提供器、听写音频、VoiceOver 朗读、触感、横屏及 26.5.2 真机视觉仍需设备检查。

## 交给集成负责人

模型入口：[Conversation](../CoCo/Conversation.swift)、[ChatMessage](../CoCo/ChatMessage.swift)、[ChatAttachment](../CoCo/ChatAttachment.swift)、[TaskRecord](../CoCo/TaskRecord.swift)。[TaskStore](../CoCo/TaskStore.swift) 持有本地模拟状态，保留旧任务文件到会话结构的迁移；`message.taskID` 关联任务卡，状态变化更新卡片而不是重新插入一条任务。

| 服务边界提案 | 必要契约 |
| --- | --- |
| 会话／消息 | 稳定的 conversationId、messageId、createdAt；任务消息增加 taskId；按 messageId 合并流式更新和重连结果 |
| 提交任务 `POST /tasks` | 同一提交使用持久化 Idempotency-Key；返回 taskId、demo、revision、status；当前本地限制一个活动演示不等于服务端幂等 |
| 恢复 `GET /tasks/{taskId}` | 只读快照；保留同一个 UUID；网络失败保留快照并标记过期 |
| 确认 `POST /tasks/{taskId}/approvals/{approvalId}` | decision、expectedRevision、独立幂等键；服务端检查归属、有效期、重复确认 |
| 附件上传 | 本地 attachmentId → 上传状态 → 服务端 fileId；只有上传成功的 fileId 随消息发送，失败保留草稿与重试入口；不能把本地文件名当成远程文件已上传 |
| 状态事件 | 用户授权、商户回执、机器人反馈分别更新；进度基于已收到事件，不用计时器推测真实完成 |

服务端状态建议为 `processing`、`awaiting_approval`、`awaiting_merchant`、`cancelled`；当前 Swift 的 camelCase 原始值只用于本地存储，接 API 时显式映射。`TaskRecord.demo` 是当前演示的计算属性，接入时需成为服务响应中的明确字段。

现有处理延迟和固定奶茶内容仅用于本地演示。接服务时将 `demo` 明确传到下游；去掉固定示例匹配与本地模拟延迟，使用真实任务意图和服务响应。会话删除、任务取消、附件删除分别定义服务端语义；删除会话不能悄悄取消实际执行中的任务。重试不能重复支付或物理执行。

## 交给 macOS 负责人

采用相同的“会话 → 消息 → 任务卡”关系、Milk tea pickup 示例、Demo 标识、独立确认 Sheet 语义以及附件上传状态。桌面侧栏可常驻，窄窗再收起；任务列表是跨会话入口，选择后定位原会话的任务卡。输入与历史使用常规正文密度，别把移动端最大辅助字号画框当成默认排版。

复用 README 色值和原创 `clients/assets/icon.png` / `robot.png`。macOS 按实际 Electron/AppKit 路线验证原生菜单、文件选择、键盘操作与无障碍。手机抽屉为全高表面；桌面沿用清楚的功能、历史和工具分组，不照搬手机抽屉宽度。iOS 玻璃由系统绘制，旧 CSS 模糊不是验收基准。前台恢复只读，确认由用户触发，不把用户确认写成商户或机器人完成。

## TestFlight 接续

暂不上传、签名或创建 App。已阅读 NAVA Apple 聊天的工具链经验，未复制签名私钥。CoCo 独立 App 由用户人工创建。

`org.coco.ios` 是待确定的占位 Bundle ID。以后需 CoCo App 记录、Apple Developer Team、匹配签名与 profile、上传权限；签名材料不入库，不借用其他项目 Key。在同一个已验收提交上选择 Team → Archive → Distribute App → App Store Connect。手机验收记录 iOS 版本、外观、字号、显示缩放和 Reduce Motion，再对照原生截图与操作流程。
