# CoCo native iPhone flow

以 `../CoCo.xcodeproj` 的原生 SwiftUI App 为准。目标设备为 iPhone 15 Plus / iOS 26.5.2；工程最低 iOS 26，CI 使用 Xcode 26.6、iOS 26.5 模拟器。模拟器不能替代真实账号、音频、通知和设备效果验收。旧 HTML 与网页画框不作为 App 验收依据。

## 当前实现：账号入口与真实任务

- 首次打开先登录或注册，验证会话后进入工作区；注册需要邮件确认时保留在登录页。提供邮箱密码和邮件验证码两种登录方式。登录按钮独立、居中、橙色，与输入框分开；错误提示使用身份验证错误，不再误报成模型配置错误。
- CoCo 与 DroneDream 共用现有账号和模型服务。Google/GitHub 用户可使用邮件验证码；若邮件只有链接，可在官网使用找回密码流程后回到 App 登录。网站登录不会自动给 App 建立会话。
- 聊天、项目、提示词、跟进事项及个人模型配置按账号保存在本机。退出登录保留文件、停止生成和朗读、暂停已安排提醒。旧版匿名聊天只在 Profile 明确选择导入后归入当前账号，原文件保留；导入时排除模拟任务与固定回复。
- 已移除奶茶示例按钮、演示回执、模拟进度、任务卡和订单确认。真实模型不可用时保留草稿并显示错误；不生成固定“AI”答复。不宣称已连接商户、支付或机器人执行。
- 右上角仅保留 New Chat、Find in Chat、Chat outline、Chat settings。会话重命名、置顶、项目、回复风格、导出、归档与删除归入 Chat settings；Library 与 Profile 位于侧栏。
- Profile 保留 Apple 原生分组 Form：Account & AI、Preferences、About CoCo。语音、麦克风权限、系统外观和字号仍使用原生入口。

## 网站与服务边界

