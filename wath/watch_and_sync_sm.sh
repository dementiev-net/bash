#!/bin/bash

# Настройки
LOCAL_PATH="/path/to/your/file/or/directory"    # Локальный путь к файлу или папке
REMOTE_USER="username"                          # Имя пользователя на удаленном сервере
REMOTE_HOST="remote_host_or_ip"                 # Адрес удаленного сервера
REMOTE_PATH="/remote/path/to/upload"            # Путь на удаленном сервере

# Команда слежения за изменениями и синхронизация
fswatch -o "$LOCAL_PATH" | while read change; do
  echo "Изменения обнаружены, запускаю rsync..."
  rsync -avz --rsh=ssh "$LOCAL_PATH" "$REMOTE_USER@$REMOTE_HOST:$REMOTE_PATH"
done