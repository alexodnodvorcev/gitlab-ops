#!/bin/bash
set -u

echo "Всего аргументов: $#"

if [ $# -lt 1 ]; then
	echo "Ошибка: Необходимо передать как минимум 1 аргумент."
	exit 1
fi

filerepos=$1

echo $filerepos

projes=""

PAGE=1
echo OK $PAGE
while [ $PAGE -lt 1024 ]; do
	echo OK $PAGE
	RESPONSE=$(curl --silent \
		--header "PRIVATE-TOKEN: ${PRIVATE_TOKEN}" \
		"https://git.iu7.bmstu.ru/api/v4/groups/${GROUPLABID}/projects?page=${PAGE}&per_page=50")

	if [ "$RESPONSE" == "[]" ]; then
		break
	fi

	projes=${projes}" "$(echo "$RESPONSE" | jq '.[]')

	PAGE=$((PAGE + 1))

done

projes=$(echo $projes | jq -s)

echo $projes | jq length

echo "" >out/tmp.json

echo ${projes} | jq -c '.[]' | while read -r project; do
	echo "Proj ID: $(echo "$project" | jq '.id') END"
	projid=$(echo "$project" | jq '.id' | tr -d '"')

	PAGEP=1

	while [ $PAGEP -lt 512 ]; do

		#/projects/:id/jobs

		RESPONSE=$(curl --silent \
			--header "PRIVATE-TOKEN: ${PRIVATE_TOKEN}" \
			"https://git.iu7.bmstu.ru/api/v4/projects/${projid}/jobs?page=${PAGEP}&per_page=50")

		if [ "$RESPONSE" == "[]" ]; then
			break
		fi

		echo "$RESPONSE" | jq '.[]' >>out/tmp.json

		PAGEP=$((PAGEP + 1))

	done

	jq -s "." out/tmp.json >$filerepos

done
