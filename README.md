# ROS2 Jazzy Docker 環境 - 部署與使用指南

完整的 ROS2 Jazzy Docker 開發環境，支援集中式依賴管理和 GUI 應用。

> 📚 **補充文檔**: [ROS2 Package 依賴管理指南](docs/DEPENDENCY_MANAGEMENT.md) - 詳細說明如何管理和持久化 package 依賴

---

## 📋 前置需求

### 必要軟體
- **Docker** (>= 20.10)
- **Docker Compose** (>= 1.29) 或 Docker Compose V2
- **X11** (Linux) 或 **XQuartz** (macOS) - 用於 GUI 應用

### Linux X11 設置
```bash
# 允許 Docker 訪問 X11
xhost +local:docker
```

### macOS XQuartz 設置
```bash
# 安裝 XQuartz
brew install --cask xquartz

# 啟動 XQuartz 並設置
# Preferences → Security → "Allow connections from network clients"
# 重啟 XQuartz

# 設置 DISPLAY
export DISPLAY=host.docker.internal:0
xhost +localhost
```

---

## 🚀 快速開始

### 一鍵啟動
```bash
cd /home/ros/.gemini/antigravity/ros2_test_ws

# Build Docker image
docker-compose build

# 啟動容器並進入
docker-compose up -d
docker-compose exec ros2_jazzy bash
```

進入容器後，ROS2 環境已自動載入，可直接使用 ROS2 指令。

---

## 📦 詳細部署步驟

### 1. 建立專案結構
```bash
cd /home/ros/.gemini/antigravity/ros2_test_ws

# 查看文件結構
tree -L 2
```

應包含：
```
ros2_test_ws/
├── Dockerfile
├── docker-compose.yml
├── apt-packages.txt
├── entrypoint.sh
├── .dockerignore
├── .gitignore
├── README.md
└── src/                 # ROS2 packages 放這裡
```

### 2. Build Docker Image
```bash
# 第一次 build（會花較長時間下載 base image）
docker-compose build

# 強制重新 build（修改 Dockerfile 或 apt-packages.txt 後）
docker-compose build --no-cache
```

### 3. 啟動容器
```bash
# 背景啟動
docker-compose up -d

# 查看容器狀態
docker-compose ps

# 查看容器 logs
docker-compose logs -f
```

### 4. 進入容器
```bash
# 方法 1：使用 docker-compose
docker-compose exec ros2_jazzy bash

# 方法 2：使用 docker
docker exec -it ros2_jazzy_dev bash
```

### 5. 驗證環境
進入容器後執行：
```bash
# 檢查 ROS2 版本
ros2 --version

# 檢查 ROS_DISTRO
echo $ROS_DISTRO

# 列出可用的 ROS2 packages
ros2 pkg list | head -n 10

# 測試 demo（按 Ctrl+C 停止）
ros2 run demo_nodes_cpp talker
```

---

## 🔧 依賴管理

### 新增 apt 套件

1. **編輯 `apt-packages.txt`**
   ```bash
   # 打開文件
   nano apt-packages.txt
   ```

2. **添加套件名稱**（每行一個）
   ```
   # 範例：添加 navigation2
   ros-jazzy-navigation2
   ros-jazzy-nav2-bringup
   
   # 範例：添加 gazebo
   ros-jazzy-gazebo-ros-pkgs
   
   # 範例：添加系統工具
   htop
   tmux
   ```

3. **重新 build image**
   ```bash
   docker-compose build
   docker-compose up -d
   ```

4. **驗證安裝**
   ```bash
   docker-compose exec ros2_jazzy bash -c "dpkg -l | grep navigation2"
   ```

### 新增 Python 套件

**方法 1：直接在容器內安裝**（臨時）
```bash
docker-compose exec ros2_jazzy bash
pip3 install numpy pandas
```

**方法 2：修改 Dockerfile**（永久）
```dockerfile
# 在 Dockerfile 中添加
RUN pip3 install --no-cache-dir \
    numpy \
    pandas \
    matplotlib
```

---

## 🛠️ ROS2 開發工作流程

### 1. 創建新 package

進入容器：
```bash
docker-compose exec ros2_jazzy bash
cd /root/ros2_ws/src

# Python package
ros2 pkg create --build-type ament_python my_package

# C++ package
ros2 pkg create --build-type ament_cmake my_cpp_package
```

**主機上編輯**：`./src/my_package` 會自動同步到容器

### 2. Build Workspace

```bash
# 在容器內
cd /root/ros2_ws
colcon build

# Build 特定 package
colcon build --packages-select my_package

# 並行 build
colcon build --parallel-workers 4
```

### 3. Source Workspace

```bash
source /root/ros2_ws/install/setup.bash

# 驗證
ros2 pkg list | grep my_package
```

**提示**：`entrypoint.sh` 會自動 source，重新進入容器後已載入。

### 4. 執行 Node

```bash
# 執行 Python node
ros2 run my_package node_name

# 使用 launch file
ros2 launch my_package launch_file.py
```

---

## 🧪 測試與除錯

### ROS2 內建測試工具

