#!/bin/bash
# 03_launch_service.sh

# --- 自动路径探测 ---
SCRIPT_PATH=$(readlink -f "$0")
SCRIPT_DIR=$(dirname "$SCRIPT_PATH")
PROJECT_ROOT=$(dirname "$SCRIPT_DIR")

CONTAINER_NAME="trtllm-multinode"
MODEL_PATH_IN_CONTAINER="/model"
CONFIG_PATH_IN_CONTAINER="/etc/extra-llm-api-config.yml" 
TP_SIZE=2 

#  检查容器
if [ ! "$(docker ps -q -f name=$CONTAINER_NAME)" ]; then
    echo "错误: 容器未运行，请先执行 02_start_container.sh"
    exit 1
fi



#  启动服务
echo "=== 正在拉起分布式推理服务 (TP=$TP_SIZE) ==="
echo "配置文件: $CONFIG_PATH_IN_CONTAINER"

docker exec \
  -e MODEL="$MODEL_PATH_IN_CONTAINER" \
  -e TP_SIZE=$TP_SIZE \
  -e CONFIG_PATH=$CONFIG_PATH_IN_CONTAINER \
  -it $CONTAINER_NAME bash -c '
    mpirun trtllm-llmapi-launch trtllm-serve $MODEL \
      --tp_size $TP_SIZE \
      --trust_remote_code \
      --backend pytorch \
      --max_num_tokens 32768 \
      --max_batch_size 4 \
      --extra_llm_api_options $CONFIG_PATH \
      --host 0.0.0.0 \
      --port 8355'