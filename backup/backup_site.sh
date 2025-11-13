#!/bin/bash

# ============================================
# Скрипт автоматического резервного копирования веб-сайтов
# Использование: ./backup_site.sh
# Версия: 1.0
# ============================================

# Общие настройки
TAR_COMMAND="czf" # czvf - с выводом, czf - без вывода
DATE_FORMAT=$(date +%Y-%m-%d)
LOG_FILE="/home/bitrix/backup.log"

# Папки для исключения из архива
EXCLUDE_DIRS="--exclude=bitrix/cache --exclude=bitrix/managed_cache --exclude=bitrix/stack_cache --exclude=upload/resize_cache --exclude=bitrix/html_pages --exclude=bitrix/backup"

# Проект 1
BACKUP_PATH_1="/home/bitrix/backup"
SITE_PATH_1="/home/bitrix/www"
DB_NAME_1="db_name"
DB_USER_1="db_user"
DB_PASS_1="**************"
DB_HOST_1="localhost"

# Проект 2
BACKUP_PATH_2=""  # оставить пустым, чтобы пропустить проект
SITE_PATH_2=""
DB_NAME_2=""
DB_USER_2=""
DB_PASS_2=""
DB_HOST_2=""

# Проект 3...10

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# =====================================================
# ФУНКЦИИ ДЛЯ ВЫВОДА СООБЩЕНИЙ
# =====================================================
log_info() {
	local msg="$(date '+%Y-%m-%d %H:%M:%S') [INFO] $1"
	echo "$msg" >> "$LOG_FILE"
	echo -e "$(date '+%Y-%m-%d %H:%M:%S') ${GREEN}[INFO]${NC} $1"
}

log_warning() {
	local msg="$(date '+%Y-%m-%d %H:%M:%S') [WARNING] $1"
	echo "$msg" >> "$LOG_FILE"
	echo -e "$(date '+%Y-%m-%d %H:%M:%S') ${YELLOW}[WARNING]${NC} $1"
}

log_error() {
	local msg="$(date '+%Y-%m-%d %H:%M:%S') [ERROR] $1"
	echo "$msg" >> "$LOG_FILE"
	echo -e "$(date '+%Y-%m-%d %H:%M:%S') ${RED}[ERROR]${NC} $1"
}

# =====================================================
# ФУНКЦИЯ ОБРАБОТКИ ПРОЕКТА
# =====================================================
process_project() {
	local num=$1
	local backup_path=$2
	local site_path=$3
	local db_name=$4
	local db_user=$5
	local db_pass=$6
	local db_host=$7

	log_info "----------------------------------------"
	log_info "[Проект $num] Обработка"
	echo "Папка бэкапа: $backup_path"
	echo "Путь сайта: $site_path"
	echo "База данных: $db_name"

	# Создаем папку для бэкапов если её нет
	mkdir -p "$backup_path"

	# Удаляем старые бэкапы
	log_info "Удаление старых бэкапов..."
	rm -f "$backup_path"/*.tar.gz
	rm -f "$backup_path"/*.sql

	local project_errors=0

	# Бэкап базы данных
	if [ -n "$db_name" ] && [ -n "$db_user" ]; then
		log_info "Создание дампа базы данных $db_name..."

		# Используем переменную окружения для пароля
		export MYSQL_PWD="$db_pass"

		FILENAME_DB="db_${DATE_FORMAT}.sql"
		cd /tmp

		if mysqldump --no-tablespaces -u"$db_user" -h"$db_host" "$db_name" > "$FILENAME_DB" 2>/dev/null; then
			log_info "Архивация дампа базы..."
			tar -czf "$backup_path/${FILENAME_DB}.tar.gz" "$FILENAME_DB"
			rm -f "$FILENAME_DB"

			SIZE=$(du -h "$backup_path/${FILENAME_DB}.tar.gz" | cut -f1)
			log_info "Бэкап БД завершен. Размер: $SIZE"
		else
			log_error "Ошибка при создании дампа БД!"
			echo "Проверьте параметры: user=$db_user, db=$db_name, host=$db_host"
			rm -f "$FILENAME_DB"
			((project_errors++))
		fi

		unset MYSQL_PWD
	else
		log_warning "Пропуск БД - параметры подключения не указаны"
	fi

	# Бэкап файлов сайта
	if [ -n "$site_path" ] && [ -d "$site_path" ]; then
		log_info "Архивация сайта: $site_path"

		SITE_NAME=$(basename "$site_path")
		FILENAME_SITE="www_${DATE_FORMAT}.tar.gz"

		cd "$site_path"

		if tar -$TAR_COMMAND "$backup_path/$FILENAME_SITE" $EXCLUDE_DIRS . 2>/dev/null; then
			SIZE=$(du -h "$backup_path/$FILENAME_SITE" | cut -f1)
			log_info "Архивация сайта завершена. Размер: $SIZE"
		else
			log_error "Ошибка при архивации сайта!"
			((project_errors++))
		fi
	elif [ -n "$site_path" ]; then
		log_error "Путь к сайту не существует: $site_path"
		((project_errors++))
	else
		log_warning "Пропуск файлов сайта - путь не указан"
	fi

	# Установка прав
	if ls "$backup_path"/*.tar.gz 1> /dev/null 2>&1; then
		log_info "Установка прав на архивы..."
		chmod 644 "$backup_path"/*.tar.gz
	fi

	return $project_errors
}

# =====================================================
# ОСНОВНОЙ СКРИПТ
# =====================================================

# Счетчики
TOTAL_ERRORS=0
PROCESSED=0

# Обрабатываем каждый проект
for i in {1..10}; do
	# Получаем переменные для проекта
	eval backup_path=\$BACKUP_PATH_$i
	eval site_path=\$SITE_PATH_$i
	eval db_name=\$DB_NAME_$i
	eval db_user=\$DB_USER_$i
	eval db_pass=\$DB_PASS_$i
	eval db_host=\$DB_HOST_$i

	# Пропускаем если backup_path не задан
	[ -z "$backup_path" ] && continue

	((PROCESSED++))

	# Обрабатываем проект
	process_project $PROCESSED "$backup_path" "$site_path" "$db_name" "$db_user" "$db_pass" "$db_host"

	# Добавляем ошибки к общему счетчику
	TOTAL_ERRORS=$((TOTAL_ERRORS + $?))
done

# Показываем статистику
echo ""
echo "=== СТАТИСТИКА БЕКАПА ==="
echo "Обработано проектов: $PROCESSED"

if [ $PROCESSED -eq 0 ]; then
	log_error "Не найдено проектов для обработки!"
	exit 1
elif [ $TOTAL_ERRORS -eq 0 ]; then
	log_info "Бэкап завершен успешно"
	exit 0
else
	log_warning "Бэкап завершен с ошибками: $TOTAL_ERRORS"
	exit 1
fi