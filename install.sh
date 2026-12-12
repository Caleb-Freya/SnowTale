#!/bin/zsh
# SnowTale 一键编译安装并启动脚本（macOS 13.0+，Apple Silicon + Intel 通用）
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v swiftc >/dev/null 2>&1; then
    echo "未检测到 Apple 命令行工具（swiftc）。请先运行："
    echo "  xcode-select --install"
    echo "安装完成后重新运行 ./install.sh 即可。"
    exit 1
fi

echo "❄️  正在编译打包 SnowTale.app 到 ~/Applications ..."
zsh make-app.sh "$HOME/Applications"

APP="$HOME/Applications/SnowTale.app"
pkill -x WinterIsComing 2>/dev/null || true
sleep 0.3
xattr -cr "$APP" >/dev/null 2>&1 || true
open "$APP"

echo "✨ 部署完成！SnowTale 已启动，请点击屏幕右上角菜单栏的 ❄︎ 图标打开控制面板。"