[DroneDream 官网](https://getdronedream.com/) 右下角放置透明背景的像素 CoCo，点击就在当前页面展开免费项目咨询框，收起后保留小机器人。账号、帮助和隐私仍通过 [CoCo 深链](https://getdronedream.com/coco/) 打开站内小面板，不设置独立大型宣传页。App 帮助深链复用网站现有找回账号弹窗，隐私深链显示简洁的数据说明。公开仓库仍保留，日常帮助不再跳到 GitHub。网页预览按真实手机比例 430 × 932 和 375 × 667 检查，等待图像加载后截图；整页内容与单屏预览明确区分。

发送到 DroneDream 的请求包含当前问题、近期对话与启用的项目资料；主动选择的个人连接发送到指定供应商。供应商服务端密钥不会放进公开客户端；会话和个人 Key 存入 iPhone Keychain。附件默认本机保存，提取文字插入后发送才进入模型上下文。暂无跨设备同步、联网研究或后台自主执行。

## 验证与分发

官网现为右下角透明背景的鲜艳像素 CoCo，待机动画、点击回应和原位上拉咨询框；[网站发布 47397344053](https://github.com/ChiZhang-805/DroneDream/actions/runs/47397344053) 已完成发布阶段。免费项目咨询使用独立限额，不扣个人模型额度，基于公开知识库返回简短答案、重点、来源和追问。31 项前端检查、6 项服务边界检查、数据库限额与权限事务检查通过；线上真实模型已验证中英文和未知账号余额的如实处理。430 × 932 与 375 × 667 布局无横向溢出，减少动态效果、键盘收起与账号/隐私深链已检查。网站登录不会自动登录 iPhone。

`ios-native.yml` 的 auth 模式覆盖登录拒绝、注册确认、验证码、账号隔离与恢复、不可用模型保留草稿、聊天菜单、权限拒绝、最大辅助字号和深色外观。纯 Swift 检查覆盖服务错误、流式解析、档案兼容与旧模拟内容过滤。测试服务只绑定 loopback，由 Debug 编译路径启用。模拟器使用 ad-hoc 签名与仅针对 iphonesimulator 的 Keychain 权限，仍通过系统 Keychain 保存测试会话；Release 不包含 HTTP 测试入口、ATS 放宽设置或模拟器权限文件。固定测试回复只存在于测试服务器，不会打包进 App。

17 项不同的原生 UI 用例已在相同 App 源码上分批通过，重点覆盖系统密码卡片关闭后的输入、A/B/A 账号切换后的草稿隔离与重启恢复，以及日历取消、重新打开、保存、返回后继续输入。

| 范围 | 通过数 | 证据 |
| --- | ---: | --- |
| 登录、注册、验证码、账号隔离、历史与模型不可用 | 6 | [auth 全组](https://github.com/ChiZhang-805/CoCo/actions/runs/47426346163)、[最终账号复验](https://github.com/ChiZhang-805/CoCo/actions/runs/47444237415) |
| 编辑、搜索、引用、阅读、目录与收藏定位 | 5 | [chat 全组](https://github.com/ChiZhang-805/CoCo/actions/runs/47426346163) |
| 日历取消／保存／返回及阅读设置 | 1 | [handoff 中的日历用例](https://github.com/ChiZhang-805/CoCo/actions/runs/47432292120) |
| 项目笔记、Agenda、工作区工具与持久化 | 2 | [workspace 中的两项通过记录](https://github.com/ChiZhang-805/CoCo/actions/runs/47414788866) |
| 麦克风拒绝、最大辅助字号、深色外观 | 3 | [独立检查步骤](https://github.com/ChiZhang-805/CoCo/actions/runs/47426346163) |

以上不是一次完整 CI 全绿：完整 ARM 运行的 workspace job 因托管容量不足未获得 runner；另一次 Intel 账号复验在重启后读取 XCTest 界面快照超时，最终 ARM 账号复验完整通过。旧 handoff 运行中邮箱尚未获得焦点的问题已修正并在最终账号复验中通过。复用证据的 `c89ddc4` 到上传源码 `7003d02`，`CoCo` 与 `CoCo.xcodeproj` Git tree 完全一致；后续提交只调整测试和工作流。测试保留精确文本、账号间隔离、重启和返回操作断言，没有跳过失败断言。

[设备 Release 检查 47414686258](https://github.com/ChiZhang-805/CoCo/actions/runs/47414686258) 和 8 项上传边界检查通过。真实认证服务只读设置检查为 HTTP 200，邮箱登录和注册启用，新注册仍需邮件确认；没有使用本人的密码或发送邮件。UI 登录用例使用 Debug loopback 服务，不能替代本人真机上的真实账号／模型、音频和通知送达验收。

[0.1.0 (34) 签名上传 47447202359](https://github.com/ChiZhang-805/CoCo/actions/runs/47447202359) 已成功，源码 `7003d02`；Apple 已为 `VALID` / `INTERNAL_ONLY` / `IN_BETA_TESTING`。已核对 CoCo - Personal 为唯一内部组、仅本人 1 人、自动分发关闭、无公开链接，What to Test 与本地说明一致。公开仓库保持 PUBLIC。详见 [TestFlight 操作手册](../TestFlight.md)。旧版模拟任务录制脚本已退役。

## 历史版本证据

下方是 build 32 及以前的原生截图与实现记录，包含当时的离线入口和 Demo。仅用于追溯，**不代表当前功能或当前验收结果**；原图和来源记录保留。

<details>
<summary>展开历史记录</summary>


以 `../CoCo.xcodeproj` 的原生 SwiftUI App 为准；原生截图由同一工程在 iPhone 15 Plus 模拟器上生成。旧 HTML、CSS 和网页 PNG 不再作为预览或验收依据。

目标设备为 **iPhone 15 Plus / iOS 26.5.2**。工程最低 iOS 26，CI 使用 Xcode 26.6 与 iOS 26.5 模拟器。系统补丁、显示缩放、字号和玻璃合成仍需真机复核，不能保证与 26.5.2 逐像素一致。本轮已完成原生回归，TestFlight `0.1.0 (32)` 已处理并加入仅本人可测试的 CoCo - Personal 组；自动分发关闭，与 NAVA 隔离。

## 最后一轮：阅读、改写、目录和回复风格

本轮继续完善原生聊天，参考 [ChatGPT 回复风格](https://help.openai.com/en/articles/11899719-customizing-your-chatgpt-personality)、[移动端消息操作](https://help.openai.com/en/articles/20001723-using-the-new-experience-in-the-chatgpt-mobile-app) 与 [Apple 生成式 AI 交互](https://developer.apple.com/design/human-interface-guidelines/generative-ai)。只借鉴交互模式，不打包其他 App 的界面或素材。

| 能力 | 原生入口 | 行为和服务依赖 |
| --- | --- | --- |
| 消息阅读页 | 消息 ⋯ → Read message | 独立滚动阅读，Reading options 可切换原文、复制、分享或朗读；不调用模型 |
| 可审阅改写 | 消息 ⋯ → Refine message | 简化、解释、步骤化、翻译；编辑指令后创建新草稿并引用来源，原聊天的未发送草稿保留；发送才调用已有模型网关 |
| 聊天目录 | 会话 ⋯ → Chat outline | Questions / Saved / All 筛选及文本搜索，选择后定位原消息；本机执行，无 API |
| 每聊天回复风格 | 会话 ⋯ → Reply style | Default 沿用全局设置；Concise / Balanced / Detailed 独立保存，并用于下一次请求；输入区显示非默认选择 |

改写引用沿用 4,000 字符摘录上限，超过时明确显示 Source excerpt；不是对整个长文的自动总结。新草稿继承项目和回复风格，只带选定引用，不复制全部历史；发送前可继续编辑。全局/项目指令和当前问题仍会影响模型实际表达，风格不是输出保证。目录的 Questions 表示用户发送的消息，包括陈述句。

这些功能没有新增供应商、付费 API、服务器或第三方库。真实 AI 仍需要现有 DroneDream 账户与额度；项目笔记、引用和改写文本随主动发送的请求进入所选服务。阅读、查找和草稿整理可离线使用。跨端同步、联网研究、后台 Agent、实时语音和实际商户/机器人执行仍按下文服务边界推进，本轮不宣称已经实现。

本轮 [47068540119](https://github.com/ChiZhang-805/CoCo/actions/runs/47068540119) 的 4 条原生流程全部通过：目录筛选/搜索/定位、项目笔记与 Agenda、引用与模板、阅读/改写/风格/重启和原草稿保留。此前运行发现原生 Picker 的测试定位器遗漏当前选项值；修正测试定位器后完整复验通过，应用逻辑未因此改动。

| 消息阅读 | 改写指令与来源 |
| --- | --- |
| ![原生消息阅读](native/reading/message-reader.png) | ![原生改写指令](native/reading/refine-message.png) |

| 保留引用的新草稿 | 可搜索聊天目录 |
| --- | --- |
| ![改写草稿](native/reading/refinement-draft.png) | ![聊天目录](native/reading/chat-outline.png) |

以上 4 张为未经修改的 iPhone 15 Plus / iOS 26.5 XCTest PNG，来源提交 `4105b57c97335598e2c816fdd30f158d9e15dbb7`，应用实现为 `d0735b4dacb8d48c6b8af3df6306e56439fa6fd7`。逐文件 SHA-256 见 [provenance.json](native/reading/provenance.json)。本轮截图使用本地校园计划，未登录或调用真实模型。改写草稿截图底部为模拟器首次使用系统键盘的滑行输入提示，不属于 CoCo 页面；原图保留该系统状态。

[47064413653](https://github.com/ChiZhang-805/CoCo/actions/runs/47064413653) 的 7 项既有回归通过，包含任务恢复、附件、停止准备、项目笔记、麦克风拒绝、最大辅助字号和深色外观；其中项目笔记场景也在上述新流程套件中复验。最终应用代码的 [设备 Release 与 8 项上传边界检查](https://github.com/ChiZhang-805/CoCo/actions/runs/47065526474) 通过。真实账号模型回复、音频、通知送达和 26.5.2 真机效果仍需本人验收。

本轮 [TestFlight 上传](https://github.com/ChiZhang-805/CoCo/actions/runs/47071887248) 已完成：版本 `0.1.0 (32)`，上传源码为 `4105b57`，Apple 状态为 `VALID` / `INTERNAL_ONLY` / `IN_BETA_TESTING`。组内构建列表及全部 CoCo 测试入口再次核对：唯一 CoCo - Personal 内部组、仅本人 1 名测试者、自动分发关闭、无公开链接；英文 What to Test 已保存。可在 iPhone 的 TestFlight 安装或更新本版本，安装及真实账号体验仍由本人确认。

## 前轮：引用、参考笔记、模板与 Agenda

这 6 张来自 [47059141822](https://github.com/ChiZhang-805/CoCo/actions/runs/47059141822)，是未经修改的 iPhone 15 Plus / iOS 26.5 截图。运行提交为 `93928ae6713d4d60adde69e4752959a3e43e4163`，应用实现与 `16f7c21404f81f37932863663952d852c5eb2123` 相同；后续提交仅加强日期开关、提醒关闭和保存结果的测试断言。两条完整流程测试通过。截图来自未登录的本地校园会合点示例，界面明确显示 AI not connected；未产生模型或商户请求。

| 引用消息后继续追问 | 填空式提示词与草稿预览 |
| --- | --- |
| ![引用草稿](native/context/quoted-draft.png) | ![提示词模板](native/context/prompt-template.png) |

| 项目参考资料 | 按时间整理跟进事项 |
| --- | --- |
| ![项目参考笔记](native/context/project-reference-notes.png) | ![个人 Agenda](native/context/followup-agenda.png) |

补充：[消息内保留引用](native/context/quoted-message.png) · [参考笔记编辑与启用开关](native/context/project-reference-editor.png)。来源和逐文件 SHA-256 见 [provenance.json](native/context/provenance.json)。下面保留前轮 38 张画框及各自版本记录；加上本轮 4 张，共 42 张。

## 新增工作区画框

以下为同一原生工程的 iPhone 15 Plus 截图，保留原始 1290 × 2796 PNG。收藏、提示词、跟进事项与项目来自同一条校园休息计划聊天；附件示例明确标为 Demo。

| 收藏与原消息入口 | 聊天关联跟进事项 |
| --- | --- |
| ![消息收藏](native/workspace/library-saved.png) | ![个人跟进事项](native/workspace/library-followups.png) |

| 提示词库 | 本机文字提取与确认 |
| --- | --- |
| ![提示词库](native/workspace/library-prompts.png) | ![本机文字提取](native/workspace/local-text-extraction.png) |

补充：[项目](native/workspace/library-projects.png) · [会话分支与完整侧栏](native/workspace/sidebar-project-branch.png) · [可选个人模型连接](native/workspace/ai-connection.png)。

以下新增画框展示清单审阅、消息查找和系统日历；它们来自独立的本地操作测试，不表示已经向真实日历写入或执行任务。

| 行动清单 | 聊天内查找 |
| --- | --- |
| ![行动清单审阅](native/workspace/make-checklist.png) | ![聊天内搜索](native/workspace/find-in-chat.png) |

[消息编辑](native/workspace/edit-message.png) · [跟进事项编辑](native/workspace/edit-followup.png) · [系统日历编辑器](native/workspace/calendar-draft.png) · [朗读与听写设置](native/workspace/voice-reading.png)。

这 13 张画框来自 `5c20cd2` / [47043626475](https://github.com/ChiZhang-805/CoCo/actions/runs/47043626475)，五项工作区场景全部通过。来源与逐文件校验值记录在 [provenance.json](native/workspace/provenance.json)。

## 原生画框

以下 19 张均为源代码 `ea2b2c4` 在 [Actions 47038967662](https://github.com/ChiZhang-805/CoCo/actions/runs/47038967662) 中导出的原始 1290 × 2796 PNG。主流程四张来自同一次 `testNativePagesAndRecovery`，串起同一条 Milk tea pickup 演示。

| 输入与真实键盘 | 聊天内任务进度 |
| --- | --- |
| ![16pt 输入与键盘](native/one-handed.png) | ![同一奶茶 Demo 任务卡](native/task-chat.png) |

| 左侧历史栏 | 右上角会话菜单 |
| --- | --- |
| ![历史与任务入口](native/sidebar.png) | ![原生会话菜单](native/chat-menu.png) |

补充画框：[附件入口](native/attachment-menu.png)、[系统文件选择器](native/file-picker.png)、[附件草稿](native/attachment-draft.png)、[原生文件预览](native/attachment-preview.png)、[历史搜索](native/history-search.png)、[浅色首页](native/ask-light.png)、[深色草稿](native/ask-dark.png)、[订单确认](native/order-review.png)。

侧栏补充：[置顶与日期分组](native/sidebar-history.png)、[深色侧栏](native/sidebar-dark.png)、[最大辅助字号侧栏](native/sidebar-large-text.png)。

恢复与辅助功能检查：[前台恢复](native/task-restored.png)、[拒绝麦克风](native/microphone-denied.png)、[最大辅助字号任务](native/dynamic-type.png)、[最大辅助字号订单](native/order-review-large.png)。辅助字号画框刻意使用系统最大档，不是默认字号。

这些画框用于本轮主流程与侧栏布局验收，逐字节保留 XCTest 原始附件；来源与 SHA-256 见 [provenance.json](native/provenance.json)。动效录屏使用下方单独标注的既有来源。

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
| 左侧栏 | 点左上角或从屏幕左边缘右滑打开；搜索聊天标题、消息、草稿及附件名；Pinned / Today / Yesterday / Earlier；Tasks 筛选含任务的会话；Library、设备与设置固定在底部 |
| 右上角 ⋯ | 原生下拉菜单：新建、重命名、置顶、项目、归档、导出、Library 和删除；删除需要确认，仍有运行中演示任务时不可删除 |
| 附件 | Photos、Choose File、Demo Receipt；系统 PhotosPicker / 文件选择器 / Quick Look；支持照片、PDF、纯文本，每条最多 4 个、每个最多 20MB |
| 任务卡 | 奶茶路线、当前阶段、用户确认／商户／机器人分别显示；Review order 打开原生确认 Sheet；详情展开同一任务 UUID |
| 设备 | 原创机器人图、真实的 No robot connected 状态；不模拟电量或飞行遥测 |

侧栏采用 SwiftUI 的 ScrollView、LazyVStack、TextField 与 Button；背景贴住屏幕左侧并延伸至上下边缘，文字和控制保留系统安全区。去掉浮卡圆角和白色列表分块，顶部为新建聊天与搜索，中部为可滚动历史，底部为设备与设置。当前会话使用局部圆角底色、较重字重和无障碍选中语义；任务状态留在会话标题下方。点击遮罩、关闭按钮、左滑或 VoiceOver Escape 可关闭。右上角菜单由点击 ⋯ 打开；系统从右上角下滑的控制中心手势保留。

**任务闭环。** 选择 Milk tea pickup，将同一条示例指令放入草稿，发送后生成 `processing → awaitingApproval → awaitingMerchant` 的明确模拟任务，或由用户取消。地点 Student Center → Library entrance，金额 CNY 18。用户确认只记录用户确认，商户和机器人仍 pending，不显示完成百分比。任务卡始终关联一个 UUID，前台恢复不会重新提交。

**当前能力。** 自由聊天、项目、收藏、快捷提示词、跟进事项和附件保存在本机。设置中的 DroneDream account 使用既有账号与模型网关；供应商密钥保留在服务端，模型和额度由现有服务管理。个人 AI connection 可选择兼容 Chat Completions 的 HTTPS 接口，密钥存入本机 Keychain；主动开启后替代 DroneDream 通道，失败时不自动切换服务或账户。没有登录或有效连接时，只保存本地内容并明确提示，不伪造模型回复。奶茶下单、支付和机器人动作仍为明确标识的 Demo。

## 聊天工作区

这一轮参考 [ChatGPT Projects](https://help.openai.com/en/articles/10169521-projects-in-chatgpt) 的项目上下文、[Claude 移动语音](https://support.claude.com/en/articles/11101966-use-voice-mode) 的输入连续性，以及 [Gemini connected apps](https://support.google.com/gemini/answer/13695044) 的服务连接方式。优先实现每天会反复使用、且能与现有聊天和任务衔接的操作。

| 功能 | 原生入口及行为 | 依赖 |
| --- | --- | --- |
| 收藏、复制、分享、朗读 | 每条消息的 ⋯；收藏进入 Library → Saved，点开定位原消息 | 系统分享、AVSpeechSynthesizer；无模型 API |
| 分支、复用、导出、归档 | 消息菜单创建保留原文的分支；会话菜单导出文本、归档；侧栏筛选归档 | 本地持久化；分支保留仍被引用的附件 |
| 项目 | Library → Projects 创建名称和指令；会话菜单选择项目，侧栏按项目筛选 | AI 请求包含当前项目指令 |
| 提示词库 | 输入区 + → Prompt shortcuts；支持新增、编辑、删除、插入草稿 | 本地存储 |
| 跟进事项 | 消息 → Follow up 或 Library → Tasks；完成状态同步显示在原消息旁 | 本机 UserNotifications；用户选择提醒时才请求权限 |
| 附件文字 | 长按附件 → Extract text → 检查 → Insert | 本机 PDFKit / Vision OCR；不上传原文件 |
| DroneDream 模型 | Settings → DroneDream account → 已有邮箱/密码登录 → 选择模型 | 现有 Supabase Auth、model-gateway 及共享额度 |
| 个人模型连接 | Settings → AI connection → HTTPS endpoint、model、Keychain key | 兼容 Chat Completions SSE 的服务 |
| 回复恢复 | 生成时发送键变成停止；失败/停止后重试保留旧回复；后台中止并保存部分文本 | 无自动重试，不偷偷重复产生付费请求 |

PDF 读取前 20 页可提取的文字；扫描 PDF 不进行逐页 OCR，单独图片支持 OCR。插入文本最多 20,000 字符。提取结果可选择、核对后进入草稿。模型上下文最多最近 40 条非空消息并受 36,000 字符总预算限制；个人和项目指令占用该预算，超长最新消息会报错，不悄悄截断。文件原文只有在用户确认插入并发送后进入模型服务。

提醒属于用户个人待办，不是 AI 后台自动执行。系统通知受手机权限、专注模式和系统调度影响，未做真机通知验收。取消生成会停止客户端等待；已经到达模型网关的计算可能仍完成并计费。账号退出保留本机聊天；当前没有跨端聊天同步或多人共享项目。

### 从聊天到下一步

第二轮参考 [ChatGPT 移动端交互](https://help.openai.com/en/articles/20001723-using-the-new-experience-in-the-chatgpt-mobile-app) 和 [Claude 听写草稿](https://support.claude.com/en/articles/10065434-use-dictation-on-claude-mobile)，重点缩短复用消息、找到原文、整理下一步的路径。

| 功能 | 操作 | 接口与边界 |
| --- | --- | --- |
| 编辑消息 | 用户消息 ⋯ → Edit in new chat → Create draft | 原对话保留；新草稿继承此前上下文、项目和附件；用户再点发送；未完成 AI 回复不会变成完整上下文 |
| 返回原聊天 | 分支右上 ⋯ → Original Chat | 保存来源聊天与消息 ID；来源已删除时隐藏入口 |
| 聊天内搜索 | 右上 ⋯ → Find in Chat → 点结果 | 本机文本搜索，最多呈现 100 条结果，点开滚动到原消息 |
| 行动清单 | 消息 ⋯ → Make checklist | 从项目符号/编号列表提取最多 12 项，跳过代码块；可编辑、增删、勾选后一次保存为跟进事项；纯段落不编造动作 |
| 编辑跟进 | Library → Tasks → 每项 ⋯ → Edit follow-up | 编辑标题和提醒；完成项不重新安排通知；保留源消息链接 |
| 系统日历 | 跟进事项 ⋯ → Add to Calendar | 预填原生事件编辑器；用户选择时间/日历后点 Add 才保存；取消不声称创建成功 |
| 朗读控制 | 消息 Read aloud；输入框上方暂停/继续/停止 | AVSpeechSynthesizer，设置 Voice & reading 选择语速；与听写互斥，不在启动时初始化音频 |
| 听写语言 | Settings → Voice & reading | System / English / Mandarin Chinese；文字进入草稿，用户审阅后发送 |

日历采用 Apple 的 [无访问权限事件编辑方式](https://developer.apple.com/documentation/eventkit/accessing-calendar-using-eventkit-and-eventkitui)，不请求读取全部日历、不后台写事件。CoCo 不读取系统编辑器中最终修改的日程，也不把清单完成状态与日历事件自动同步。通知权限拒绝时保留编辑器并提示改为无提醒保存。朗读与听写真机音频效果仍需在 iPhone 上复核。

这些原生能力无需新后台或新增供应商 Key。联网搜索、跨设备聊天同步、自动化商户任务和实时双向语音仍需服务端能力、身份和费用策略，当前没有用界面模拟它们已执行。现有 DroneDream 模型网关继续承担真实 AI 的账号、模型目录和计费。

### 可复用上下文与个人 Agenda

第三轮从 [ChatGPT Projects](https://help.openai.com/en/articles/10169521-projects-in-chatgpt) 和 [Claude Projects](https://support.claude.com/en/articles/9517075-what-are-projects) 借鉴按项目组织参考资料的方式；从 [Gemini 自定义助手说明](https://support.google.com/gemini/answer/15236321) 借鉴重复工作的可复用指令。这里实现的是用户管理的本机笔记和模板，不宣称具备这些服务的云端记忆、知识检索或后台 Agent。

| 本轮能力 | 使用流程 | 边界 |
| --- | --- | --- |
| 引用追问 | 消息 ⋯ → Reply with quote；引用显示在输入框上方，可移除；发送后点击引用回到原消息 | 原文超过 4,000 字符时明确标为 Excerpt；摘录随草稿和消息保存，原聊天删除后仍保留引用文本 |
| 项目参考笔记 | Library → Projects → Add reference note；也可从消息 ⋯ 保存；会话 ⋯ → Project 选项目，Project context 编辑上下文 | 最多 8 条、标题各 80 字符、标题和正文合计 8,000 字符；每条可关闭；项目保存后生效 |
| 填空式提示词 | 提示词正文使用 `{{topic}}`、`{{audience}}`；选中后填写并预览，Insert draft 后仍须主动发送 | 最多 8 个不同字段，字段可用中英文；重复字段只填一次，替换值不递归展开；成品上限 20,000 字符 |
| 时间视图 | Library → Tasks → All / Today / Open / Completed；按 Overdue、Today、Upcoming、Anytime、Completed 分组 | Today 包含逾期与今天到期事项；日期按设备时区计算；本机完成勾选不代表实际任务执行 |
| 无通知日期 | Follow-up → Schedule a date，可单独安排日期；Remind me 另行选择 | 仅启用提醒才申请通知权限；过去日期可用于整理待办，但过去时间不能安排通知 |

引用和启用的项目笔记会随主动发送的 AI 请求进入**当前选择的** DroneDream 网关或个人连接；项目之外不自动附带笔记。输入框标明当前项目与启用笔记数。关闭笔记只影响将来的请求，不会撤回已经发给模型的内容。请求长度预算包含引用和笔记；超限直接提示，避免默默舍弃最新问题。来源引用作为资料，不提升为模型操作指令。旧聊天、项目和纯文本快捷提示仍可读取。

这些功能无需新增付费 API、服务器或第三方 iOS 依赖。已有 DroneDream 账号、模型目录、额度和计费接口继续使用。联网回答仍需要有效登录和模型额度，当前 UI 测试不调用付费模型。

后续值得投入的方向及真实依赖（本轮未实现，不能作为可用入口）：

| 方向 | 需要的服务 | 选择理由 |
| --- | --- | --- |
| 多端项目与聊天同步 | 现有账号下的数据库表、按用户隔离的访问规则、版本冲突与删除标记 | 在 iPhone 与桌面间连续工作；应复用 DroneDream，而非再建一套账号 |
| 有出处的联网研究 | 服务端检索/浏览接口、来源和时间戳、请求费用限额 | 模型记忆不能代替实时查询；需要结果证据与可追溯引用 |
| 后台定时 Agent | 持久任务队列、取消/重试/幂等、运行预算、通知通道 | 与目前本机待办提醒区分；涉及写入、支付和外发时提供具体操作确认 |
| 实时语音对话 | 支持音频会话的模型 API、服务端短期凭据、打断与路由管理 | 当前系统听写加朗读已能使用；实时双向语音是另一个需要设备和费用验证的能力 |
| 商户和机器人执行 | 商户授权接口、支付确认、设备网关和真实回执 | 保持用户批准、商户受理、设备完成分别可查；不以本机勾选推断完成 |

### 共享模型服务

CoCo 与 DroneDream 为同一套产品；现有 `*_API_KEY_DroneDream` 属于其统一模型费用范围。原生正式接入优先使用既有网关，而不是在 App 包中内置这些密钥。NAVA、MedQA、MyLaptop 仍保持独立。

原生 `DroneDreamAccount.swift` 使用与桌面相同的生产项目公开配置。邮箱/密码调用 `/auth/v1/token?grant_type=password`；会话续期使用 refresh_token 并立即保存轮换后的凭据。Keychain 为 `WhenUnlockedThisDeviceOnly`。OAuth-only 用户需要先在 DroneDream 设置密码；本轮没有擅自改变生产 OAuth 回调白名单。

登录后读取 `/functions/v1/model-gateway/models` 的实际可用模型。每次发送取得 `scope=assistant` 的 `/grants`，然后以独立 `Idempotency-Key` 调用 `/chat/completions`；额度检查、预留和结算仍由现有网关负责。现有网关返回完整 JSON，UI 显示等待后一次呈现真实回复；个人连接使用 SSE，不将非流式回复做成伪流式。两种请求都拒绝 HTTP 重定向，错误界面不回显服务端凭据和原始错误体。

隐私清单同步账号与联网聊天的数据范围：邮箱、用户标识、发送给模型的内容，以及网关计费所用的产品交互记录，用途为 App 功能。原始照片和文件仍只在本机处理。正式公开发布前，集成负责人需核对实际服务端留存与供应商政策，并同步 App Store 隐私详情；本轮没有修改 App Store Connect 的隐私申报。依据 [Apple 数据使用清单说明](https://developer.apple.com/documentation/bundleresources/describing-data-use-in-privacy-manifests)。

这轮不需要新建模型后台。真正的商户下单、飞行执行、跨设备历史同步、外部服务日历同步仍需要各自的授权与服务；不会把对话里的建议标记成已执行。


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

`.github/workflows/ios-native.yml` 编译未签名模拟器 App 并运行 XCUITest。普通 push/full 跑完整测试并导出截图；`workspace` 聚焦工作区持久化、文字提取、重复定位、编辑/清单/搜索、日历/朗读设置及引用/模板六个场景；`regression` 额外覆盖项目笔记/Agenda，以及既有聊天/附件/任务、权限、大字号、深色检查。模拟器使用 Apple Silicon `macos-26`。`context` 聚焦引用/模板与笔记/Agenda 两条流程。需要重新录制动效时手动选择 `validation=motion`。`coco-native-screenshots` 为原生 PNG；`coco-native-iphone-15-plus` 包含 xcresult 和日志。本地下载放在忽略的 `clients/ios/Build/`。

本轮最终应用代码为 `16f7c21404f81f37932863663952d852c5eb2123`。验证分为完整工作区回归、原有场景回归及最终改动的针对性复验，合计覆盖 13 项不同的原生 UI 场景。

| 检查 | 结果与证据 |
| --- | --- |
| 最终设备 Release | [47052752423](https://github.com/ChiZhang-805/CoCo/actions/runs/47052752423) / `16f7c21` 通过；未签名设备归档、身份和图标、8 项上传接收人边界检查 |
| 工作区 6 项 | [47048881674](https://github.com/ChiZhang-805/CoCo/actions/runs/47048881674) / `2df322f` 全部通过：工作区持久化、文本提取、收藏定位、编辑/清单/搜索、日历/朗读、引用/模板 |
| 原有 6 项 | [47048890116](https://github.com/ChiZhang-805/CoCo/actions/runs/47048890116) / `2df322f` 中，任务确认/恢复、历史/附件、停止准备、权限拒绝、最大字号和深色均通过；该运行整体失败来自新增笔记测试的重复 Cancel 定位，已在下一项修复并复验 |
| 最终上下文 2 项 | [47059141822](https://github.com/ChiZhang-805/CoCo/actions/runs/47059141822) / `93928ae` 全部通过：项目笔记保存/重启/取消、启用日期且提醒保持关闭、保存后显示日期/完成筛选，引用草稿恢复/模板填空/插入/发送；覆盖 Agenda 排序及原生分组布局的最终修正 |
| 数据与解析 | 最终运行的 Swift 检查通过：旧数据读取、引用序列化/截断、笔记停用和长度预算、模板非法字段/重复字段/非递归替换/长度、Agenda 夏令时/混合完成排序、清单解析和 SSE |

工作区回归之后的应用改动限于 Agenda 排序与列表分组结构，最终两条流程重新走过相关页面；不把前轮的 32 张图称为本轮重新截取。新 6 张来自最终应用代码。真实账号模型请求及服务器回执不在这些本机 UI 测试范围内。

前一轮加载动效的录屏与 Reduce Motion 检查保留在上方独立来源记录中，不将旧录屏称为本轮重新录制。

自动检查覆盖聊天键盘、行内任务恢复与确认、会话搜索/置顶/任务筛选、边缘滑动、侧栏底部入口位置与触控范围、原生文件选择器取消、附件预览与重启恢复、权限拒绝、最大 Dynamic Type 与深色外观（含侧栏）。真实照片库/iCloud 文件提供器、听写音频、VoiceOver 朗读、触感、横屏及 26.5.2 真机视觉仍需设备检查。

## 交给集成负责人

第四轮增加可选 `Conversation.replyStyle`，缺省或未知值沿用全局设置；新建、分支、消息编辑和改写草稿继承当前选择。改写使用独立 Conversation 和现有 parentChatID / parentMessageID / draftReference，不覆盖原聊天，不自动发起模型请求。阅读页和目录不增加服务端契约。同步层仍需保留 UUID、草稿、引用及用户选项。

第三轮增加 `MessageReference(chatID,messageID,author,text,isExcerpt)`，挂在 `Conversation.draftReference` 和 `ChatMessage.reference`；分支、编辑、导出须保留引用。`ChatProject.notes` 为可选数组，元素 `ProjectNote(id,title,text,isEnabled)`。同步时保留 UUID、用户选择和停用状态，来源被删除仍可显示本地摘录。不要将笔记跨项目或跨账户检索。`SavedPrompt.text` 继续存原始模板，填空值仅进入用户草稿；不要提前调用模型。`FollowUp.dueDate` 与 `reminderScheduled` 分离，跨端同步到期时间不能自动为其他设备开启通知。模板上限和上下文预算见上表及纯 Swift 检查。

第二轮新增的分支来源、清单与跟进编辑仍使用同一本地持久化文件；将来同步需保留 UUID 和 parentChatID / parentMessageID，并对已删除的来源保持容错。日历只通过系统编辑器写入，不要求后台日历凭据。不要把 FollowUp 的完成勾选转换成机器人或商户执行成功。

新增共享数据：`ChatProject(id,name,instructions)`、`SavedPrompt(id,title,text)`、`FollowUp(id,chatID,messageID,title,dueDate,completedAt,reminderScheduled)`；消息新增可选的收藏、来源、生成状态、模型和错误字段，旧 JSON 缺字段仍可读取。原生账号和模型网关已接入，后台接口保持不变。下面任务执行接口仍为待集成契约，不能视为已上线。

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

第四轮复用阅读/原文切换、改写先建草稿、目录返回原文及每聊天风格的语义；桌面可用侧栏目录和阅读面板。不要将本机生成草稿显示成 AI 已完成改写；实际生成仍需发送及服务回执。以上实现当前仅在 iOS。

第三轮桌面复用相同数据语义：引用条提供返回来源与移除；项目笔记可编辑、关闭和删除；模板填完只插入草稿；任务按设备时区分组并提供全部/今天/未完成/已完成筛选。日期不依赖通知权限。桌面可用分栏呈现项目参考资料，但保持发送前可识别哪些项目资料会加入请求。上述功能在 iOS 实现，尚未移植到 macOS。

第二轮建议复用消息编辑的“保留原聊天、新草稿再发送”、来源跳转和清单审阅语义；桌面日历及朗读使用平台能力独立实现，不复用 iOS 的 EventKitUI 控制器。跟进提醒仍由各设备系统调度，当前没有跨端同步。

复用 Library 的 Saved / Tasks / Prompts / Projects 关系与消息分支语义；快捷提示词只填入草稿，提醒只创建待办。模型统一使用 DroneDream 账号、动态目录、assistant grant 和幂等键，不将供应商 key 分发给桌面用户。新建的本机数据尚未同步到 Supabase，跨端同步须确定归属、冲突和删除协议后再接入。

采用相同的“会话 → 消息 → 任务卡”关系、Milk tea pickup 示例、Demo 标识、独立确认 Sheet 语义以及附件上传状态。桌面侧栏可常驻，窄窗再收起；任务列表是跨会话入口，选择后定位原会话的任务卡。输入与历史使用常规正文密度，别把移动端最大辅助字号画框当成默认排版。

复用 README 色值和原创 `clients/assets/icon.png` / `robot.png`。macOS 按实际 Electron/AppKit 路线验证原生菜单、文件选择、键盘操作与无障碍。手机抽屉为全高表面；桌面沿用清楚的功能、历史和工具分组，不照搬手机抽屉宽度。动效可使用相同来源的 ShimmerText / LoadingDots，沿用同样的状态边界并保留 MIT 许可与 prefers-reduced-motion 静态分支。iOS 玻璃由系统绘制，旧 CSS 模糊不是验收基准。前台恢复只读，确认由用户触发，不把用户确认写成商户或机器人完成。

## TestFlight 接续

CoCo 已进入 TestFlight 单人内测：NAVA 原内部测试人员继续只测试 NAVA，CoCo 首批只由本人测试。完整操作入口见 [TestFlight 单人内测操作手册](../TestFlight.md)，按“用户权限 → 独立 App 记录 → 所有测试入口 → 签名上传 → 构建分发 → 手机验收”执行。

本人已创建 CoCo - Your Flight Bot（App ID `6842136608`），工程使用已注册 Bundle ID `com.chizhang.cocobot`、Team `P9N6YYZ7Y9`。`Build.sh` 保持模拟器验证；`ios-native.yml` 的 release/upload 选项通过 `ios-testflight.yml` / `Archive.sh` 提供设备 Release 检查及手动 Internal Only 上传。Windows 可按操作手册配置 CoCo 独立的 GitHub 签名 Secrets。

本人已确认其他成员仅访问 NAVA；Apple API 再次核实 `CoCo - Personal` 为唯一内部组、只有本人一个成员、自动分发关闭且无公开链接。当时的 `0.1.0 (32)` 在 [Actions 47071887248](https://github.com/ChiZhang-805/CoCo/actions/runs/47071887248) 完成签名归档和上传（源提交 `4105b57`），Apple 已处理为 `VALID` / `INTERNAL_ONLY`，加入个人组后状态为 `IN_BETA_TESTING`。本次依据实际系统加密依赖声明不使用非豁免加密；旧 build 31 未修改。真机安装与体验待本人确认。本机签名材料位于项目忽略目录 `.private/AppleSigning`；实际用于 Mac 导入的是 `CoCo-Distribution-Apple.p12`，不属于构建清理范围。手册包含默认组、Individual Testers、全局权限例外及误分发处理；这些项目不能仅凭单人组名称视为已通过。真机验收以实际 iOS 版本、外观、字号、显示缩放与 Reduce Motion 为准。

</details>
