#!/bin/bash

# Путь к папке с репозиториями
REPO_DIR="${1:-.}" # Если не передан аргумент, используем текущую директорию

# Регулярное выражение для поиска токенов в URL
SECRET_PATTERN='https://.*:.*@'

# Функция для проверки репозитория
check_repo() {
    local repo_path="$1"
    local git_config="$repo_path/.git/config"

    if [[ ! -f $git_config ]]; then
        return
    fi

    # Проверяем, есть ли в конфиге ссылки с токенами
    if grep -qE "$SECRET_PATTERN" "$git_config"; then
        echo "❌ В репозитории $repo_path найдены потенциальные токены в конфиге:"
        grep -E "$SECRET_PATTERN" "$git_config"
        echo ""
    else
        # Проверяем remote.origin.url отдельно
        remote_url=$(git -C "$repo_path" config --get remote.origin.url 2>/dev/null)
        if [[ -n $remote_url ]] && [[ $remote_url =~ $SECRET_PATTERN ]]; then
            echo "❌ В репозитории $repo_path удаленный репозиторий содержит токен:"
            echo "   $remote_url"
            echo ""
        fi
    fi
}

# Обход всех подкаталогов
find "$REPO_DIR" -type d -name ".git" | while read -r git_dir; do
    repo_path=$(dirname "$git_dir")
    check_repo "$repo_path"
done
