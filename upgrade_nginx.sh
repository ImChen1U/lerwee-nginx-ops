#!/bin/bash
#===============================================================================
# 涔愮淮 LW7.0 Nginx 绂荤嚎鍗囩骇鑴氭湰
# 鐩爣鐗堟湰: nginx-1.30.1 (Stable 绋冲畾鐗?
# 閫傜敤鐜: 涔愮淮 LW7.0 (CentOS/RHEL/楹掗簾, 绂荤嚎鐜)
# 瀹夎璺緞: /itops/nginx
#
# 銆愬墠缃潯浠躲€?# 灏?nginx-1.30.1 浜岃繘鍒舵枃浠舵斁鍒拌剼鏈悓鐩綍涓?#
# 銆愯幏鍙栦簩杩涘埗鏂囦欢銆?# 鍦ㄥ凡缂栬瘧濂界殑鏈哄櫒涓婃墽琛?
#   cp /itops/nginx/sbin/nginx ./nginx-1.30.1
#
# 銆愪娇鐢ㄦ柟娉曘€?# chmod +x upgrade_nginx.sh
# ./upgrade_nginx.sh              # 鍗囩骇 (鑷姩澶囦唤)
# ./upgrade_nginx.sh rollback     # 鍥炴粴鍒板崌绾у墠鐗堟湰
#===============================================================================

NGINX_VERSION="1.30.1"
NGINX_PREFIX="/itops/nginx"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BIN_FILE="${SCRIPT_DIR}/nginx-${NGINX_VERSION}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info()  { echo -e "${GREEN}[INFO]${NC}  $1"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

#============== 鍗囩骇 ===============
do_install() {
    log_info "==========================================="
    log_info "  涔愮淮 LW7.0 Nginx 绂荤嚎鍗囩骇"
    log_info "  鐩爣鐗堟湰: nginx-${NGINX_VERSION}"
    log_info "==========================================="
    echo ""

    if [ "$(id -u)" != "0" ]; then
        log_error "璇蜂娇鐢?root 鐢ㄦ埛鎵ц!"
        exit 1
    fi

    if [ ! -f "${BIN_FILE}" ]; then
        log_error "鏈壘鍒?${BIN_FILE}"
        echo ""
        echo "璇峰皢 nginx-${NGINX_VERSION} 浜岃繘鍒舵枃浠舵斁鍒拌剼鏈悓鐩綍涓?"
        echo "  cp /itops/nginx/sbin/nginx ./nginx-${NGINX_VERSION}"
        exit 1
    fi

    if [ ! -f "${NGINX_PREFIX}/sbin/nginx" ]; then
        log_error "鏈娴嬪埌 ${NGINX_PREFIX}/sbin/nginx, 璇风‘璁や箰缁寸幆澧?"
        exit 1
    fi

    log_info "褰撳墠鐗堟湰:"
    ${NGINX_PREFIX}/sbin/nginx -V 2>&1
    echo ""

    #------ 澶囦唤 ------
    BACKUP_TIME=$(date +%Y%m%d%H%M%S)
    log_warn "澶囦唤: nginx -> nginx.bak.${BACKUP_TIME}"
    mv ${NGINX_PREFIX}/sbin/nginx ${NGINX_PREFIX}/sbin/nginx.bak.${BACKUP_TIME}
    echo "nginx.bak.${BACKUP_TIME}" > ${NGINX_PREFIX}/sbin/.upgrade_backup
    log_info "澶囦唤瀹屾垚."

    #------ 鏇挎崲 ------
    log_info "瀹夎鏂扮増鏈?..."
    cp ${BIN_FILE} ${NGINX_PREFIX}/sbin/nginx
    chmod +x ${NGINX_PREFIX}/sbin/nginx

    #------ 楠岃瘉 ------
    log_info "鏂扮増鏈?"
    ${NGINX_PREFIX}/sbin/nginx -V 2>&1
    echo ""

    log_info "娴嬭瘯閰嶇疆 ..."
    ${NGINX_PREFIX}/sbin/nginx -t 2>&1
    if [ $? -ne 0 ]; then
        log_error "閰嶇疆娴嬭瘯澶辫触! 鑷姩鍥炴粴 ..."
        mv ${NGINX_PREFIX}/sbin/nginx.bak.${BACKUP_TIME} ${NGINX_PREFIX}/sbin/nginx
        systemctl start nginx
        log_warn "宸插洖婊?"
        exit 1
    fi

    #------ 閲嶅惎 ------
    log_info "閲嶅惎 Nginx ..."
    systemctl restart nginx
    if [ $? -ne 0 ]; then
        log_error "鍚姩澶辫触! 鍥炴粴: ./upgrade_nginx.sh rollback"
        exit 1
    fi

    echo ""
    log_info "==========================================="
    log_info "          鍗囩骇瀹屾垚!"
    log_info "==========================================="
    ${NGINX_PREFIX}/sbin/nginx -v 2>&1
    echo ""
    log_info "鏃х増鏈? ${NGINX_PREFIX}/sbin/nginx.bak.${BACKUP_TIME}"
    log_info "鍥炴粴:   ./upgrade_nginx.sh rollback"
    log_info "==========================================="
}

#============== 鍥炴粴 ===============
do_rollback() {
    log_warn "==========================================="
    log_warn "  鍥炴粴鍒板崌绾у墠鐗堟湰"
    log_warn "==========================================="
    echo ""

    if [ ! -f "${NGINX_PREFIX}/sbin/.upgrade_backup" ]; then
        log_error "鏈壘鍒板浠借褰?"
        exit 1
    fi

    BAK_NAME=$(cat ${NGINX_PREFIX}/sbin/.upgrade_backup)

    if [ ! -f "${NGINX_PREFIX}/sbin/${BAK_NAME}" ]; then
        log_error "澶囦唤鏂囦欢涓嶅瓨鍦? ${NGINX_PREFIX}/sbin/${BAK_NAME}"
        exit 1
    fi

    log_info "鍋滄 Nginx ..."
    systemctl stop nginx 2>/dev/null || true
    sleep 1

    log_info "鎭㈠: ${BAK_NAME} -> nginx"
    mv ${NGINX_PREFIX}/sbin/${BAK_NAME} ${NGINX_PREFIX}/sbin/nginx

    ${NGINX_PREFIX}/sbin/nginx -t 2>&1
    if [ $? -ne 0 ]; then
        log_error "閰嶇疆娴嬭瘯澶辫触!"
        exit 1
    fi

    systemctl start nginx

    echo ""
    log_info "==========================================="
    log_info "  鍥炴粴瀹屾垚!"
    log_info "==========================================="
    ${NGINX_PREFIX}/sbin/nginx -v 2>&1
    log_info "==========================================="
}

#============== 鍏ュ彛 ===============
case "$1" in
    rollback)
        do_rollback
        ;;
    *)
        do_install
        ;;
esac