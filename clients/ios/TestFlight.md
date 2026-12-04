# CoCo TestFlight 单人内测操作手册

目标：NAVA 的现有内部测试人员继续只测试 NAVA；CoCo 首批只分发给项目所有者本人。先检查 App 访问权限与全部 TestFlight 入口，再上传 CoCo；构建处理完成后再次核对接收范围，最后由本人安装。

本文供本人或受委托员工逐步执行。2026-12-04 已按本人授权完成 [0.1.0 (33) 签名上传](https://github.com/ChiZhang-805/CoCo/actions/runs/47403938424)，上传源码 `8087c0e`；Apple 为 `VALID` / `INTERNAL_ONLY` / `IN_BETA_TESTING`。已加入 CoCo - Personal 并再次核对唯一内部组仅本人 1 名成员、自动分发关闭、无公开链接，What to Test 已保存。Release 与上传边界检查通过；模拟器完整回归尚未通过，测试说明明确要求在真机核对密码弹窗后的输入、账号切换、日历交接、音频和通知。当前完整复验为 [47406088908](https://github.com/ChiZhang-805/CoCo/actions/runs/47406088908)，不得将排队或运行中记为通过。加密声明依据第 7 节，旧构建与 NAVA 未修改。本人已确认其他成员只访问 NAVA；下文“本人”专指 CoCo 所有者，不是代操作员工。

## 1 开始前准备

- 浏览器登录 [App Store Connect](https://appstoreconnect.apple.com/)，由 Account Holder 本人执行账号权限检查与首次分发。若员工协助，使用自己的获准账号，不共享密码、验证码或签名私钥。
- 确认右上角当前团队是拥有 NAVA 的 Apple Developer Team；如果能切换多个团队，先选对团队。
- 私下核对本人的 App Store Connect 账号邮箱，以及 iPhone 接受 TestFlight 邀请使用的 Apple 账号。本流程建议统一使用本人同一账号，减少邀请绑定混淆；这些信息不填进公共仓库。
- Windows 可完成后台和凭据配置，再使用第 6.1 节的 GitHub 云端 Mac 构建；有 Mac 时也可采用第 6.2 节的 Xcode 操作。普通源码推送只检查构建，上传必须手动触发。
- 已注册 Bundle ID `com.chizhang.cocobot`，Team `P9N6YYZ7Y9`；App Store Connect 记录为 [CoCo - Your Flight Bot](https://appstoreconnect.apple.com/apps/6842136608)，App ID `6842136608`。工程已同步身份，版本起点 `0.1.0 (1)`；云端构建号默认使用工作流 run number，也可手动指定未使用的正整数。`Build.sh` 及 `ios-native.yml` 的 full/auth 模式用于模拟器；`Archive.sh validate` 仅验证未签名设备 Release，不能安装或上传。

**操作结果：** 能在正确团队的 Apps 页面找到 NAVA，且清楚哪个账号是唯一 CoCo 测试者。先不点上传或分发。

## 2 确认 NAVA 原测试名单

1. 点击 **Apps → NAVA → TestFlight**。
2. 在左侧 **Internal Testing（内部测试）** 下依次打开所有组。
3. 查看每组的 **Testers（测试人员）**，识别现有 NAVA 测试人员；私下记下需核对的账号和当前组，不复制到 CoCo。
4. 查看 NAVA 的现有构建和组是否仍正常；这是后面核对“未影响 NAVA”的基准。
5. 返回 App Store Connect 首页，打开 **Users and Access（用户和访问）→ People（人员）**。

**操作结果：** 清楚哪些内部用户属于 NAVA；保留他们的 NAVA 组、构建、邀请及测试资格。不要从整个团队删除这些账号。

## 3 把 NAVA 测试用户的 App 权限限制到 NAVA

对第 2 节识别出的每个非本人测试账号逐一执行，不要直接全选整个团队：

1. 在 **People** 中点击该用户。
2. 查看 **Roles（角色）**，同时查看是否有 **Access to Reports**、**Certificates, Identifiers & Profiles** 等额外权限。
3. 若其角色和额外权限允许限制 App，找到 **Apps → Manage Apps（管理 App）**。
4. 取消 **All Apps（所有 App）**，仅选择 **NAVA**；如果 CoCo 已存在，确认未勾选 CoCo。
5. 点击右上角 **Save（保存）**。
6. 离开该用户页面，再重新打开，确认 Apps 中仅有 NAVA；不要只根据点击 Save 推断成功。
7. 对其他 NAVA 测试用户重复以上步骤。

**角色例外如何处理：**

| 看到的情况 | 处理方法 |
| --- | --- |
| Developer、App Manager、Marketing 等可限制角色，且无全局权限 | 保留其符合职责的角色，只调整 Apps 范围 |
| Admin、Finance、Access to Reports 等全局权限 | 不能靠 Limited Access 限制；由本人核实其职责。纯测试人员可改为符合职责、支持内部测试且可限定 App 的角色，再执行上面的 Apps 限制；不要同时保留全局角色 |
| Certificates, Identifiers & Profiles 权限 | 核实其是否承担 NAVA 签名/发布；不能为了测试隔离直接破坏其发布职责。此权限存在跨 App 信息访问例外 |
| 他人确实需要保留跨 App 的管理权限 | 不标记“后台只见 NAVA”已达成。让本人决定是否调整职责；在本次要求的隔离范围明确前暂停上传 |
| 本人是 Account Holder | 保留本人角色；不要修改 Account Holder 来限制其他人 |

后台能管理 CoCo 与被邀请测试 CoCo 是不同权限。单人测试组无法限制全局管理员日后修改组，因此要同时核对两层。

**操作结果：** 所有仅负责 NAVA 测试的非本人账号均限制到 NAVA；不存在未处理的 All Apps 或全局角色例外。重新打开 NAVA TestFlight，核对原组与名单仍保留。

依据：[编辑 App 访问权限](https://developer.apple.com/help/app-store-connect/manage-your-team/edit-access-to-apps/)；[内部测试资格](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/)。

## 4 准备 CoCo 独立 App 记录

如果 CoCo 已存在，打开它并核对 Bundle ID，不要重复创建。若尚不存在，仍由本人按既定安排创建：

1. 打开 [Apple Developer 账号](https://developer.apple.com/account/)，确认同一 Team。
2. 进入 **Certificates, Identifiers & Profiles → Identifiers**，先检查 CoCo 的标识是否已存在。
3. 不存在时点击 **+ → App IDs → App**，填写描述 `CoCo`，选择 **Explicit**，填写最终 Bundle ID；此值必须与 Xcode 完全一致，并且不能使用 NAVA 的 Bundle ID。本项目已注册 `com.chizhang.cocobot`，直接核对现有标识，不再创建占位标识。
4. 只配置 App 实际需要的能力，复核后注册；若提示标识已被占用，先确认已有标识的归属，不反复注册。
5. 回到 **App Store Connect → Apps → + → New App**。
6. 填写：平台 **iOS**；名称 **CoCo - Your Flight Bot**（本人已选定）；主语言 **English**；Bundle ID 选择上面确认的值；SKU 使用团队内唯一的内部标识，例如 `coco-ios`。
7. **User Access** 选择 **Limited Access**。不要勾选 NAVA 测试人员；只保留本人及系统不可限制角色，并再次处理第 3 节的全局角色例外。
8. 点击 **Create**，重新打开 CoCo，核对 App 名、Bundle ID 和所属团队。

**操作结果：** NAVA 与 CoCo 是同一团队下的两个独立 App 记录；CoCo 的后台访问范围符合第 3 节。App 名和图标并不决定上传归属，Bundle ID 才是必须对应的标识。

依据：[注册 App ID](https://developer.apple.com/help/account/identifiers/register-an-app-id/)；[创建 App 记录与 Limited Access](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app/)。

## 5 上传前配置 CoCo 单人测试范围

1. 打开 **Apps → CoCo → TestFlight**，先确认页面顶部是 CoCo。
2. 在 **Internal Testing** 旁点击 **+**。
3. 组名填写 **CoCo - Personal**。
4. 创建前取消 **Enable automatic distribution（启用自动分发）**，再创建组。
5. 在该组点击 **Invite Testers** 或 Testers 旁的 **+**；只选本人账号，点击 **Add**。如果尚无构建，暂时没有安装邀请属于正常情况。
6. 检查左侧所有其他内部组，尤其是可能存在的 **App Store Connect Users**。任何组都不能包含其他人员；如果误加入，只在 **CoCo** 的该组中选择人员并 **Remove**，不要删除 NAVA 组或 Users and Access 中的账号。重新进入组确认结果。
7. 确认可设置的 CoCo 自建组已关闭自动分发；不需要的组保持空。系统默认 App Store Connect Users 组会自动获得符合条件的构建，如没有关闭开关，不寻找替代开关或删除整个团队用户，而是确认该组仅有本人或为空；无法确认就暂停上传。
8. 检查 **External Testing**：不创建外部测试组、不添加外部测试人员、不启用 **Public Link**。若 CoCo 已有外部组，清查其名单、链接和已有构建，不能直接当成首次空白配置。
9. 查看 CoCo 的 **Testers / All Testers**（若该页面提供），确认不存在非本人测试账号。若已有构建，逐一打开构建，另查 **Groups** 和 **Individual Testers**。

没有任何构建时，看不到构建详情和 Individual Testers 属于正常情况；第 7 节会在处理完成后检查它们。若界面必须先有构建才能加本人，上传前可保持零测试者，但必须已经确认 App 权限仅允许本人这一测试范围、已有组无其他成员、自建组自动分发关闭且默认组成员已核对；上传后只加入本人。

**上传前逐项核对，全部满足才执行第 6 节：**

- [ ] NAVA 原组、原测试人员和原构建未被改动。
- [ ] 非本人 NAVA 测试账号的 App 范围仅 NAVA，全局权限例外已处理。
- [ ] CoCo App 记录、最终 Bundle ID、Team 均已确认。
- [ ] CoCo 所有内部组的成员集合只有本人或为空；自建组自动分发关闭，默认组的自动获取范围已核对。
- [ ] CoCo 无外部测试人员、无开放的公开链接。
- [ ] CoCo 如有已有构建，其 Groups 和 Individual Testers 中没有其他人。

Apple 指出 **App Store Connect Users** 组会自动获得符合条件的构建，不能只检查自己新建的组。移出组也不等于收回旧构建；发现已有误分发时使用第 9 节处理，不勾选上面的完成项。

依据：[添加内部测试人员](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/)；[构建的组与单独测试人员](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-testers-to-builds/)；[移出测试组的实际影响](https://developer.apple.com/help/app-store-connect/test-a-beta-version/remove-testers-from-a-group/)。

## 6 签名归档并上传

### 6.1 Windows 操作、GitHub 云端 Mac 构建

入口为现有 [CoCo native iOS 工作流](https://github.com/ChiZhang-805/CoCo/actions/workflows/ios-native.yml)，它调用 TestFlight 子工作流；代码在 `.github/workflows/ios-testflight.yml`、`clients/ios/Archive.sh` 和 `clients/ios/TestFlight.mjs`。使用 Xcode 26.6；未签名检查为 macos-26，签名上传使用标准 macos-26-intel runner，均生成 arm64 iPhone 设备包。主入口 `validation=release`（子工作流 `mode=validate`）编译真正的 arm64 设备 Release Archive；`validation=upload` 才会读取签名材料并上传 Internal Only 构建。未签名检查通过不等于签名或 Apple 接收通过。 最终应用代码的设备 Release 检查：[Actions 47065526474](https://github.com/ChiZhang-805/CoCo/actions/runs/47065526474)，提交 `d0735b4`；设备归档、Bundle ID、图标、arm64 架构及 8 项分发边界测试均通过。原生新流程 [47068540119](https://github.com/ChiZhang-805/CoCo/actions/runs/47068540119) 与既有回归 [47064413653](https://github.com/ChiZhang-805/CoCo/actions/runs/47064413653) 已通过。

首次签名上传已在 [Actions 46962176973，第二次运行](https://github.com/ChiZhang-805/CoCo/actions/runs/46962176973) 完成：源提交 `66ae6f2`，版本 `0.1.0 (31)`，签名归档、身份与 arm64 检查、两次接收人检查和 Apple 上传均通过。历史 build 31 未在本轮修改。最新 [Actions 47071887248](https://github.com/ChiZhang-805/CoCo/actions/runs/47071887248) 使用提交 `4105b57` 上传 `0.1.0 (32)`，应用实现与 `d0735b4` 一致；已加入本人组，真机验收仍待完成。

先在 **CoCo 仓库 → Settings → Environments → testflight** 配置下列 Secrets（不是 NAVA 仓库，也不是公开文件）：

| Secret 名称 | 内容 |
| --- | --- |
| `APPLE_DISTRIBUTION_CERTIFICATE_BASE64` | Apple Distribution 的 `.p12` 文件 Base64，必须包含对应私钥 |
| `APPLE_DISTRIBUTION_CERTIFICATE_PASSWORD` | 该 `.p12` 的导出密码 |
| `APPLE_PROVISIONING_PROFILE_APP_BASE64` | CoCo 专用 App Store Connect 分发 `.mobileprovision` 的 Base64 |
| `APP_STORE_CONNECT_KEY_ID` | 新建 CoCo 上传用 Team API Key 的 Key ID |
| `APP_STORE_CONNECT_ISSUER_ID` | 对应 Issuer ID |
| `APP_STORE_CONNECT_PRIVATE_KEY` | 对应 `.p8` 文件原文，保留换行 |
| `COCO_TESTER_EMAIL` | 唯一测试者本人的 App Store Connect / TestFlight 账号邮箱 |

准备顺序：

1. **App Store Connect → 用户和访问 → 集成 → App Store Connect API → Team Keys**，新建 `CoCo TestFlight`，采用满足上传与 TestFlight 查询的 Developer 角色。若尚未启用 API，由账户持有人申请访问。下载 `.p8` 并妥善保管，仅能下载一次；把它和 Key ID / Issuer ID 放入上述 CoCo Secrets，不发到聊天。Team API Key 的角色作用于团队，不能把这个名称当成 Apple 层面的单 App 权限；脚本固定核对 CoCo App ID 和 Bundle ID，不读取或修改 NAVA 测试组。
2. 准备 Apple Distribution 证书及其私钥。只有 `.cer` 文件不能签名。已有获准用于 CoCo 的可导出证书时可由持有人导出 `.p12`；不要假定能从 NAVA 的 GitHub Secrets 读回私钥，也不要撤销 NAVA 正在使用的证书。
3. 本机签名材料长期放在项目内的 `.private/AppleSigning`（当前完整路径 `Z:\CoCo-Workspace\.private\AppleSigning`）。目录已由根 `.gitignore` 排除，Windows 访问权限只授予当前用户和 SYSTEM；不属于 Build、缓存或可清理下载。现有 API 私钥、加密分发私钥、CSR、证书、P12 和 DPAPI 密码文件已从原保管目录迁入；本次 3 个下载原件实际移入其 `original-downloads` 子目录，原 Downloads 路径已移除。迁移清单在忽略目录 `.private/credential-migration.json`，10 个文件的字节数及 SHA-256 均已复核；没有删除旧副本或重建密钥。DPAPI 密码文件依赖当前 Windows 用户环境，不能将文件复制到另一台电脑便视为可解密的备份。

   当前已完成证书配置，不要重复生成。以后确需新证书时，在已设置上述权限的目录中使用 Git 自带 OpenSSL；以下命令从项目根目录执行，密码由 OpenSSL 交互输入：

   ```powershell
   Set-Location '.private\AppleSigning'
   if (Test-Path -LiteralPath CoCo-Distribution.key) { throw 'CoCo-Distribution.key already exists; preserve it and reuse its CSR.' }
   & 'C:\Program Files\Git\usr\bin\openssl.exe' req -new -newkey rsa:2048 -keyout CoCo-Distribution.key -out CoCo-Distribution.certSigningRequest -subj '/CN=CoCo Distribution'
   ```

   在 Apple Developer → Certificates → **+ → Apple Distribution** 上传 CSR，下载本次证书并保存为 `CoCo-Distribution.cer`。如达到证书数量限制，核对已有证书用途，不撤销未知或 NAVA 证书。随后在同一目录转换：

   ```powershell
   & 'C:\Program Files\Git\usr\bin\openssl.exe' x509 -inform DER -in CoCo-Distribution.cer -out CoCo-Distribution.pem
   & 'C:\Program Files\Git\usr\bin\openssl.exe' pkcs12 -export -inkey CoCo-Distribution.key -in CoCo-Distribution.pem -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1 -iter 100000 -out CoCo-Distribution-Apple.p12
   ```

   OpenSSL 3 默认导出的 PBES2 / SHA-256 P12 在本次 Mac 导入时返回 MAC verification failed；原密码已在本机验证。云端改用上述 Apple 兼容容器，保留随机强密码与受限目录权限；当前实际上传证书包是 `CoCo-Distribution-Apple.p12`。这只改变签名材料的封装，不改变证书、私钥或 App 的加密功能。

4. Apple Developer → Profiles → **+ → Distribution → App Store Connect**，App ID 选择 `com.chizhang.cocobot`，证书选择上一步对应的 Apple Distribution，名称可用 `CoCo App Store`；生成并下载 `.mobileprovision`。不要选择 NAVA、Development 或 Ad Hoc 描述文件。
5. 将 `.p12` 和 `.mobileprovision` 的 Base64 保存到对应 Secrets；原始文件和私钥妥善保管。可以在本机用 `[Convert]::ToBase64String([IO.File]::ReadAllBytes('实际文件路径')) | Set-Clipboard` 后粘贴进 GitHub Secret；不要把编码结果输出到聊天、日志或仓库。`.p8` 使用原文，不做 Base64。
6. 按第 5 节检查测试范围。运行工作流时分支选择 **ios/native-liquid-glass**，选择 **validation = release**。它不需要 Apple 凭据，也不会上传。
7. 检查通过且第 5 节满足后，手动选择 **validation = upload** 和新的构建号。工作流在打包前及上传前两次读取 CoCo 的全部内部组、App 测试人员与旧构建单独测试人员；发现非本人、外部组、公开链接、身份不匹配、重复构建号或 API 查询失败就停止。零测试者允许上传，后续仍须仅加入本人；自建组保持手动分发。
8. 上传模式会校验描述文件的 Team、Bundle ID、分发类型和有效期，创建临时钥匙串，生成签名的设备 Release Archive，再用 `testFlightInternalTestingOnly` 上传。结束时清理临时签名材料，不把证书、描述文件、API 私钥或签名归档上传为公开 artifact。
9. 进入第 7 节，等待 Apple 处理并核对合规信息、Internal Only 标记及所有接收人，再手动分发给本人。工作流成功不代表手机已收到或通过真机验收。

依据：[GitHub macOS 签名配置](https://docs.github.com/en/actions/how-tos/deploy/deploy-to-third-party-platforms/sign-xcode-applications)、[Apple API Token](https://developer.apple.com/documentation/appstoreconnectapi/generating-tokens-for-api-requests)、[Apple TestFlight 内部测试](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/)。

### 6.2 已有 Mac：Xcode 手动操作

第 5 节未满足时不要执行 Distribute。以下使用 Xcode 图形界面，不需要把任何 Apple 凭据交给聊天或写进仓库。

1. 在 Mac 获取 [CoCo 仓库的 ios/native-liquid-glass 分支](https://github.com/ChiZhang-805/CoCo/tree/ios/native-liquid-glass)，打开 `clients/ios/CoCo.xcodeproj`。原生视觉和交互验证使用 Xcode 26.6；其他 Xcode 版本先确认能构建设定的 iOS SDK。
2. 在 **Xcode → Settings → Accounts** 添加获准签名上传的开发者账号，由本人或获准员工自行完成登录及双重认证。
3. 在项目导航中选择工程，进入 **TARGETS → CoCo → Signing & Capabilities**。
4. 开启 **Automatically manage signing**，Team 核对为 `P9N6YYZ7Y9`，Bundle Identifier 为 `com.chizhang.cocobot`。
5. 在 **General** 核对 Display Name 为 CoCo，Version 按既定版本，Build 使用尚未上传过的构建号。当前源码起点是 `0.1.0 (1)`；如果后台已有该构建号，必须使用新的值，不能照抄 1。
6. 顶部 Scheme 选 **CoCo**，目标选 **Any iOS Device (arm64)** 或可归档的真实 iPhone 设备目标；不要拿现有模拟器 `.app` 上传。
7. 检查 **Product → Scheme → Edit Scheme → Archive** 的 Build Configuration 为 **Release**。不要把 `--ui-testing`、`--reset`、`--motion-preview` 等录屏测试参数带入日常测试启动。
8. 选择 **Product → Archive**，等待成功。失败时停在这里查看构建或签名错误，不把失败产物上传。
9. 在 **Window → Organizer → Archives** 选中这次 CoCo 归档，核对 App、版本、构建号和 Team。如提供 **Validate App**，先执行并处理报告的问题；验证通过只代表 Apple 的初步自动检查。
10. 点击 **Distribute App → TestFlight Internal Only**。若当前 Xcode 通过 Custom / App Store Connect 流程提供选项，选择 **TestFlight internal testing only**，并在最终摘要中确认内部限定标记。
11. 使用自动签名，复核上传摘要：CoCo、正确 Bundle ID、正确 Team、正确构建号。若向导反而要求新建未知 App 记录，回到第 4 节检查 Bundle ID，不临时创建一个默认全员可见的记录。
12. 点击上传/分发，等待明确成功；进入 App Store Connect 查看对应构建的处理状态。上传完成还不代表已分发给本人。

**操作结果：** CoCo 的新设备构建进入 App Store Connect，且标记为内部限定。此构建不能用于外部测试或 App Store 发布；将来需要外部测试时重新上传普通分发构建。Internal Only 限制的是分发类型，仍要执行第 7 节的人员检查。

依据：[Apple 归档和分发教程](https://developer.apple.com/tutorials/develop-in-swift/test-your-beta-app)；[Xcode 分发与 Validate App](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases)；[Internal Only 限制](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/)。

## 7 构建处理后只分发给本人

本次构建仅使用 Apple 系统文件保护、语音和文件接口，未引入自带加密算法或第三方加密依赖；参照 [Apple 加密文档要求](https://developer.apple.com/help/app-store-connect/reference/app-information/export-compliance-documentation-for-encryption/)，系统内置加密不需额外提交加密文档。本轮按实际依赖核对后，在 `Info.plist` 声明 `ITSAppUsesNonExemptEncryption=false`：网络使用系统 URLSession HTTPS，凭据存储使用系统 Keychain，文件使用系统保护；工程没有第三方加密 SDK 或自定义算法。该值指“不使用非豁免加密”，不表示没有 HTTPS 加密。Apple 文档允许在无需加密文档时通过 Info.plist 提供这一信息。后续引入新的加密 SDK、算法或协议必须重新判断。

1. 回到 **Apps → CoCo → TestFlight → iOS**，打开刚上传的构建号，等到处理完成。
2. 如显示 **Missing Compliance**，点击 **Manage**，依据本次二进制实际使用的加密功能回答问题或提交所需材料。不能因为是内部测试就跳过，也不要为了消除提示擅自将加密声明改成 false。
3. 查看该构建的 **Groups** 和 **Individual Testers**。在手动分发前，预期为空，或仅包含成员已核实为本人的默认组；不能出现 NAVA 测试人员或其他组成员。
4. 再打开 **CoCo - Personal → Testers**，确认只有本人一个账号。若第 5 节尚未能加人，此时仅加入本人。
5. 在 **CoCo - Personal** 点击 **Add Builds**，选择刚核对的构建并继续。
6. 在 **What to Test** 填入下方说明，再点击 **Add**。系统随后可向本人发送测试邀请/更新通知。
7. 返回该构建，再检查一次 Groups 与 Individual Testers：所有关联组和单独测试人员去重后，只有本人。再次确认外部测试和公开链接未启用。

可直接使用的英文测试说明：

> Private owner test. Sign in before entering CoCo. Check password and email-code sign-in, registration confirmation, sign-out and account separation. The chat menu is simplified; Profile keeps native grouped settings and getdronedream.com help links. Check model replies, unavailable-service drafts, attachments and relaunch recovery. Simulator regression is incomplete: verify typing after the system Save Password prompt, switching accounts and calendar handoff on your iPhone. Audio, notifications and real account access require device verification. No demo orders, simulated task progress, payments or robot execution.

**操作结果：** 构建已可由本人测试，实际接收人集合严格只有本人；NAVA 继续沿用其原分发。不要以“个人组里只有 1 人”替代对全部关联组的核对。

依据：[测试组添加构建](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/)；[构建测试人员与单独邀请](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-testers-to-builds/)；[出口合规信息](https://developer.apple.com/help/app-store-connect/test-a-beta-version/provide-export-compliance-information-for-beta-builds/)。

## 8 本人 iPhone 安装和验收

1. 在 iPhone 15 Plus 上安装或更新 Apple 的 TestFlight。
2. 本人打开邀请并接受，进入 TestFlight 的 CoCo 页面。核对名称及构建号，然后点 **Install**。
3. 首次打开 CoCo，核对输入框、浅深外观、侧栏和菜单；以实际系统版本及字号对照 [原生画框](design/README.md)。
4. 使用本人 DroneDream 账号登录，发送真实问题并核对模型回复；退出后应返回登录页，重新登录核对自己的消息与草稿恢复。注册等待邮件确认时不能进入工作区。
5. 检查系统大字号、Reduce Motion、附件选择和预览、拒绝麦克风后继续输入。模拟器测试使用独立网络测试服务；本人真实账号、邮件和模型回复需在真机验证。
6. 在 CoCo 的 TestFlight 页面提交反馈；确认 NAVA 仍可照常测试。完整测试人员的负向验收应由获准操作人员核查其自身后台只可访问 NAVA，不获取他人的密码来代登录。

**最终完成条件：** 本人成功安装并打开对应 CoCo 构建；CoCo 构建全部接收人仅本人；NAVA 原人员、原组和原构建保持正常。仅“上传成功”不足以标记整个流程完成。

## 9 常见问题与处理

| 问题 | 处理 |
| --- | --- |
| 无法保存 App 限制，或 Apps 没有管理入口 | 确认当前操作者权限，并检查被修改用户是否有全局角色/额外权限；先回第 3 节，不先上传 |
| CoCo 看不到本人可选账号 | 核对团队、本人 App 访问权和内部测试资格；不要导入整份 NAVA 名单来解决 |
| 没有 CoCo Bundle ID 可选 | 先核对同一 Team 的标识注册情况与最终 Bundle ID，再刷新 New App 页面；不使用 NAVA 的标识 |
| Signing requires a development team 或 profile 不匹配 | 在 CoCo target 选择正确 Team、确认 Bundle ID，再由 Xcode 管理对应签名；不复制 NAVA profile |
| 没有 Mac | 使用第 6.1 节云端流程并配置 CoCo 签名 Secrets；模拟器 `.app` 不能上传 |
| 构建号重复 | 为下一次上传设定新构建号并重新归档，不重传同一构建号 |
| 长时间 Processing 或 Failed | 查看该构建的处理错误/Apple 通知，按具体原因修正；没有成功处理前不添加测试人员来绕过 |
| 本人手机没有 CoCo | 按顺序检查团队与账号、邀请是否接受、构建是否完成处理及合规、本人组是否已关联构建、设备最低系统要求；不要扩大测试范围 |
| 发现误分发的 CoCo 构建 | 停止后续分发。打开 CoCo → TestFlight → iOS → 该构建 → **Expire Build**，阻止后续安装；随后修正权限、组和 Individual Testers，重新检查后才上传新构建。移出组不会即时收回旧构建，不能声称已远程抹除已安装副本 |

[Apple 停止测试构建](https://developer.apple.com/help/app-store-connect/test-a-beta-version/stop-testing-a-build/)说明 Expire Build 会阻止内部与外部测试人员安装该构建；[移出组说明](https://developer.apple.com/help/app-store-connect/test-a-beta-version/remove-testers-from-a-group/)说明原构建仍可能在到期前可访问。

## 10 后续更新重复哪些步骤

每次上传前重复第 3 节的权限范围核对和第 5 节的检查，再执行第 6 至第 8 节。只有 App 记录和 Bundle ID 初次创建不需要重复。测试人员、角色或自动分发设置一旦改变，应重新核对所有关联组，不能沿用上一次“仅本人”的结论。
