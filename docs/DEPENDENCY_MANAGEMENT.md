# ROS2 Package 依賴管理指南

本文檔說明如何在 Docker 環境中管理 ROS2 package 的依賴項目。

---

## 問題：依賴持久性

### 容器重啟 vs 重新創建

| 操作 | 指令 | 依賴是否保留 |
|------|------|-------------|
| **重啟容器** | `docker compose restart` 或 `stop` + `start` | ✅ 保留 |
| **重新創建** | `docker compose down` + `up` | ❌ 丟失 |

**原因**：
- 重啟容器只是停止和啟動進程，容器文件系統不變
- 重新創建會刪除容器並從 image 重新建立，所有容器內安裝的套件都會丟失

---

## 解決方案

### 方案 1：更新 Dockerfile（推薦用於生產環境）

將依賴固化到 Docker image 中。

#### 操作步驟

1. **編輯 `apt-packages.txt`**
   ```bash
   # 添加 ROS2 系統依賴
   ros-jazzy-navigation2
   ros-jazzy-nav2-bringup
   ros-jazzy-slam-toolbox
   ros-jazzy-cv-bridge
   ```

2. **重新 build image**
   ```bash
   docker compose build
   docker compose up -d
   ```

3. **驗證安裝**
   ```bash
   docker compose exec ros2_jazzy bash -c "ros2 pkg list | grep navigation2"
   ```

#### 優點
- ✅ 永久保存在 image
- ✅ 環境一致性高
- ✅ 任何時候重新創建容器都有依賴

#### 缺點
- ⚠️ 每次修改需要重新 build（耗時）
- ⚠️ 適合穩定的依賴，不適合頻繁變動

#### 適用場景
- 專案依賴已確定
- 準備部署或分享環境
- CI/CD pipeline

---

### 方案 2：自動 rosdep 安裝（推薦用於開發階段）

容器啟動時自動掃描並安裝依賴。

#### 配置方式

