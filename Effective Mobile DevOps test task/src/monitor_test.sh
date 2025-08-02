#!/bin/bash

if [ "$(id -u)" -ne 0 ]; then
    echo "Этот скрипт должен запускаться с правами root!" >&2
    exit 1
fi

SERVICE_NAME="monitor_test"
SCRIPT_PATH="/usr/local/bin/${SERVICE_NAME}.sh"
SERVICE_PATH="/etc/systemd/system/${SERVICE_NAME}.service"
TIMER_PATH="/etc/systemd/system/${SERVICE_NAME}.timer"
LOG_PATH="/var/log/monitoring.log"

cat > "$SCRIPT_PATH" << 'EOF'
#!/bin/bash

PROCESS_NAME="test"
MONITORING_URL="https://test.com/monitoring/test/api"
LOG_FILE="/var/log/monitoring.log"
TIMEOUT=10

is_process_running() {
    pgrep -x "$PROCESS_NAME" >/dev/null
}

send_heartbeat() {
    curl -s -o /dev/null -w "%{http_code}" -m "$TIMEOUT" "$MONITORING_URL"
}

log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

main() {
    if is_process_running; then
        response_code=$(send_heartbeat)
        if [ "$response_code" -eq 200 ]; then
            log_message "Процесс работает, мониторинг OK"
        else
            log_message "Ошибка мониторинга: HTTP $response_code"
        fi
    fi
}

check_restart() {
    local current_pid
    current_pid=$(pgrep -x "$PROCESS_NAME")
    
    if [ -f "/tmp/${PROCESS_NAME}_pid" ]; then
        old_pid=$(cat "/tmp/${PROCESS_NAME}_pid")
        if [ -n "$old_pid" ] && [ "$old_pid" != "$current_pid" ]; then
            log_message "Процесс $PROCESS_NAME был перезапущен! Старый PID: $old_pid, новый PID: $current_pid"
        fi
    fi
    
    # Обновляем PID
    if [ -n "$current_pid" ]; then
        echo "$current_pid" > "/tmp/${PROCESS_NAME}_pid"
    fi
}

check_restart
main
EOF

# Unit файлы

cat > "$SERVICE_PATH" << EOF
[Unit]
Description=Мониторинг процесса test
After=network.target

[Service]
Type=simple
ExecStart=$SCRIPT_PATH
User=root
Group=root
EOF

cat > "$TIMER_PATH" << EOF
[Unit]
Description=Запуск мониторинга каждую минуту

[Timer]
OnBootSec=1min
OnUnitActiveSec=1min
AccuracySec=1us

[Install]
WantedBy=timers.target
EOF

touch "$LOG_PATH"
chmod 644 "$LOG_PATH"

chmod +x "$SCRIPT_PATH"
systemctl daemon-reload
systemctl enable --now "${SERVICE_NAME}.timer"

echo "Установка завершена!"
echo "Скрипт: $SCRIPT_PATH"
echo "Юнит: $SERVICE_PATH"
echo "Таймер: $TIMER_PATH"
echo "Логи: $LOG_PATH"