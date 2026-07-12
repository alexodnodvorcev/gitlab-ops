#!/bin/bash

# Конфигурация
GITLAB_URL="https://git.iu7.bmstu.ru" # Замените на URL вашего GitLab
GROUP_ID="11989"                      # Замените на ID вашей группы
ACCESS_TOKEN=JOPAPOPA                 # Замените на ваш Personal Access Token
OUTPUT_DIR="gitlab_pipelines_data"    # Папка для сохранения данных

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

echo "" >./out/pipelines.json
echo "" >./out/pipelines-details.json
# Обрабатываем каждый проект
jq -c '.[]' ./out/tmp.json | while read -r merge_request; do
    PROJECT_ID=$(echo "$merge_request" | jq -r '.id')
    PROJECT_NAME=$(echo "$merge_request" | jq -r '.name')
    echo "Обрабатываем проект: $PROJECT_NAME (ID: $PROJECT_ID)"

    # # Получаем информацию о проекте (для имени файла)
    # project_info=$(curl -s --header "PRIVATE-TOKEN: $ACCESS_TOKEN" \
    #     "$GITLAB_URL/api/v4/projects/$project_id")

    # echo "Обрабатываем проект $project_info..."

    # project_name=$(echo "$project_info" | jq -r '.path_with_namespace' | sed 's/\//_/g')

    # Получаем список пайплайнов
    pipelines=$(curl -s --header "PRIVATE-TOKEN: $ACCESS_TOKEN" \
        "$GITLAB_URL/api/v4/projects/$PROJECT_ID/pipelines?per_page=100")

    echo $pipelines | jq '.[]' >>./out/pipelines.json

    # # Сохраняем в файл
    # output_file="$OUTPUT_DIR/${project_name}_pipelines.json"
    # echo "$pipelines" >"$output_file"
    # echo "Сохранено в $output_file"

    # # Опционально: получаем детали каждого пайплайна (если нужно больше данных)
    # mkdir -p "$OUTPUT_DIR/$project_name"

    echo "$pipelines" | jq -r '.[].id' | while read pipeline_id; do
        echo "PIPE ID: "$(echo "$pipeline_id" | xargs)" EOL"
        pipeline_id=$(echo "$pipeline_id" | xargs)
        pipeline_details=$(curl -s --header "PRIVATE-TOKEN: $ACCESS_TOKEN" \
            "$GITLAB_URL/api/v4/projects/$PROJECT_ID/pipelines/$pipeline_id")
        echo "$pipeline_details" >>./out/pipelines-details.json
    done
done

jq -s '.' ./out/pipelines.json >./out/pipelines-array.json
jq -s '.' ./out/pipelines-details.json >./out/pipelines-details-array.json

echo "Готово! Данные сохранены в папке $OUTPUT_DIR."
