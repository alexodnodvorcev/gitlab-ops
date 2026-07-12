#!/bin/bash

GITLAB_URL="https://git.iu7.bmstu.ru"
ACCESS_TOKEN="OUMAI"

# Проверяем, что передана дата
if [ $# -eq 0 ]; then
	echo "Usage: $0 YYYY.MM.DD [HH:MM]"
	echo "Examples:"
	echo "  $0 2023.12.01"
	echo "  $0 2023.12.01 14:30"
	echo "  $0 2023.12.01 09:00"
	exit 1
fi

TARGET_DATE="$1"
TARGET_TIME="${2:-00:00}" # По умолчанию 00:00, если время не указано

JOBS_FILE="out/jobsKOSTR.json"

# Преобразуем дату и время в ISO формат
TARGET_DATETIME_ISO=$(echo "${TARGET_DATE} ${TARGET_TIME}" | sed 's/\./-/g' | sed 's/ /T/' | sed 's/$/Z/')

echo "Filtering jobs newer than: $TARGET_DATE $TARGET_TIME ($TARGET_DATETIME_ISO)"

# Фильтруем джобы с именем "generate", выбираем последний для каждого проекта новее указанной даты и времени
PROJECT_JOBS=$(cat "$JOBS_FILE" | jq -r --arg target_datetime "$TARGET_DATETIME_ISO" '
  [.[] | select(.name | IN("connector-tsc", "connector-us-01", "connector-us-02", "connector-us-03", "connector-us-04"))]
  | [.[] | select(.status == "success")]
  | [.[] | select(.created_at >= $target_datetime)]
  | group_by(.pipeline.project_id, .name)  
  | map(sort_by(.id) | last)              
  | .[]
  | "\(.pipeline.project_id) \(.id) \(.web_url) \(.created_at)"
')

echo "Found projects with generate jobs newer than $TARGET_DATE $TARGET_TIME:"
if [ -z "$PROJECT_JOBS" ]; then
	echo "No jobs found"
else
	echo "$PROJECT_JOBS"
fi

# Скачиваем артефакты
while read -r PROJECT_ID JOB_ID WEB_URL CREATED_AT; do
	if [ -n "$PROJECT_ID" ] && [ -n "$JOB_ID" ] && [ -n "$WEB_URL" ]; then
		# Извлекаем имя проекта из web_url
		PROJECT_NAME=$(echo "$WEB_URL" | grep -oP '[^-]+(?=-[^/-]*/-/)')

		echo "URL: $WEB_URL"
		echo "Project: $PROJECT_NAME"
		echo "Created at: $CREATED_AT"

		echo "Downloading artifacts for project $PROJECT_NAME (ID: $PROJECT_ID), job $JOB_ID"

		curl -s --header "PRIVATE-TOKEN: $ACCESS_TOKEN" \
			-L "$GITLAB_URL/api/v4/projects/$PROJECT_ID/jobs/$JOB_ID/artifacts" \
			-o "out/arts/${PROJECT_NAME}_generate_${JOB_ID}_artifacts.zip"

		if [ $? -eq 0 ]; then
			echo "✓ Successfully downloaded artifacts for $PROJECT_NAME"
		else
			echo "✗ Failed to download artifacts for $PROJECT_NAME"
		fi
		echo "---"
	fi
done <<<"$PROJECT_JOBS"
