# 基础镜像
FROM nvcr.io/nvidia/tensorrt-llm/release:1.0.0rc3

# [核心优化] 在构建阶段安装 SSH，这样启动时就不用下载了
RUN apt-get update && \
    apt-get install -y openssh-server && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*
