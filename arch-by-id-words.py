import requests
import re
from typing import List, Tuple
import sys


def get_all_projects_in_group(group_id: str, gitlab_url: str, private_token: str) -> List[dict]:
    """Рекурсивно получает все проекты из группы и подгрупп"""
    projects = []
    page = 1
    per_page = 100

    while True:
        url = f"{gitlab_url}/api/v4/groups/{group_id}/projects"
        params = {
            "per_page": per_page,
            "page": page,
            "include_subgroups": True,
            "archived": False
        }
        headers = {"PRIVATE-TOKEN": private_token}

        response = requests.get(url, headers=headers, params=params)

        if response.status_code != 200:
            print(f"Ошибка при получении проектов: {response.status_code}")
            print(response.text)
            break

        data = response.json()
        if not data:
            break

        projects.extend(data)
        page += 1

    return projects


def matches_pattern(name: str, words: List[str]) -> bool:
    """Проверяет, соответствует ли имя репозитория маске из слов по порядку"""
    # Экранируем специальные символы в словах для regex
    escaped_words = [re.escape(word) for word in words]

    # Создаем паттерн: слово1.*слово2.*слово3...
    pattern = ".*".join(escaped_words)

    # Ищем паттерн в имени (регистронезависимо)
    return bool(re.search(pattern, name, re.IGNORECASE))


def archive_project(project_id: int, gitlab_url: str, private_token: str) -> bool:
    """Архивирует проект"""
    url = f"{gitlab_url}/api/v4/projects/{project_id}/archive"
    headers = {"PRIVATE-TOKEN": private_token}

    response = requests.post(url, headers=headers)

    if response.status_code == 201:
        return True
    else:
        print(f"  Ошибка архивации (код {response.status_code}): {response.text}")
        return False


def main():
    # Ввод данных
    print("=== Скрипт архивации репозиториев GitLab ===")

    # input(        "Введите URL GitLab (например, https://gitlab.com): ").strip()
    gitlab_url = "https://git.iu7.bmstu.ru"
    private_token = "1234"
    #private_token = input("Введите ваш Private Token: ").strip()
    group_id = 12551  # 13221#  input("Введите ID группы: ").strip()

    if len(sys.argv) > 1:
        words_input = sys.argv[1].strip()
    else:
        words_input = input(
            "Введите слова для маски через пробел (в порядке следования): ").strip()

    words = words_input.split()

    if not words:
        print("Ошибка: не введено ни одного слова")
        return

    print(f"\nИщем репозитории в группе {group_id}...")

    # Получаем все проекты
    projects = get_all_projects_in_group(group_id, gitlab_url, private_token)

    if not projects:
        print("Не найдено ни одного проекта")
        return

    # Фильтруем проекты по маске
    matching_projects = []

    for project in projects:
        if matches_pattern(project["name"], words):
            matching_projects.append(project)

    # Выводим список архивируемых репозиториев
    print(f"\n=== Найдено {len(matching_projects)} репозиториев для архивации ===\n")

    for i, project in enumerate(matching_projects, 1):
        print(f"{i}. {project['name_with_namespace']}")
        print(f"   ID: {project['id']}")
        print(f"   URL: {project['web_url']}\n")

    if not matching_projects:
        print("Нет репозиториев, соответствующих маске")
        return

    # Подтверждение
    confirm = input(
        "Вы уверены, что хотите архивировать эти репозитории? (да/нет): ").strip().lower()

    if confirm != "да" and confirm != "yes" and confirm != "y":
        print("Операция отменена")
        return

    # Архивируем проекты
    print("\n=== Начинаем архивацию ===\n")

    success_count = 0
    for project in matching_projects:
        print(f"Архивируем: {project['name_with_namespace']}...")
        if archive_project(project["id"], gitlab_url, private_token):
            print(f"  ✓ Успешно архивирован\n")
            success_count += 1
        else:
            print(f"  ✗ Ошибка архивации\n")

    print(f"=== Результаты ===")
    print(f"Успешно архивировано: {success_count} из {len(matching_projects)}")


if __name__ == "__main__":
    main()
