# CoCo native iPhone flow

当前交付以 `../CoCo.xcodeproj` 的原生 SwiftUI App 为准。旧 HTML、CSS 和 PNG 是 2026-11-19 的历史设计材料，不再作为预览或验收依据。不要用网页仿制图判断 TestFlight 效果。

目标设备已确认为 **iPhone 15 Plus / iOS 26.5.2**。工程最低 iOS 26，云端使用 Xcode 26.6、Swift 6 与 iOS 26.5 模拟器；外观和显示缩放仍待真机核对。该模拟器与手机存在补丁版本差异，不能声称逐像素相同。[GitHub 官方运行器清单](https://github.com/actions/runner-images/blob/main/images/macos/macos-26-Readme.md)列出 iOS 26.5 运行时。SwiftUI 导航、键盘、权限提示、弹层和玻璃由 iOS 实际绘制。模拟器与 TestFlight 使用同一工程；最终一致性以用户 26.5.2 真机为准，尤其是玻璃合成、动画和触感。

## 原生画框

以下为 [原生验收运行 46713929588](https://github.com/ChiZhang-805/CoCo/actions/runs/46713929588) 第 2 次执行导出的原始 PNG，源代码提交 `ee42968`；分辨率 1290 × 2796，没有重绘系统控件或用网页替代。XCUITest 截图不额外添加手机硬件外框。

| 四个状态 | 原生截图 |
| --- | --- |
| 单手输入／真实键盘 | [打开画框](native/one-handed.png) |
| 系统最大辅助字号 | [打开画框](native/dynamic-type.png) |
| 系统拒绝麦克风 | [打开画框](native/microphone-denied.png) |
| 回到前台／同一任务 | [打开画框](native/task-restored.png) |

补充：[浅色主页](native/ask-light.png)、[深色主页](native/ask-dark.png)、[订单确认](native/order-review.png)、[最大字号订单金额](native/order-review-large.png)。

## 页面与四个验收画框

| 页面／状态 | 原生实现 | 验收重点 |
| --- | --- | --- |
| Ask · 单手输入 | `AskView`、`ComposerView` | 底部输入与主操作随真实键盘避让；语音/键入共用草稿 |
| Ask · 放大文字 | 系统 Dynamic Type | 使用系统最大辅助字号，内容可滚动，主操作可达 |
| Ask · 麦克风拒绝 | 系统权限 + `SpeechInput` | 保留草稿；Keep typing 和 Settings 可用 |
| Task · 回到前台 | `TaskStore`、`TaskDetailView` | 恢复同一 UUID；继续查看与确认，不再次提交 |

Tasks 显示持久化历史；CoCo 显示未连接设备的真实状态。Review order 使用系统 Sheet。所有产品文案为英文；Ask 入口明确写 Start demo，任务与订单页显示 Demo，ID 详情写明 Simulation。

同一演示任务：**Milk tea pickup**，Student Center → Library entrance，演示金额 CNY 18。UUID 在首次提交时生成，草稿与任务存入 App 的 Application Support；重启读取原记录。状态为 `processing → awaitingApproval → awaitingMerchant`，或由用户显式取消。用户确认后只记录用户确认，商户与机器人反馈仍为 pending。当前没有真实支付、下单、配对、飞行或后端请求。

## 组件依据与视觉规则

先参考 Apple 的 [Landmarks Liquid Glass 示例](https://developer.apple.com/documentation/swiftui/landmarks-building-an-app-with-liquid-glass)，再按组件核对 HIG：

| 组件 | 实现选择与依据 |
| --- | --- |
| 导航、标签栏 | 原生 `NavigationStack`、`TabView`、Toolbar；系统处理玻璃与滚动边缘。[Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars) |
| 按钮 | `.glass` 用于次要操作，`.glassProminent` 用于橙色主操作；深色文字，触控区域至少 44pt。[Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons) |
| 内容与输入 | 暖白/紫蓝实色背景和实色 Surface，避免将玻璃铺在正文卡片上。[Materials](https://developer.apple.com/design/human-interface-guidelines/materials) |
| 输入与权限 | 原生多行 TextField、系统键盘；按点击请求麦克风/语音权限，拒绝时保留文字入口。[Entering data](https://developer.apple.com/design/human-interface-guidelines/entering-data) |
| 字体 | 系统 Dynamic Type，圆润系统标题；最大辅助字号隐藏装饰插画、纵向排列订单明细，主操作保留在底部。[Typography](https://developer.apple.com/design/human-interface-guidelines/typography) |
| 订单确认 | 原生 Sheet、常规字号使用 LabeledContent，大字号纵向显示；底部确认区用实色隔开滚动内容。确认不等于商户回执。[Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets) |
| 图像 | 功能图标为 SF Symbols；插画复用项目原创 `clients/assets/robot.png`，图标复用 `icon.png`，不引入电影素材。[SF Symbols](https://developer.apple.com/design/human-interface-guidelines/sf-symbols) |
| 动效 | 系统按钮按压/导航/Sheet，录音符号变换，处理状态脉冲，状态变化 220ms 过渡与系统触感；减少动态效果时停用附加动画。[Motion](https://developer.apple.com/design/human-interface-guidelines/motion) |

色值集中在 Asset Catalog：浅色 Background `#FFF9F3`、Surface `#F0E9E3`；深色沿用 README `#171225`、`#241B3B`；主按钮 `#FF9E24` 配 `#171225`。强调文字随外观切换为深橙/暖橙。正文使用系统主文字色；辅助文字为动态颜色 `#6E6573` / `#B9ABCC`，避免系统 secondary 在暖白底上偏淡。字体是根 README 明确的 iOS 平台适配。

技能使用已安装的 `ui-ux-pro-max`、`apple-design` 和 `swiftui-pro`。2026-11-19 GitHub 查询的相关候选中，[UI/UX Pro Max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) 为 151,845 星，`wshobson/agents` 为 42,713 星，`twostraws/SwiftUI-Agent-Skill` 为 6,592 星；前者已装配并补齐 MIT 许可。星数属于整个仓库，这是当日候选比较，不是全 GitHub 排名保证。

## 原生运行与预览

在 Mac 打开 `clients/ios/CoCo.xcodeproj`，选择共享 Scheme `CoCo` 和 iPhone 15 Plus，Run。无需 Node、WebView 或第三方 UI 包。命令行可在 `clients/ios` 下运行 `bash Build.sh`。

GitHub Actions `.github/workflows/ios-native.yml` 创建 iPhone 15 Plus 模拟器，编译 App、运行 XCUITest，导出原生截图、交互视频、xcresult 与构建日志。产物名为 `coco-native-iphone-15-plus`。本地下载到忽略的 `clients/ios/Build/`；日志和截图是实测产物，不预先生成替代图片。实际通过/失败状态见根 CHANGELOG 和对应 Actions 运行。

本次原生编译和三项 XCUITest 均已通过；首轮曾遇到 Xcode 启动 App 超时，相同代码重跑通过。XCUITest 检查提交后前后台恢复 UUID 相同、显式确认、进程重启保留任务，以及系统麦克风权限拒绝后草稿仍在。CI 使用 simctl 设置模拟器的真实系统拒绝权限；首次权限弹窗的人工操作、真实麦克风识别、VoiceOver 朗读、触感与 TestFlight 视觉对照仍需真机检查。轻量截图产物为 `coco-native-screenshots`，完整日志、视频及 xcresult 在另一产物中。

## 交给集成负责人

[TaskRecord.swift](../CoCo/TaskRecord.swift) 是本地显示模型，[TaskStore.swift](../CoCo/TaskStore.swift) 是待替换的本地模拟实现。API 尚未落地，以下为提案：

| 操作 | 接口提案 | 契约 |
| --- | --- | --- |
| 新提交 | `POST /tasks` | 一次用户提交固定一个持久化 Idempotency-Key；返回 taskId、demo、revision、status |
| 前台恢复 | `GET /tasks/{taskId}` | 只读；返回最新状态与 pendingApproval，保持 UUID |
| 明确确认 | `POST /tasks/{taskId}/approvals/{approvalId}` | decision、expectedRevision、独立幂等键；服务器验证归属、有效期及重复确认 |

请统一 Swift 状态与服务端 snake_case 映射；将 `demo: true` 明确传到下游；保留草稿、任务 ID、版本和未完成提交的幂等键。网络失败应保留可见快照并标记过期，重试不能重复支付或物理执行。用户回填、商户确认、机器人反馈必须分开。当前本地只允许一个未取消演示任务，防止连续点击创建多条；这不是服务端幂等实现。

## 交给 macOS 负责人

复用 README 色值、原有 `clients/assets/icon.png` / `robot.png`、同一奶茶场景、状态含义与确认边界。iOS 的玻璃由 SwiftUI 系统组件承担，不能将旧 CSS 模糊效果视为原生玻璃的实现或验收基准。macOS 按其实际 Electron/AppKit 技术路线自行验证材料、系统字号、键盘操作和无障碍。前台恢复只读，确认必须由用户触发；勿将 iPhone 的确认写成商户/机器人已完成。

## TestFlight 接续

当前按用户要求暂不上传 TestFlight，也不执行签名、App 创建或分发操作。本阶段只完成原生模拟器画框、交互验证和交接；下面保留未来接续所需信息。

已阅读 NAVA 的 Apple 聊天及构建经验，只复用工具链方法；未读取或复制其签名私钥。按用户约定，CoCo 独立 App 由用户人工创建。

当前 `org.coco.ios` 是工程占位 Bundle ID，尚未验证注册可用；首次注册前确定最终 ID，并在 App Store Connect 与 Xcode 中保持一致。后续需要 CoCo 的 App 记录、Apple Developer Team、匹配的分发签名与 profile、App Store Connect 上传权限。签名材料不得入库，也不自动采用其他项目的 API Key。

在 Xcode 选择 Team 后，对同一个已验收提交 Archive → Distribute App → App Store Connect → Upload。待 Apple 处理完成，加入内部测试组，再在用户的 iPhone 15 Plus 上用 TestFlight 安装。当前云端流程只做未签名模拟器验证，不表示已上传 TestFlight。真机验收记录系统版本、外观、字号、显示缩放与减少动态效果设置；按上述四个状态逐项对照原生截图/视频。
