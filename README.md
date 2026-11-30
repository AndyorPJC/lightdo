# LightDo · 轻待办

> Light + Todo —— 轻量、离线、个人使用的待办清单，带桌面小组件。

目标设备：**iPhone 13 Pro / iOS 15.6.1**，通过 **TrollStore** 永久安装，无需开发者账号、不会 7 天过期。

---

## 当前状态：v0.2 待办功能

编译 → 签名 → 安装 → App Group → 扩展注册这条链路已在 v0.1 用最小代码验证通过，现在替换成真正的待办功能。

```
GitHub Actions 编译 → 注入 entitlements → 出 unsigned IPA
      → TrollStore 永久签名安装 → App Group 共享容器 → 扩展被系统注册
```

这条链路任何一环断掉都是**静默失败**（没有报错，只是小组件显示 0、或者加不到桌面），所以先单独验证过。踩到的坑记录在下面的「TrollStore 下的一个隐蔽坑」。

---

## 界面说明

单页三块：顶部标题、待办列表、底部输入框。

| 操作 | 方式 |
|---|---|
| 添加 | 底部输入框输入，回车或点右侧 ↑ |
| 标记完成 / 取消 | 点击整行任意位置 |
| 删除 | 左滑整行出现删除（可滑到底直接删） |
| 撤销删除 | 底部提示条「撤销」，4 秒内有效 |
| 已完成 | 列表底部，可折叠 |

配色取自微软 Todo 的官方色板（浅色 `#FAF9F8` / `#FFFFFF` / `#EDEBE9`，深色 `#1B1A19` / `#252423` / `#3B3A39`），全局只保留一个强调色 `#2564CF`，其余靠留白、字重和发丝线建立层级。

小组件：**小尺寸**显示待办数量 + 最近两条；**中尺寸**右上角大号数字 + 前 3 条。
底色每天自动换一种低饱和纯色（7 色轮换），文字固定深色保证对比度。
iOS 15 的小组件不支持交互，点击只能打开 App。

App 图标为蓝色渐变 + 白色对勾，由脚本生成全套尺寸，源文件在 `Resources/Assets.xcassets`。

---

## 目录结构

```
.
├── project.yml                  # XcodeGen 工程描述（真正的「工程文件」）
├── Sources/                     # 主 App
│   ├── LightDoApp.swift
│   └── ContentView.swift
├── Widget/                      # 小组件扩展
│   ├── LightDoWidgetBundle.swift
│   └── LightDoWidget.swift
├── Shared/                      # App 与小组件共用
│   ├── TodoModels.swift         # 数据模型
│   ├── SharedFiles.swift        # App Group 内 JSON 读写
│   └── Theme.swift              # 配色
├── Packaging/                   # 不参与编译，仅供 CI 打包
│   ├── App-Info.plist
│   ├── Widget-Info.plist
│   ├── App.entitlements
│   └── Widget.entitlements
└── .github/workflows/ios.yml    # 构建流水线
```

`.xcodeproj` 由 CI 中的 `xcodegen generate` 生成，**不入库**，也不用手写。
这样在没有 Mac 的环境里，工程配置依然可读、可 review、可回滚。

---

## 构建

push 到 `main` 即触发，或在 Actions 页面手动 `Run workflow`。

产物：`LightDo.ipa`（Actions → 运行详情 → Artifacts → `LightDo-unsigned-ipa.zip`）。

日志里会打印实际写入的 entitlements，这是判断注入是否成功的第一现场：

```
===== App entitlements =====
"com.apple.security.application-groups" => ["group.com.andypjc.lightdo"]

===== Widget entitlements: .../LightDoWidget.appex =====
"com.apple.security.application-groups" => ["group.com.andypjc.lightdo"]
"com.apple.security.app-sandbox" => true
```

两段都有 App Group，才算注入成功。

---

## 安装

1. 下载 artifact zip，解压得到 `LightDo.ipa`
2. 传到 iPhone（iCloud 网页版 / 邮件附件 / LocalSend 均可）
3. 「文件」里长按 IPA → 共享 → **TrollStore**；或 TrollStore 右上角 `+` 选择该文件
4. **先打开一次 App**（让系统注册扩展），再回桌面添加小组件

---

## 验收清单

1. 打开 App，状态行是**绿色**
2. 连点 `+` 到 5
3. 回桌面长按空白 → `+` → 搜索「轻待办」→ 添加小组件 → 显示 5
4. 再进 App 改成 9 → 回桌面，小组件变成 9（通常 1~2 秒）
5. 点小组件 → 打开 App

---

## 排错

