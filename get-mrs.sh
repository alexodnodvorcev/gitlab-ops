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

echo "" >out/tmp.json

PAGE=1

while [ $PAGE -lt 512 ]; do

   RESPONSE=$(curl --silent \
      --header "PRIVATE-TOKEN: ${PRIVATE_TOKEN}" \
      "https://git.iu7.bmstu.ru/api/v4/groups/${GROUPLABID}/merge_requests?page=${PAGE}&per_page=20")

   if [ "$RESPONSE" == "[]" ]; then
      break
   fi

   echo "$RESPONSE" | jq '.[]' >>out/tmp.json

   PAGE=$((PAGE + 1))

done

jq -s "." out/tmp.json >$filerepos
