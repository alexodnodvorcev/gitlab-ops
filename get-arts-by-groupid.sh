#!/bin/bash

# Конфигурация
GITLAB_URL="https://git.iu7.bmstu.ru" # Замените на URL вашего GitLab
GROUP_ID=11732                        # Замените на ID вашей группы
#GROUP_ID=11989                          # Замените на ID вашей группы

ACCESS_TOKEN="JOPS"      # Замените на ваш Personal Access Token
OUTPUT_DIR=out/artifacts # Папка для сохранения артефактов

# Создаем папку для артефактов
mkdir -p "$OUTPUT_DIR"

PAGE=1

echo "" >"./out/projs-${GROUP_ID}.json"

while [ $PAGE -lt 512 ]; do

    RESPONSE=$(curl -s --header "PRIVATE-TOKEN: ${ACCESS_TOKEN}" \
        "https://git.iu7.bmstu.ru/api/v4/groups/${GROUP_ID}/projects?include_subgroups=true&page=${PAGE}&per_page=100&include_subgroups=true")

    if [ "$RESPONSE" == "[]" ]; then
        break
    fi

    echo "$RESPONSE" | jq '.[]' >>"./out/projs-${GROUP_ID}.json"

    PAGE=$((PAGE + 1))

done

jq -s . "./out/projs-${GROUP_ID}.json" >./out/tmp.json

jq length ./out/tmp.json

# Обрабатываем каждый проект
jq -c '.[]' ./out/tmp.json | while read -r merge_request; do
    PROJECT_ID=$(echo "$merge_request" | jq -r '.id')
    PROJECT_NAME=$(echo "$merge_request" | jq -r '.name')
    echo "Обрабатываем проект: $PROJECT_NAME (ID: $PROJECT_ID)"

    # Получаем последний пайплайн для проекта
    PIPELINE=$(curl -s --header "PRIVATE-TOKEN: ${ACCESS_TOKEN}" \
        "$GITLAB_URL/api/v4/projects/$PROJECT_ID/pipelines?order_by=id&sort=desc&per_page=1" | jq -c '.[0]')
    if [ -z "$PIPELINE" ] || [ "$PIPELINE" == "null" ]; then
        echo "  Нет пайплайнов для проекта $PROJECT_NAME"
        continue
    fi

    PIPELINE_ID=$(echo "$PIPELINE" | jq -r '.id')
    echo "  Последний пайплайн: $PIPELINE_ID"

    # Получаем джобы с артефактами для пайплайна
    JOBS=$(curl -s --header "PRIVATE-TOKEN: ${ACCESS_TOKEN}" \
        "$GITLAB_URL/api/v4/projects/$PROJECT_ID/pipelines/$PIPELINE_ID/jobs?scope=success" | jq -c '.[] | select(.artifacts | length > 0)')
    if [ -z "$JOBS" ]; then
        echo "  Нет джобов с артефактами для пайплайна $PIPELINE_ID"
        continue
    fi

    # Скачиваем артефакты для каждого джоба, если имя совпадает с фильтром
    echo $JOBS | jq -c '.' | while read -r JOB; do

        JOB_ID=$(echo "$JOB" | jq -r '.id')
        JOB_NAME=$(echo "$JOB" | jq -r '.name')

        JOB_ID=$(echo "$JOB_ID" | tr -cd '0-9')

        JOB_NAME_FILTER="app-tsc"

        # Проверяем, соответствует ли имя джоба фильтру
        #       if [[ $JOB_NAME_FILTER == *$JOB_NAME* ]]; then
        if [[ $JOB_NAME == *$JOB_NAME_FILTER* ]]; then
            echo "    Скачиваем артефакты для джоба: $JOB_NAME (ID: $JOB_ID)"

            curl -s \
                --header "PRIVATE-TOKEN: ${ACCESS_TOKEN}" \
                "$GITLAB_URL/api/v4/projects/$PROJECT_ID/jobs/$JOB_ID/artifacts" \
                --output "$OUTPUT_DIR/${PROJECT_NAME}_${JOB_NAME}_artifacts.zip"
            echo "      Артефакты сохранены в $OUTPUT_DIR/${PROJECT_NAME}_${JOB_NAME}_artifacts.zip"
        else
            echo "    Пропускаем джоб: $JOB_NAME (не соответствует фильтру)"
        fi
    done
done

echo "Готово! Все артефакты сохранены в папку $OUTPUT_DIR."
