#!/bin/bash
set -e

# Source ROS2 環境
source /opt/ros/${ROS_DISTRO}/setup.bash

# 自動安裝 workspace 的依賴（若 src 目錄存在且不為空）
if [ -d "${WORKSPACE}/src" ] && [ "$(ls -A ${WORKSPACE}/src)" ]; then
    echo "=== 正在檢查 Package 依賴項目 (rosdep) ==="
    cd ${WORKSPACE}
    # 僅在有變動或必要時執行，避免啟動過慢
    rosdep install --from-paths src --ignore-src -r -y || echo "警告: rosdep 安裝過程中出現部分錯誤，請手動檢查。"
    echo "=== 依賴項目檢查完成 ==="
fi

# 如果工作空間已經 build，也 source 它
if [ -f "${WORKSPACE}/install/setup.bash" ]; then
    source "${WORKSPACE}/install/setup.bash"
    echo "✓ 已載入 ROS2 工作空間環境"
fi

# 顯示當前 ROS 環境信息
echo "========================================="
echo "ROS2 Jazzy 開發環境已就緒"
echo "========================================="
echo "ROS_DISTRO: ${ROS_DISTRO}"
echo "WORKSPACE: ${WORKSPACE}"
echo "========================================="

# 執行傳入的命令
exec "$@"