| 现象 | 最可能的原因 | 处理 |
|---|---|---|
| 安装失败 / 闪退 | TrollStore 未装 `ldid` | TrollStore → Settings → `Install ldid` |
| 小组件库搜不到「轻待办」 | `.appex` 未注册（entitlements 缺失或 plist 有误） | 看 Actions 日志的两段 entitlements；TrollStore 里 `Reload Icon Cache`；重启 |
| 小组件显示「等待同步」 | 扩展读不到共享容器（App Group 未注入，或 TrollStore 容器错配，见下节） | 确认 Actions 日志里 `.appex` 同时有 `application-groups` 与 `container-required` |
| 数字不同步 | 刷新预算限制 | 已调 `reloadAllTimelines()`，等 1~2 秒；仍不行就重开 App |

---

## TrollStore 下的一个隐蔽坑：`container-required`

这是本项目踩过最贵的一个坑，记录在此以免重犯。

**现象**：主 App 一切正常（App Group 绿色、计数能改），小组件也能加载和渲染，但读到的永远是 0，且没有任何报错。

**原因**：TrollStore 使用 `com.icraze.gtatracker` 的证书完成 CoreTrust 绕过，并用它为所有二进制签名。iOS 给**扩展**分配沙盒容器时会参考签名证书身份，于是把小组件的容器错分到：

```
/var/mobile/Containers/Data/PluginKitPlugin/com.icraze.gtatracker   （iOS 15/16）
/var/mobile/Containers/Data/Application/com.icraze.gtatracker       （iOS 14/17）
```

小组件因此活在一个「错误的沙盒」里：`containerURL(forSecurityApplicationGroupIdentifier:)` 并不返回 nil，但指向的不是主 App 写入的那个容器，数据读不到，静默落回 0。

**修复**：给 `.appex` 单独加一条 entitlement，声明它自己的容器 id：

```xml
<key>com.apple.private.security.container-required</key>
<string>com.andypjc.lightdo.widget</string>
```

两个关键约束：

1. **只能加在 `.appex` 上**。主 App 加了会失去沙盒。
2. 值必须**等于扩展的 bundle identifier**。所以 CI 里没有硬编码，而是用编译产物中真实的 `CFBundleIdentifier` 覆盖，并在签名后校验，不一致直接让构建失败。

来源：[opa334/TrollStore#873](https://github.com/opa334/TrollStore/issues/873)（作者本人确认）。

### 改完扩展后必须重启或移除重加

entitlements 是在**进程启动时**由内核读取并固化的。覆盖安装只替换了磁盘上的二进制，已经在运行的小组件扩展进程仍然持有旧的沙盒配置，WidgetKit 也会继续渲染旧快照——于是你看到的是旧行为，很容易误判成「修复没生效」。

改完 `.appex` 之后，必须做下面任一件事：

1. 移除小组件，再重新添加
2. 重启手机

本项目第一次修复「看起来没生效」，就是因为漏了这一步。

### 为什么同时把存储改成了文件

`UserDefaults(suiteName:)` 在容器不可用时不报错，而是静默回退到本进程私有域——把「容器错了」伪装成「数据是 0」，极难排查。改成直接读写 App Group 容器里的 JSON 文件后，容器或文件不存在都显式返回 nil，界面才能区分「没有数据」和「数据就是 0」。

---

## 改 Bundle ID / App Group

三处必须同时改成同一个值：

1. `Shared/SharedStore.swift` → `appGroup`
2. `Packaging/App.entitlements` → `com.apple.security.application-groups`
3. `Packaging/Widget.entitlements` → `com.apple.security.application-groups`

另外 `project.yml` 里两个 `PRODUCT_BUNDLE_IDENTIFIER` 也要一并修改。

> TrollStore 安装时 App Group 不需要在 Apple 开发者后台注册，但**三处字符串必须一致**，否则容器对不上，数据就是不通。

---

## iOS 15.6.1 的能力边界

| 能力 | 状态 | 说明 |
|---|---|---|
| 小组件展示内容 | ✅ | small 约 1~3 条，medium 可多条 |
| 点击小组件打开 App | ✅ | 靠 `widgetURL` 或默认跳转 |
| 桌面直接勾选完成 | ❌ | 交互式小组件是 iOS 17+ 的能力 |
| 刷新频率 | 有限 | 约 40~70 次/天，靠 App 内主动 `reloadAllTimelines()` 保证及时性 |

因此正式版的产品设计是：**点小组件 → 打开 App → 直接定位到那条待办**，用减少操作步数来弥补「不能在桌面直接勾选」。

---

## 路线图

- **v0.1** 链路验证：计数 + App Group + 小组件 ✅ 当前
- **v0.2** 待办核心：列表 / 添加 / 删除 / 勾选，App Group 持久化
- **v0.3** 小组件展示待办：small 显示 1 条、medium 显示 3~5 条，点击定位
- **v0.4** 细节打磨：深色模式、长文本、空状态、撤销删除

---

## 许可证

见 [LICENSE](./LICENSE)。
