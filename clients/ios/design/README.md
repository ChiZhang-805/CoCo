# CoCo native iPhone flow

以 `../CoCo.xcodeproj` 的原生 SwiftUI App 为准；原生截图由同一工程在 iPhone 15 Plus 模拟器上生成。旧 HTML、CSS 和网页 PNG 不再作为预览或验收依据。

目标设备为 **iPhone 15 Plus / iOS 26.5.2**。工程最低 iOS 26，CI 使用 Xcode 26.6 与 iOS 26.5 模拟器。系统补丁、显示缩放、字号和玻璃合成仍需真机复核，不能保证与 26.5.2 逐像素一致。当前开始 TestFlight 上传准备，首批仅由本人内测；先完成与 NAVA 测试人员的权限、测试组及构建分发隔离。App 记录仍按既定安排由用户人工创建。

## 原生画框

以下保留上一轮侧栏验收的画框，均为源代码 `11ee69bd408324058ba98fb0b805183d9c0e7ca4` 在 [Actions 46907451536](https://github.com/ChiZhang-805/CoCo/actions/runs/46907451536) 中导出的原始 1290 × 2796 PNG，没有重新绘制或网页替代。主流程四张来自同一次 `testNativePagesAndRecovery`，串起同一条 Milk tea pickup 演示。

| 输入与真实键盘 | 聊天内任务进度 |
| --- | --- |
| ![16pt 输入与键盘](native/one-handed.png) | ![同一奶茶 Demo 任务卡](native/task-chat.png) |

| 左侧历史栏 | 右上角会话菜单 |
| --- | --- |
| ![历史与任务入口](native/sidebar.png) | ![原生会话菜单](native/chat-menu.png) |

补充画框：[附件入口](native/attachment-menu.png)、[系统文件选择器](native/file-picker.png)、[附件草稿](native/attachment-draft.png)、[原生文件预览](native/attachment-preview.png)、[历史搜索](native/history-search.png)、[浅色首页](native/ask-light.png)、[深色草稿](native/ask-dark.png)、[订单确认](native/order-review.png)。

侧栏补充：[置顶与日期分组](native/sidebar-history.png)、[深色侧栏](native/sidebar-dark.png)、[最大辅助字号侧栏](native/sidebar-large-text.png)。

恢复与辅助功能检查：[前台恢复](native/task-restored.png)、[拒绝麦克风](native/microphone-denied.png)、[最大辅助字号任务](native/dynamic-type.png)、[最大辅助字号订单](native/order-review-large.png)。辅助字号画框刻意使用系统最大档，不是默认字号。

这 19 张画框用于已有流程与侧栏布局参考；本轮新增动效的原生证据见下文“加载动效”。19 张归档截图与上述运行的 XCTest 附件逐字节一致；下载的 `coco-native-screenshots` 压缩包 SHA-256 为 `1bf6155f66bf551421dfa35ead4dbb5126f645a3bbf5fbf376306249c7032809`。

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
| 动效 | 抽屉 220ms，系统 Menu / Sheet / 按钮按压，任务准备文字扫光、侧栏三点呼吸和确认触感；Reduce Motion 关闭附加移动与脉冲。[Motion](https://developer.apple.com/design/human-interface-guidelines/motion) |
| 图像 | SF Symbols；复用项目原创 robot.png、icon.png，欢迎图缩至 145pt；无新增第三方插画 |

颜色集中在 Asset Catalog：浅色 Background `#FFF9F3` / Surface `#F0E9E3`；深色 `#171225` / `#241B3B`；主操作 `#FF9E24` 配深色文字。常规正文使用系统主文字色，辅助色为 `#6E6573` / `#B9ABCC`。保留根 README 的暖橙与紫蓝关系以及英文产品文案。

技能使用已安装的 `ui-ux-pro-max`、`apple-design`、`swiftui-pro`。2026-11-19 查询的相关候选中，[UI/UX Pro Max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) 为 151,845 星，`wshobson/agents` 为 42,713 星，`twostraws/SwiftUI-Agent-Skill` 为 6,592 星；前者已装配并保留 MIT 许可。这是当日候选仓库比较，不是全 GitHub 的实时排名保证。

## 加载动效

使用 [OpenAI Apps SDK UI](https://github.com/openai/apps-sdk-ui) 公开的 ShimmerText 和 LoadingDots 作为移植来源；它们是 React/CSS 组件，不是 ChatGPT iPhone App 的源码或可直接导入 SwiftUI 的动画包。已固定来源提交 `0f00143c7a639906f1621fe58e1b6be7b5bea46d`，MIT 原文和改动说明保留在 [许可证](../CoCo/OpenAI-Apps-SDK-UI-LICENSE.txt)，随 App 打包，可从 Settings → Open-source licenses 查看。App 没有引入 WebView 或动画框架。

| 位置 | 动效与状态条件 |
| --- | --- |
| 聊天内准备任务 | `processing` 时显示 Preparing pickup plan，文字扫光 3s 一轮：0.9s 停顿、2.1s 扫过；保留 Demo 与 44pt 停止按钮，准备完成才显示计划卡 |
| 侧栏运行中会话 | 同一任务为 `processing` 时显示三点呼吸，1s 一轮、三点依次交替；状态文字始终可读，结束后恢复静态任务图标 |
| 附件导入 | 只有系统选择的文件／照片或本地 Demo Receipt 正在导入时，显示原生 ProgressView 和 Adding file…；完成或失败后收起 |
| 等待确认、商户回执、取消 | 静态图标与准确文字；等待外部反馈不等于持续运算，不循环播放加载动画 |

原组件模式移植为 SwiftUI PhaseAnimator，节奏和外观按 CoCo 适配：文字以 SecondaryText 为底、系统主文字色扫过，避免扫光让整行文字变淡；三点缩小到 caption 尺度、提高可见度。文字继承 Dynamic Type；Reduce Motion 下扫光和三点停止，附件保留静态图标与状态文字；App 非活动时停止自定义动画刷新。动画不携带百分比，不把尚未接入的 AI 回复、商户或设备表现成正在工作。

依据 Apple [Loading](https://developer.apple.com/design/human-interface-guidelines/loading)、[Progress indicators](https://developer.apple.com/design/human-interface-guidelines/progress-indicators) 和 [Motion](https://developer.apple.com/design/human-interface-guidelines/motion)：状态就地显示、只在操作进行时出现、可停止、动态效果有静态替代。准备阶段结束由 TaskStore 驱动，不依赖任务卡是否可见；切换到侧栏仍能正常完成，同一 UUID 保持不变。

原生动效录制入口为 `CaptureMotion.sh`，输出到 Actions 的 `coco-native-motion`。仅带 `--ui-testing --motion-preview` 的录制／测试启动会把本地 Demo 准备阶段从 1s 延长到 120s；正常运行不增加延迟。`--reduce-motion` 仅在 UI 测试启动时启用只读派生环境值，用来检查同一静态分支，保留真实系统偏好；实际系统设置与真机帧率仍需设备复核。

### 原生动效预览与证据

| 聊天内文字扫光 | 侧栏运行状态 |
| --- | --- |
| ![原生文字扫光](native/motion/dark.gif) | ![原生三点呼吸](native/motion/sidebar.gif) |

[聊天原始录屏](native/motion/dark.mp4) · [侧栏原始录屏](native/motion/sidebar.mp4) · [浅色原图](native/motion/light.png) · [深色原图](native/motion/dark.png) · [侧栏原图](native/motion/sidebar.png) · [减少动态效果](native/motion/reduced.png) · [最大辅助字号](native/motion/large.png) · [停止后重启](native/motion/stopped.png)。

以上新增证据来自提交 `6828ddc9ff7dc83b1476da2aa21df8868718bc3d` 的 [Actions 46928384258](https://github.com/ChiZhang-805/CoCo/actions/runs/46928384258)，Xcode 26.6 / iOS 26.5 / iPhone 15 Plus，Apple Silicon 构建机。PNG 和 MP4 保持原始文件；GIF 是原始录屏前 6 秒缩至 430 × 932、按原时间戳取样到 10fps 的查看副本，没有补帧或加速。完整录屏仍会受云端负载影响，不能作为真机帧率测量。

已逐帧核对文字扫光和三点交替；Reduce Motion 两张间隔截图逐像素一致，最大辅助字号的准备文字与停止按钮完整位于输入区上方。浅色原图选择系统通知消失后的第二张截图。附件导入沿用真实文件操作时长，没有为录屏刻意延迟；真实照片库/iCloud 导入仍待设备检查。

动效压缩包 SHA-256：`bc32d96f43116d83f53656bb2596daca07b55483bb8c287d71ee8e9db1243e4a`；各文件来源和校验值见 [provenance.json](native/motion/provenance.json)。

## 原生运行与验证

在 Mac 打开 `clients/ios/CoCo.xcodeproj`，选择 Scheme `CoCo`、iPhone 15 Plus 后 Run；命令行入口 `bash Build.sh`。不需要 Node、WebView 或第三方 UI 包。

`.github/workflows/ios-native.yml` 编译未签名模拟器 App 并运行 XCUITest。`coco-native-screenshots` 为原生 PNG；`coco-native-iphone-15-plus` 包含 xcresult 和日志。本地下载放在忽略的 `clients/ios/Build/`。上一轮侧栏运行 `46907451536` 的原生编译与五项 XCUITest 全部通过。

本轮 `6828ddc` / `46928384258` 编译、录制及四项针对性 XCUITest 全部通过：`testNativePagesAndRecovery`、`testPreparationCanStop`、`testLargeTextKeepsPrimaryActionReachable`、`testDarkAppearance`。新检查确认准备时不提前显示确认按钮、44pt 停止区域、停止后消失、取消状态在进程重启后保留。历史/附件与拒绝麦克风在前一动效提交 `cc2dc537` / `46919015135` 通过，本轮没有重复运行；该较早运行整体失败于停止按钮坐标的浮点误差断言，已修正为 0.01pt 容差并在本轮通过，不将较早运行标为全绿。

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

现有处理延迟和固定奶茶内容仅用于本地演示。接服务时将 `demo` 明确传到下游；去掉固定示例匹配与本地模拟延迟，使用真实任务意图和服务响应。加载动效仅绑定服务端实际处理状态，结束、失败、取消立即停止；上传进度有可信字节数时才使用确定进度。会话删除、任务取消、附件删除分别定义服务端语义；删除会话不能悄悄取消实际执行中的任务。重试不能重复支付或物理执行。

## 交给 macOS 负责人

采用相同的“会话 → 消息 → 任务卡”关系、Milk tea pickup 示例、Demo 标识、独立确认 Sheet 语义以及附件上传状态。桌面侧栏可常驻，窄窗再收起；任务列表是跨会话入口，选择后定位原会话的任务卡。输入与历史使用常规正文密度，别把移动端最大辅助字号画框当成默认排版。

复用 README 色值和原创 `clients/assets/icon.png` / `robot.png`。macOS 按实际 Electron/AppKit 路线验证原生菜单、文件选择、键盘操作与无障碍。手机抽屉为全高表面；桌面沿用清楚的功能、历史和工具分组，不照搬手机抽屉宽度。动效可使用相同来源的 ShimmerText / LoadingDots，沿用同样的状态边界并保留 MIT 许可与 prefers-reduced-motion 静态分支。iOS 玻璃由系统绘制，旧 CSS 模糊不是验收基准。前台恢复只读，确认由用户触发，不把用户确认写成商户或机器人完成。

## TestFlight 接续

发布目标为 **NAVA 保持现有测试人员，CoCo 仅本人内测**。用户已确认 NAVA 现有人员是 App Store Connect 内部测试用户，因此必须核对 App 访问权限和 TestFlight 分发两层。可以共用现有 Apple Developer Team，但 CoCo 使用独立 App 记录和 Bundle ID。以下是依据 Apple 官方文档确定的配置目标，尚未核对或修改 App Store Connect 实际账号；不能将本节当作已完成上传或已隔离的证明。

| 配置 | NAVA | CoCo |
| --- | --- | --- |
| TestFlight 测试人员 | 保留原名单和组 | 仅本人对应账号 |
| 内部测试组 | 保留现有配置 | 新建 `CoCo — Personal`，仅 1 人 |
| 外部测试与公开链接 | 保留现有配置 | 不添加外部测试人员，不启用公开链接 |
| 构建分发 | 保留原流程 | 首次关闭自动分发，核对名单后手动加入本人组 |
| App 访问权限 | 原测试人员继续具备所需 NAVA 权限 | 对可限制的用户只授予本人所需权限；另查全局角色例外 |

Apple 的[内部测试组](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/)与[外部邀请](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/)都从具体 App 的 TestFlight 页面配置。NAVA 的外部测试邀请不等于加入 CoCo；不要向 CoCo 导入现有测试名单或发送公开链接。

上传前依次完成：

1. NAVA 现有人员已确认为内部用户：逐一检查 Users and Access → People → Apps，对可限制的测试用户改为仅 NAVA，排除 CoCo，并取消 All Apps；保留其 NAVA 测试组和可用构建。实际名单、角色及权限值仍需在后台核对。
2. 用户创建 CoCo 独立 App 记录时，在 User Access 选择 Limited Access，仅授予需要的账号。[创建 App](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app/)支持限制访问；但 Account Holder、Admin、Finance、Access to Reports 等全局权限不受这种限制。[编辑 App 权限](https://developer.apple.com/help/app-store-connect/manage-your-team/edit-access-to-apps/)还说明 Certificates, Identifiers & Profiles 的访问限制例外。遇到已有全局角色，先核对其实际工作职责；不能把创建单人组说成后台权限也已隔离，或擅自撤掉 NAVA 发布负责人权限。
3. 在 CoCo → TestFlight → Internal Testing 创建 `CoCo — Personal`，关闭 Enable automatic distribution，只加入本人。若存在 `App Store Connect Users` 组，同步核对其成员；Apple 明确该组可自动获得符合条件的构建。[构建分发规则](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-testers-to-builds/)还允许 Individual Testers，必须一起检查，不能只看自建组。
4. 首批建议通过 Xcode 的 TestFlight Internal Only 上传。该标记禁止该构建用于外部测试或正式发布；将来面向外部需重新上传普通分发构建。它只限制分发类型，不自动排除其他内部测试人员，因此前述权限和组检查仍必需。[Apple 说明](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/)
5. 构建处理完成并完成适用的出口合规信息后，核对 Groups 与 Individual Testers，确认实际可测试人员只有本人，再手动加入个人组。本人在 iPhone 接受邀请、安装；保持 NAVA 原组、邀请和构建不变。普通测试人员的邮箱、Apple 账号和签名私钥不写入公共仓库。

**当前上传条件。** `org.coco.ios` 仍是待确认的占位 Bundle ID，工程未设置 DEVELOPMENT_TEAM，现有 Build.sh / Actions 只生成未签名模拟器产物，不能直接上传 TestFlight。下一步需要核对 CoCo App 记录、最终 Bundle ID、Team 和本人的测试账号，配置对应签名/profile，再用已验收源码生成 iOS 设备 Release Archive。已阅读 NAVA Apple 聊天的工具链经验，未复制其他项目签名私钥或 Key；共用 Team 不代表复制另一 App 的标识和构建。

手机验收记录 iOS 版本、外观、字号、显示缩放和 Reduce Motion，再对照原生截图与操作流程。原生模拟器通过不等于 iOS 26.5.2 真机或 TestFlight 安装已验证。
