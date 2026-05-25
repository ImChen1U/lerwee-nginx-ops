#!/bin/bash
#===============================================================================
# 乐维实训环境 - 50人 Nginx 实训环境初始化脚本
# 
# 每个学生分配:
#   - 独立端口 (10001 ~ 10050)
#   - 独立配置文件 (/itops/nginx/conf/vhost/student_XX.conf)
#   - 独立网页目录 (/itops/nginx/html/student_XX/)
#   - 独立的 ngx_status (/ngx_status)
#
# 使用方法:
#   ./init_students.sh          # 初始化50个学生环境
#   ./init_students.sh clean    # 清除所有学生环境
#   ./init_students.sh status   # 查看状态
#===============================================================================

STUDENT_COUNT=50
NGINX_PREFIX="/itops/nginx"
VHOST_DIR="${NGINX_PREFIX}/conf/vhost"
HTML_DIR="${NGINX_PREFIX}/html"
START_PORT=10001

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info()  { echo -e "${GREEN}[INFO]${NC}  $1"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

#============== 初始化 ===============
do_init() {
    log_info "==========================================="
    log_info "  初始化 ${STUDENT_COUNT} 个学生 Nginx 实训环境"
    log_info "==========================================="
    echo ""

    if [ "$(id -u)" != "0" ]; then
        log_error "请使用 root 用户执行!"
        exit 1
    fi

    # 1. 创建学生网页目录和配置文件
    for i in $(seq 1 $STUDENT_COUNT); do
        NUM=$(printf "%02d" $i)
        PORT=$((START_PORT + i - 1))
        STUDENT_DIR="${HTML_DIR}/student_${NUM}"
        CONF_FILE="${VHOST_DIR}/student_${NUM}.conf"

        # 创建网页目录
        mkdir -p ${STUDENT_DIR}

        # 写入默认首页(显示学生编号)
        cat > ${STUDENT_DIR}/index.html <<EOF
<!DOCTYPE html>
<html>
<head><title>Student ${NUM}</title></head>
<body>
<h1>Welcome Student ${NUM}</h1>
<p>Port: ${PORT}</p>
<p>Status: <a href="/ngx_status">/ngx_status</a></p>
</body>
</html>
EOF

        # 写入独立 vhost 配置
        cat > ${CONF_FILE} <<EOF
# Student ${NUM} - Port ${PORT}
server {
    listen ${PORT};
    server_name localhost;
    root ${STUDENT_DIR};
    index index.html index.htm;

    # nginx status (用于乐维监控纳管)
    location /ngx_status {
        stub_status on;
        access_log off;
    }

    # 学生可以在此文件中添加更多 location 配置
}
EOF

        log_info "Student ${NUM} -> port ${PORT} -> ${CONF_FILE}"
    done

    # 2. 测试配置
    log_info "测试 nginx 配置 ..."
    ${NGINX_PREFIX}/sbin/nginx -t 2>&1
    if [ $? -ne 0 ]; then
        log_error "配置测试失败! 请检查."
        exit 1
    fi

    # 3. 重载 nginx
    log_info "重载 nginx ..."
    systemctl reload nginx || ${NGINX_PREFIX}/sbin/nginx -s reload
    if [ $? -ne 0 ]; then
        log_error "重载失败!"
        exit 1
    fi

    # 4. 验证
    echo ""
    log_info "==========================================="
    log_info "  初始化完成! 验证前3个学生:"
    log_info "==========================================="
    for i in 1 2 3; do
        NUM=$(printf "%02d" $i)
        PORT=$((START_PORT + i - 1))
        RESULT=$(curl -s http://127.0.0.1:${PORT}/ | head -1)
        STATUS=$(curl -s http://127.0.0.1:${PORT}/ngx_status | head -1)
        echo "  Student ${NUM} (port ${PORT}): page=${RESULT}  status=${STATUS}"
    done
    echo "  ..."
    echo ""
    log_info "学生端口范围: ${START_PORT} ~ $((START_PORT + STUDENT_COUNT - 1))"
    log_info "学生配置文件: ${VHOST_DIR}/student_01.conf ~ student_50.conf"
    log_info "学生网页目录: ${HTML_DIR}/student_01/ ~ student_50/"
    echo ""
    log_info "学生操作指南:"
    echo "  1. 每个学生编辑自己的配置: vim ${VHOST_DIR}/student_XX.conf"
    echo "  2. 修改后重载: nginx -s reload"
    echo "  3. 访问自己的页面: http://IP:${START_PORT}+序号"
    echo "  4. 乐维纳管地址: http://IP:${START_PORT}+序号/ngx_status"
    log_info "==========================================="
}

#============== 清除 ===============
do_clean() {
    log_warn "清除所有学生环境 ..."
    for i in $(seq 1 $STUDENT_COUNT); do
        NUM=$(printf "%02d" $i)
        rm -f ${VHOST_DIR}/student_${NUM}.conf
        rm -rf ${HTML_DIR}/student_${NUM}
    done
    ${NGINX_PREFIX}/sbin/nginx -t && systemctl reload nginx
    log_info "已清除."
}

#============== 状态 ===============
do_status() {
    log_info "学生环境状态:"
    printf "%-12s %-8s %-10s %-10s\n" "Student" "Port" "Page" "Status"
    printf "%-12s %-8s %-10s %-10s\n" "-------" "----" "----" "------"
    for i in $(seq 1 $STUDENT_COUNT); do
        NUM=$(printf "%02d" $i)
        PORT=$((START_PORT + i - 1))
        PAGE=$(curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:${PORT}/ 2>/dev/null)
        STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:${PORT}/ngx_status 2>/dev/null)
        printf "%-12s %-8s %-10s %-10s\n" "student_${NUM}" "${PORT}" "${PAGE}" "${STATUS}"
    done
}

#============== 入口 ===============
case "$1" in
    clean)
        do_clean
        ;;
    status)
        do_status
        ;;
    *)
        do_init
        ;;
esac