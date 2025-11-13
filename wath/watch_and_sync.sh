#!/bin/bash

# =========== Настройки ============
LOCAL_PATH="/path/to/your/file/or/directory"  # Локальный путь к файлу или папке
REMOTE_USER="username"                        # Имя пользователя на удаленном сервере
REMOTE_HOST="remote_host_or_ip"               # Адрес удаленного сервера
REMOTE_PATH="/remote/path/to/upload"          # Путь на удаленном сервере
LOG_FILE="/path/to/your/logfile.log"          # Путь к лог-файлу

# =========== Функции ============
log_message() {
  local message="$1"
  echo "$(date +'%Y-%m-%d %H:%M:%S') - $message" | tee -a "$LOG_FILE"
}

sync_file() {
  log_message "Изменения обнаружены. Начинаю синхронизацию..."

  rsync -avz --rsh=ssh "$LOCAL_PATH" "$REMOTE_USER@$REMOTE_HOST:$REMOTE_PATH" >> "$LOG_FILE" 2>&1
  if [ $? -eq 0 ]; then
    log_message "Синхронизация успешно завершена."
  else
    log_message "Ошибка при синхронизации. Проверьте лог-файл."
  fi
}

# =========== Основной процесс ============
log_message "Запуск слежения за изменениями в '$LOCAL_PATH'..."

fswatch -o "$LOCAL_PATH" | while read change; do
  sync_file
done