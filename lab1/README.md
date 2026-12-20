# Лабораторная работа 1. nginx

## Задание
Настроить nginx перед сервисом из лабораторной 0 и проверить работу при остановке одного backend.

## Ход работы
- nginx перенаправляет HTTP на HTTPS, отдаёт frontend и проксирует /api/ на два backend.
- Настроены alias для /docs/, два виртуальных хоста, ограничение запросов, страница 404 и авторизация /admin.
- Проверки и их вывод: [check.sh](check.sh), [check_results.txt](check_results.txt).

## Запуск
Нужны Python 3, Docker Desktop и OpenSSL. Команды выполняются из папки проекта.

1. Запустить PostgreSQL и установить зависимости:
```sh
docker run -d --name lab1-db -e POSTGRES_USER=app -e POSTGRES_PASSWORD=app -e POSTGRES_DB=app -p 127.0.0.1:5432:5432 postgres:16
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
```
Если база из лабораторной 0 уже работает на порту 5432, можно использовать её.

2. В двух терминалах запустить backend:
```sh
HOSTNAME=one .venv/bin/flask --app app run --host 127.0.0.1 --port 5001
HOSTNAME=two .venv/bin/flask --app app run --host 127.0.0.1 --port 5002
```

3. Создать локальный сертификат и тестовый пароль admin:lab:
```sh
mkdir -p certs
openssl req -x509 -newkey rsa:2048 -nodes -keyout certs/key.pem -out certs/cert.pem -days 1 -subj '/CN=localhost'
printf 'admin:' > htpasswd
openssl passwd -apr1 lab >> htpasswd
```

4. Скопировать файлы во временную папку и запустить nginx:
```sh
labtmp=$(mktemp -d /tmp/devops-lab1.XXXXXX)
cp -R nginx.conf static docs certs htpasswd "$labtmp/"
docker run -d --name devops-lab-nginx -p 127.0.0.1:80:80 -p 127.0.0.1:443:443 \
    -v "$labtmp/nginx.conf:/etc/nginx/nginx.conf:ro" \
    -v "$labtmp/static:/usr/share/nginx/html:ro" \
    -v "$labtmp/docs:/usr/share/nginx/docs:ro" \
    -v "$labtmp/certs:/etc/nginx/certs:ro" \
    -v "$labtmp/htpasswd:/etc/nginx/htpasswd:ro" nginx:1.25
docker exec devops-lab-nginx nginx -t
```

5. Выполнить проверки. По запросу скрипта остановить один backend и нажать Enter:
```sh
sh check.sh | tee check_results.txt
```
Для самоподписанного сертификата в проверках curl используется ключ -k.

## Результат
На двух backend ответы чередуются. После остановки одного второй продолжает отвечать с кодом 200.
![Проверки nginx](screenshot.png)

