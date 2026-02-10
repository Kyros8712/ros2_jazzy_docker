# ROS2 Jazzy Docker Environment
FROM ros:jazzy-ros-base

# 設置環境變數
ENV DEBIAN_FRONTEND=noninteractive
ENV ROS_DISTRO=jazzy
ENV WORKSPACE=/root/ros2_ws

# 複製依賴清單
COPY apt-packages.txt /tmp/apt-packages.txt
COPY requirements.txt /tmp/requirements.txt


# 更新並安裝系統依賴
RUN apt-get update && \
    # 安裝基礎工具
    apt-get install -y \
    curl \
    wget \
    git \
    vim \
    nano \
    python3-pip \
    && \
    # 從文件安裝額外的 apt 套件（過濾掉註解和空行）
    if [ -f /tmp/apt-packages.txt ]; then \
        grep -v '^#' /tmp/apt-packages.txt | grep -v '^$' | xargs -r apt-get install -y; \
    fi && \
    # 清理快取
    rm -rf /var/lib/apt/lists/* && \
    apt-get clean

# 安裝 Python 依賴
RUN if [ -f /tmp/requirements.txt ]; then \
        pip3 install --no-cache-dir -r /tmp/requirements.txt; \
    fi



# 安裝 ROS2 開發工具
RUN apt-get update && \
    apt-get install -y \
    ros-${ROS_DISTRO}-ament-cmake \
    ros-${ROS_DISTRO}-ament-cmake-python \
    python3-colcon-common-extensions \
    python3-rosdep \
    && \
    rm -rf /var/lib/apt/lists/* && \
    apt-get clean

# 初始化 rosdep（如果尚未初始化）
RUN if [ ! -f /etc/ros/rosdep/sources.list.d/20-default.list ]; then \
        rosdep init; \
    fi && \
    rosdep update

# 創建工作空間
RUN mkdir -p ${WORKSPACE}/src

# 設置工作目錄
WORKDIR ${WORKSPACE}

# 複製 entrypoint 腳本
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# 設置 entrypoint
ENTRYPOINT ["/entrypoint.sh"]
CMD ["bash"]
