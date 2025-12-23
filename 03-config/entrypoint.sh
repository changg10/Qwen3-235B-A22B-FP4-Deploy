#!/bin/bash
#!/bin/bash
# =================================================================
# Script Name: entrypoint.sh
# Description: DGX Spark 环境 容器入口脚本，配置并启动 SSH 服务
# Version:     v1.0
# Author:      昌国庆 (Leadtek)
# Date:        2025-12-23
# =================================================================

set -e



SSH_PORT="${SSH_PORT:-2233}"

# --- [修改点 1] 删除了 apt-get install 代码 ---
# 我们假设 SSH 服务已经在镜像里装好了
mkdir -p /var/run/sshd

# --- [保留] 密钥配置逻辑 (必须在运行时做，因为涉及到挂载) ---
echo "正在配置 SSH..."
if [ -d "/tmp/.ssh" ]; then
    cp -R /tmp/.ssh /root/
    chown -R $USER: /root/.ssh
    chmod 700 /root/.ssh
    chmod 600 /root/.ssh/*
    if compgen -G "/root/.ssh/*.pub" > /dev/null; then
        chmod 644 /root/.ssh/*.pub
    fi
fi

# --- [保留] SSH 配置文件修改 ---
sed -i.bak \
    -e 's/^#\?\s*PermitRootLogin\s.*/PermitRootLogin yes/' \
    -e 's/^#\?\s*PubkeyAuthentication\s.*/PubkeyAuthentication yes/' \
    -e 's/^#\?\s*Port\s\+22\s*$/Port '$SSH_PORT'/' \
    /etc/ssh/sshd_config

echo "root:root" | chpasswd

mkdir -p /etc/ssh/ssh_config.d
printf '\nHost *\n    StrictHostKeyChecking no\n    Port %s\n    UserKnownHostsFile=/dev/null\n' "$SSH_PORT" > /etc/ssh/ssh_config.d/trt-llm.conf && \
    chmod 600 /etc/ssh/ssh_config.d/trt-llm.conf

sed 's@session\\s*required\\s*pam_loginuid.so@session optional pam_loginuid.so@g' -i /etc/pam.d/sshd

echo "Starting SSHD..."
exec /usr/sbin/sshd -D
