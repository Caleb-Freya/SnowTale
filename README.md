# ❄︎ SnowTale

![macOS](https://img.shields.io/badge/macOS-13.0%2B-blue?logo=apple)
![Architecture](https://img.shields.io/badge/Arch-Universal%20(Apple%20Silicon%20%2B%20Intel)-brightgreen)
![Tech](https://img.shields.io/badge/Built%20With-Swift%20%2B%20SpriteKit-orange?logo=swift)
![License](https://img.shields.io/badge/License-MIT-lightgrey)
[![GitHub Stars](https://img.shields.io/github/stars/Caleb-Freya/SnowTale?style=social)](https://github.com/Caleb-Freya/SnowTale/stargazers)

为你的 Mac 桌面带来一场温暖、可交互的冬日飘雪与细雨小世界。

> ⭐ 如果喜欢这个桌面小世界，欢迎顺手点亮右上角的 **Star** 给颗小星星呀～

无需复杂配置——在所有应用窗口与程序坞（Dock）上方飘雪或下起细雨，看暖系绘本风小动物在桌面散步互动，听温柔细雨白噪音或圣诞八音盒。

---

## 🚀 安装与部署

适用系统：**macOS 13.0 (Ventura) 及以上**（原生支持 **Apple Silicon M 系列**与 **Intel Mac**）。

### 方式一：直接下载 DMG 双击安装（推荐，不用开终端）

1. 点此直接下载最新版安装包：👉 [**SnowTale.dmg**](https://github.com/Caleb-Freya/SnowTale/releases/latest/download/SnowTale.dmg)（也可在右侧 [Releases](https://github.com/Caleb-Freya/SnowTale/releases/latest) 页面下载）。
2. 双击打开 `SnowTale.dmg`，将左侧 **`SnowTale.app`** 拖进右侧 **`Applications（应用程序）`** 文件夹即可。
3. 首次打开若 macOS 提示“无法验证开发者”，**右键点击 `SnowTale` → 选择「打开」**，或前往 **系统设置 → 隐私与安全性** 点击 **「仍要打开」**。

### 方式二：拉仓库一键源码部署

首次编译如未安装 Apple 命令行工具，请先运行 `xcode-select --install`，然后执行：

```sh
git clone https://github.com/Caleb-Freya/SnowTale.git
cd SnowTale
./install.sh
```

执行完会自动编译通用版 `SnowTale.app` 到 `~/Applications` 并直接启动！

> 仅想本地快速运行测试：
> ```sh
> ./build.sh
> ```
> 想打包成 DMG 安装包：
> ```sh
> ./make-dmg.sh
> ```

---

## ✨ 核心特性

- **🌦️ 独立天气系统（飘雪 / 细雨）**
  - **❄️ 飘雪模式**：三层景深柔光雪粒与六角冰晶雪花、星钻细闪、窗口顶边与 Dock 真实物理积雪、滚雪球、堆雪人、4 款涂装铲雪车清扫。
  - **🌧️ 细雨模式**：三层景深斜雨（随风向倾斜）、砸到窗口和 Dock 顶边溅起透明水花与檐角滴水、切入时积雪与雪人平滑融化、大雨柔和远雷微光。
  - **🎧 温柔细雨白噪音**：内置纯代码合成的无缝循环细雨白噪音，可独立开关，不与八音盒冲突。
  - **🔄 自然轮换**：可一键开启每 15 分钟自动在飘雪与细雨间悄悄切换。
- **🐾 暖系绘本风桌面伙伴团**
  - 西高地、银渐层、彩灯幼鹿、姜饼人、毛绒雪人、垂耳小兔子、Claw 小螃蟹自由增减。
  - 支持 Q 弹拖拽甩飞自动开降落伞、吸附屏幕侧壁、爬云梯、互砸雪球，还有双人热气球与窗口高空复古缆车。
- **🎄 彩灯、圣诞树、八音盒与壁炉屏保**
  - 顶部与窗口顶边呼吸闪烁彩灯串（4 套配色）、圣诞老人驯鹿雪橇撒礼盒、照片许愿圣诞树与流星雨。
  - 内置 5 首 CC-BY 4.0 正版圣诞原声曲目（支持导入本地 MP3 / M4A / WAV）与温馨圣诞木屋屏保。
- **🔒 完全离线、免权限贴合 Dock**
  - 零联网请求、零隐私采集；支持全屏自动避让、省电模式与一键开机自启。

---

## 🕹️ 使用说明

运行后屏幕右上角菜单栏会出现常驻雪花图标 **`❄︎`**：

- **左键点击 `❄︎`**：打开悬浮控制面板（切换飘雪/细雨、雨声、轮换、伙伴、彩灯、音乐与屏保）。
- **右键或双击 `❄︎`**：快速暂停或退出 SnowTale。

---

## 📁 目录结构

```text
.
├── install.sh                       # 一键编译安装到 ~/Applications 并启动
├── build.sh                         # 本地快速编译运行
├── make-app.sh                      # 通用二进制 .app 构建脚本
├── make-dmg.sh                      # DMG 安装包生成脚本
├── Sources/
│   ├── main.swift                   # 单实例锁与入口
│   ├── ConfigAndStats.swift         # 参数配置、天气模式、统计与 Dock 追踪
│   ├── WeatherHub.swift             # 独立天气状态中心与雨丝纹理
│   ├── SnowScene+Weather.swift      # 细雨物理、水花滴水、积雪融化与天气轮换
│   ├── RainAudio.swift              # 无缝循环细雨白噪音合成器
│   ├── Audio.swift                  # 钟琴铃声与圣诞八音盒播放器
│   ├── SnowPhysics.swift            # 雪花、雪球与积雪高度图
│   ├── SnowScene.swift              # 核心 SpriteKit 场景循环
│   ├── SnowScene+Festive.swift      # 彩灯、圣诞树、铲雪车与驯鹿雪橇
│   ├── SnowScene+Buddies.swift      # 桌面伙伴团动画与互动
│   ├── InteractiveHub.swift         # 互动状态中心
│   ├── SnowScene+InteractiveWorld.swift # 复古缆车、手动铲雪车与接空投
│   ├── SnowScene+InteractiveMagic.swift # 星钻细闪、热气球、照片树与流星雨
│   ├── Screensaver.swift            # 透明全屏窗与圣诞木屋屏保
│   ├── PanelUI.swift                # Bento 控制面板自定义控件
│   └── AppDelegate.swift            # 菜单栏控制中心与开机自启
└── assets/                          # 图标、屏保背景、音乐、伙伴与节日素材
```

---

## 📜 开源协议与鸣谢

- 基于 [MIT License](LICENSE) 开源。
- 原始桌面飘雪与物理框架源自 [zeyu-snowtale/SnowTale](https://github.com/zeyu-snowtale/SnowTale) 与 [yike-shi/WINTER_IS_COMING](https://github.com/yike-shi/WINTER_IS_COMING)。
- 内置 5 首圣诞原声曲目由 **Kevin MacLeod** ([incompetech.com](https://incompetech.com/)) 创作，基于 **CC BY 4.0** 许可使用。

---

✨ 觉得好玩的话，别忘了在页面右上角点一颗免费的 **⭐ Star**，你的小星星就是继续更新的动力！
