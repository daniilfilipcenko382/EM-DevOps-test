#!/bin/bash

sudo systemctl disable --now monitor_test.timer
sudo rm -f \
  /usr/local/bin/monitor_test.sh \
  /etc/systemd/system/monitor_test.{service,timer} \
  /var/log/monitoring.log
sudo systemctl daemon-reload#!/bin/bash

if [ "$(id -u)" -ne 0 ]; then
  echo "Этот скрипт должен запускаться с правами root!" >&2
  exit 1
fi

echo "Останавливаю и отключаю таймер..."
systemctl disable --now monitor_test.timer 2>/dev/null

echo "Удаляю файлы..."
rm -f \
  /usr/local/bin/monitor_test.sh \
  /etc/systemd/system/monitor_test.{service,timer} \
  /var/log/monitoring.log

echo "Перезагружаю systemd..."
systemctl daemon-reload

echo "Мониторинг успешно удалён!"