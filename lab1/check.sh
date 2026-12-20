#!/bin/sh
echo "HTTP -> HTTPS"
curl -sI http://localhost/
echo "Балансировка"
for i in 1 2 3 4; do
    curl -sk https://localhost/api/items
    echo
    sleep 1
done
echo "Остановите один backend и нажмите Enter"
read -r answer
echo "После остановки backend"
curl -sk -w '\nHTTP %{http_code}\n' https://localhost/api/items
echo "Без пароля:"
curl -sk -o /dev/null -w 'HTTP %{http_code}\n' https://localhost/admin
echo "С паролем:"
curl -sk -u admin:lab -o /dev/null -w 'HTTP %{http_code}\n' https://localhost/admin
echo "Alias:"
curl -sk https://localhost/docs/
echo "Второй хост:"
curl -sk --noproxy '*' --resolve second.localhost:443:127.0.0.1 https://second.localhost/
echo "Неизвестный хост:"
curl -sk -H 'Host: unknown.localhost' -o /dev/null -w 'HTTP %{http_code}\n' https://localhost/
echo "Несуществующая страница:"
curl -sk -w '\nHTTP %{http_code}\n' https://localhost/missing
echo "Ограничение запросов:"
sleep 2
for i in 1 2 3 4 5 6 7 8 9 10; do
    curl -sk -o /dev/null -w '%{http_code} ' https://localhost/api/items
done
echo


echo "Прямой доступ к admin.html:"
curl -sk -o /dev/null -w "HTTP %{http_code}\n" https://localhost/admin.html