修改 [entrypoint.sh](file:///home/ros/.gemini/antigravity/ros2_test_ws/entrypoint.sh)：

```bash
#!/bin/bash
set -e

# Source ROS2 環境
source /opt/ros/${ROS_DISTRO}/setup.bash

# 自動安裝 workspace 的依賴
if [ -d "${WORKSPACE}/src" ] && [ "$(ls -A ${WORKSPACE}/src)" ]; then
    echo "=== Checking for package dependencies ==="
    cd ${WORKSPACE}
    rosdep install --from-paths src --ignore-src -r -y || true
    echo "=== Dependencies check complete ==="
fi

# Source workspace（如果已 build）
if [ -f "${WORKSPACE}/install/setup.bash" ]; then
    source "${WORKSPACE}/install/setup.bash"
    echo "✓ ROS2 workspace sourced"
fi

# 顯示環境信息
echo "========================================="
echo "ROS2 Jazzy Development Environment"
echo "========================================="
echo "ROS_DISTRO: ${ROS_DISTRO}"
echo "WORKSPACE: ${WORKSPACE}"
echo "========================================="

# 執行傳入的命令
exec "$@"
```

#### 使用方式

1. **在 package.xml 中聲明依賴**
   ```xml
   <depend>rclcpp</depend>
   <depend>std_msgs</depend>
   <depend>sensor_msgs</depend>
   <depend>cv_bridge</depend>
   ```

2. **重啟容器自動安裝**
   ```bash
   docker compose restart
   # 或
   docker compose up -d
   ```

3. **容器啟動時會自動執行 rosdep install**

#### 優點
- ✅ 自動化，無需手動管理
- ✅ 適合頻繁修改依賴的開發階段
- ✅ 根據 package.xml 自動判斷需要的依賴

#### 缺點
- ⚠️ 每次啟動容器會執行檢查（稍慢）
- ⚠️ 網路問題可能導致安裝失敗

#### 適用場景
- 開發階段，依賴經常變動
- 多人協作，各自有不同的 packages
- 快速原型開發

---

### 方案 3：保持容器運行（簡單但有限制）

避免 `docker compose down`，只使用 `restart`。

#### 操作方式

```bash
# 停止容器（不刪除）
docker compose stop

# 重啟容器（保留所有修改）
docker compose start

# 或直接重啟
docker compose restart
```

#### 手動安裝依賴
```bash
# 進入容器
docker compose exec ros2_jazzy bash

# 安裝系統依賴
apt update
apt install -y ros-jazzy-navigation2

# 或使用 rosdep
cd /root/ros2_ws
rosdep install --from-paths src --ignore-src -r -y
```

#### 優點
- ✅ 簡單直接
- ✅ 無需重新 build

#### 缺點
- ⚠️ 容器刪除後所有修改丟失
- ⚠️ 環境不可複製
- ⚠️ 不適合團隊協作

#### 適用場景
- 臨時測試
- 個人學習環境

---

## 最佳實踐建議

### 開發階段流程

1. **使用方案 2（自動 rosdep）**
   - 在 package.xml 中正確聲明所有依賴
   - 容器啟動時自動安裝

2. **快速迭代**
   ```bash
   # 添加新 package 或修改依賴後
   docker compose restart
   
   # 進入容器繼續開發
   docker compose exec ros2_jazzy bash
   cd /root/ros2_ws
   colcon build
   ```

3. **定期檢查**
   ```bash
   # 列出當前安裝的依賴
   rosdep check --from-paths src --ignore-src
   ```

### 穩定後流程

1. **整理依賴清單**
   ```bash
   # 列出所有需要的 ROS2 packages
   rosdep keys src/ | grep ros-jazzy
   ```

2. **更新 `apt-packages.txt`**
   ```
   ros-jazzy-navigation2
   ros-jazzy-slam-toolbox
   ros-jazzy-cv-bridge
   # ... 其他依賴
   ```

3. **固化到 image**
   ```bash
   docker compose build
   docker compose up -d
   ```

4. **驗證環境**
   ```bash
   # 測試所有功能正常
   docker compose exec ros2_jazzy bash -c \
     "source /root/ros2_ws/install/setup.bash && \
      ros2 launch my_package my_launch.py"
   ```

---

## 常見場景示例

### 場景 1：添加 Navigation2

**方法 A（開發）**：
```bash
# 在 package.xml 添加
<depend>nav2_bringup</depend>
<depend>nav2_msgs</depend>

# 重啟容器自動安裝
docker compose restart
```

**方法 B（生產）**：
```bash
# 編輯 apt-packages.txt
echo "ros-jazzy-navigation2" >> apt-packages.txt
echo "ros-jazzy-nav2-bringup" >> apt-packages.txt

# Build
docker compose build
docker compose up -d
```

### 場景 2：添加 OpenCV 支援

```bash
# apt-packages.txt
ros-jazzy-cv-bridge
ros-jazzy-vision-opencv
libopencv-dev

# Build
docker compose build
```

### 場景 3：Python 依賴（非 ROS2）

**修改 Dockerfile**：
```dockerfile
# 在 Dockerfile 中添加
RUN pip3 install --no-cache-dir \
    numpy \
    opencv-python \
    pyserial \
    pyyaml
```

---

## 故障排除

### 問題 1：rosdep 找不到依賴

**症狀**：
```
ERROR: the following packages/stacks could not have their rosdep keys resolved
```

**解決**：
```bash
# 更新 rosdep 資料庫
docker compose exec ros2_jazzy bash -c "rosdep update"

# 重新嘗試安裝
docker compose exec ros2_jazzy bash -c \
  "cd /root/ros2_ws && rosdep install --from-paths src --ignore-src -r -y"
```

### 問題 2：容器啟動慢

**原因**：自動 rosdep 每次都掃描

**解決**：
- 開發階段可接受
- 穩定後改用方案 1 固化依賴

### 問題 3：依賴安裝失敗

**檢查**：
```bash
# 進入容器手動測試
docker compose exec ros2_jazzy bash

# 更新 apt
apt update

# 嘗試安裝
apt install -y ros-jazzy-package-name
```

---

## 總結對比

| 方案 | 持久性 | 速度 | 適用階段 | 複雜度 |
|------|--------|------|----------|--------|
| 方案 1: Dockerfile | ⭐⭐⭐ | ⭐⭐ | 生產 | ⭐⭐ |
| 方案 2: rosdep | ⭐⭐ | ⭐⭐⭐ | 開發 | ⭐⭐⭐ |
| 方案 3: 手動安裝 | ⭐ | ⭐⭐⭐ | 測試 | ⭐ |

**推薦組合**：
- 開發時使用方案 2（自動 rosdep）
- 穩定後使用方案 1（Dockerfile + apt-packages.txt）
- 臨時測試使用方案 3
