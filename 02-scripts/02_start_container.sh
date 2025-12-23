#!/bin/bash
# =================================================================
# Script Name: 02_start_container.sh
# Description: DGX Spark 环境 容器启动脚本
# Version:     v1.0
# Author:      昌国庆 (Leadtek)
# Date:        2025-12-23
# =================================================================
set -e

# --- 自动路径探测 ---
SCRIPT_PATH=$(readlink -f "$0")
SCRIPT_DIR=$(dirname "$SCRIPT_PATH")
PROJECT_ROOT=$(dirname "$SCRIPT_DIR")

# --- [修改点] 基础配置 ---
# 1. 使用我们构建好的本地镜像，不再用原始镜像
IMAGE_NAME="local/trtllm-ssh:v1"
CONTAINER_NAME="trtllm-multinode"
MODEL_DIR_NAME="Qwen3-235B-A22B-FP4" 
MODEL_LOCAL_PATH="${PROJECT_ROOT}/01-models/${MODEL_DIR_NAME}"
HOSTFILE_LOCAL="${PROJECT_ROOT}/03-config/openmpi-hostfile"
CONFIG_LOCAL="${PROJECT_ROOT}/03-config/extra-llm-api-config.yml"
# 2. 指向本地脚本路径
ENTRYPOINT_LOCAL="${PROJECT_ROOT}/03-config/entrypoint.sh"

# 网卡配置
NET_INTERFACE="enp1s0f0np0,enp1s0f1np1"

# --- 检查路径 ---
if [ ! -f "$HOSTFILE_LOCAL" ]; then echo "错误: 缺 Hostfile"; exit 1; fi
if [ ! -f "$CONFIG_LOCAL" ]; then echo "错误: 缺 Config"; exit 1; fi
if [ ! -d "$MODEL_LOCAL_PATH" ]; then echo "错误: 缺 Model"; exit 1; fi
if [ ! -f "$ENTRYPOINT_LOCAL" ]; then echo "错误: 缺启动脚本 $ENTRYPOINT_LOCAL"; exit 1; fi

echo "启动容器 (本地模式)..."

# --- [修改点] Docker Run 命令 ---
docker run -d --rm \
  --name $CONTAINER_NAME \
  --gpus '"device=all"' \
  --network host \
  --ulimit memlock=-1 \
  --ulimit stack=67108864 \
  --device /dev/infiniband:/dev/infiniband \
  -e UCX_NET_DEVICES="$NET_INTERFACE" \
  -e NCCL_SOCKET_IFNAME="$NET_INTERFACE" \
  -e OMPI_MCA_btl_tcp_if_include="$NET_INTERFACE" \
  -e OMPI_MCA_orte_default_hostfile="/etc/openmpi-hostfile" \
  -e OMPI_MCA_rmaps_ppr_n_pernode="1" \
  -e OMPI_ALLOW_RUN_AS_ROOT="1" \
  -e OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="1" \
  -v "$MODEL_LOCAL_PATH":/model/Qwen3-235B-A22B-FP4 \
  -v ~/.ssh:/tmp/.ssh:ro \
  -v "$HOSTFILE_LOCAL":/etc/openmpi-hostfile \
  -v "$CONFIG_LOCAL":/etc/extra-llm-api-config.yml \
  -v "$ENTRYPOINT_LOCAL":/opt/entrypoint.sh \
  $IMAGE_NAME \
  bash /opt/entrypoint.sh  # 直接运行挂载进去的脚本，不再 curl

echo "容器已启动。"