```bash
# 查看 topics
ros2 topic list
ros2 topic echo /topic_name

# 查看 nodes
ros2 node list
ros2 node info /node_name

# 查看 services
ros2 service list

# 查看參數
ros2 param list
```

### Python 單元測試

```bash
# 在 package 中執行 pytest
cd /root/ros2_ws/src/my_package
pytest

# 使用 colcon test
cd /root/ros2_ws
colcon test --packages-select my_package
colcon test-result --verbose
```

### GUI 應用測試

```bash
# 測試 rqt
rqt

# 測試 rviz2
rviz2

# 測試 gazebo（如果已安裝）
gazebo
```

---

## 🐳 容器管理

### 停止容器
```bash
docker-compose stop
```

### 重啟容器
```bash
docker-compose restart
```

### 刪除容器（保留 image）
```bash
docker-compose down
```

### 刪除容器和 image
```bash
docker-compose down --rmi all
```

### 清理 build 產物
```bash
# 在容器內
cd /root/ros2_ws
rm -rf build/ install/ log/

# 在主機上
rm -rf build/ install/ log/
```

### 查看容器資源使用
```bash
docker stats ros2_jazzy_dev
```

---

## 🔄 多終端機工作

### 方法 1：多個 exec
```bash
# Terminal 1
docker-compose exec ros2_jazzy bash

# Terminal 2
docker-compose exec ros2_jazzy bash

# Terminal 3
docker-compose exec ros2_jazzy bash
```

### 方法 2：使用 tmux（容器內）
```bash
docker-compose exec ros2_jazzy bash
tmux new -s ros2_dev

# Ctrl+B → C: 新視窗
# Ctrl+B → N: 下一個視窗
# Ctrl+B → D: 離開 tmux
```

---

## ⚠️ 故障排除

### 問題 1：GUI 應用無法顯示
**症狀**：`Error: cannot open display`

**解決**：
```bash
# Linux
xhost +local:docker
echo $DISPLAY

# macOS
export DISPLAY=host.docker.internal:0
xhost +localhost
```

### 問題 2：apt-packages.txt 修改不生效
**症狀**：新套件沒安裝

**解決**：
```bash
# 強制重新 build
docker-compose build --no-cache
```

### 問題 3：容器內無法訪問 USB 設備
**症狀**：`/dev/ttyUSB0` 找不到

**解決**：在 `docker-compose.yml` 添加：
```yaml
devices:
  - /dev/ttyUSB0:/dev/ttyUSB0
privileged: true  # 或給特定權限
```

### 問題 4：colcon build 失敗
**症狀**：依賴找不到

**解決**：
```bash
# 更新 rosdep
rosdep update

# 安裝依賴
cd /root/ros2_ws
rosdep install --from-paths src --ignore-src -r -y

# 重新 build
colcon build
```

### 問題 5：bash history 不保存
**症狀**：重啟容器後指令歷史消失

**解決**：確保 `docker_data/` 目錄已掛載
```bash
mkdir -p docker_data
docker-compose up -d
```

---

## 📖 常用指令速查

| 指令 | 說明 |
|------|------|
| `docker-compose build` | Build/rebuild image |
| `docker-compose up -d` | 背景啟動容器 |
| `docker-compose exec ros2_jazzy bash` | 進入容器 |
| `docker-compose stop` | 停止容器 |
| `docker-compose down` | 刪除容器 |
| `ros2 pkg create` | 創建 package |
| `colcon build` | Build workspace |
| `source install/setup.bash` | 載入 workspace |
| `ros2 run <pkg> <node>` | 執行 node |
| `ros2 topic list` | 列出 topics |

---

## 📚 進階使用

### 多 ROS_DOMAIN_ID 隔離
編輯 `docker-compose.yml`：
```yaml
environment:
  - ROS_DOMAIN_ID=42  # 改成不同的 ID
```

### 使用 GPU（NVIDIA）
安裝 nvidia-docker2，然後修改 `docker-compose.yml`：
```yaml
services:
  ros2_jazzy:
    runtime: nvidia
    environment:
      - NVIDIA_VISIBLE_DEVICES=all
      - NVIDIA_DRIVER_CAPABILITIES=all
```

### 網路橋接模式
修改 `docker-compose.yml`：
```yaml
network_mode: bridge
ports:
  - "11311:11311"  # ROS master
```

---

## 🤝 貢獻與擴展

### 文件結構說明
- `Dockerfile`：定義 image 構建
- `docker-compose.yml`：定義容器配置
- `apt-packages.txt`：集中管理 apt 依賴
- `entrypoint.sh`：容器啟動腳本
- `src/`：放置 ROS2 packages（主機與容器同步）
- `docker_data/`：持久化數據（bash history 等）

### 添加新功能
1. Fork 專案
2. 修改配置文件
3. 測試驗證
4. 提交 PR

---

## 📞 支援

遇到問題？
1. 查看 [ROS2 Jazzy 官方文檔](https://docs.ros.org/en/jazzy/)
2. 檢查 [Docker 官方文檔](https://docs.docker.com/)
3. 查看容器 logs：`docker-compose logs`

---

**版本**: 1.0.0  
**更新**: 2026-02-10  
**ROS2 Distro**: Jazzy  
**Base Image**: `ros:jazzy-ros-base`
