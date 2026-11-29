# LightDo · 轻待办

> Light + Todo —— 轻量、离线、个人使用的待办清单，带桌面小组件。

目标设备：**iPhone 13 Pro / iOS 15.6.1**，通过 **TrollStore** 永久安装，无需开发者账号、不会 7 天过期。

---

## 当前状态：v0.1 链路验证版

这个版本**故意只做一个计数器**，不是半成品，而是刻意为之。

iOS 小组件真正的难点不在界面，而在下面这条链路：

```
GitHub Actions 编译 → 注入 entitlements → 出 unsigned IPA
      → TrollStore 永久签名安装 → App Group 共享容器 → 扩展被系统注册
```

任何一环断掉，表现都是**静默失败**：没有报错，只是小组件加不到桌面、或者数字永远不更新。
所以先用最小的代码把链路跑通，再往里面填业务逻辑。

v0.1 验收通过后，v0.2 直接在这套骨架上替换数据层和界面，签名/打包部分完全不用再动。

---

## 界面说明

打开 App 会看到一个大数字和两个加减按钮，下面有一行**状态自检**：

| 显示 | 含义 |
|---|---|
| 🟢 App Group 已生效 | 共享容器创建成功，小组件可以读到数据 |
| 🔴 App Group 未生效 | entitlement 没注入成功，小组件一定拿不到数据 |

这一行是整个 demo 的核心——它把「猜」变成了「看」。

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
│   └── SharedStore.swift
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
| 小组件恒为 0，App 里却是 5 | App Group 未生效 | App 里是否红点？检查三处字符串是否完全一致 |
| 数字不同步 | 刷新预算限制 | 已调 `reloadAllTimelines()`，等 1~2 秒；仍不行就重开 App |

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
