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


## Задание со звездочкой
Для взлома сайта я выбрал специальный сайт для проверки уязвимостей
Адрес сайта https://owasp.org/www-project-juice-shop/
### Методы проерки уязвимостей
1. directory enumeration (перебор страниц)
суть: поиск скрытых директорий, которые не отображаются в интерфейсе, но доступны по прямому запросу. это позволяет найти админ-панели или файлы конфигурации
Результат
<img width="1502" height="594" alt="image" src="https://github.com/user-attachments/assets/d4056a9d-0fd4-430e-bab4-06c54c7e17ae" />
ffuf ничего не выдал, что говорит об устойчивости сайта от перебора директорий
```bash
# использую ffuf для перебора директорий
ffuf -u https://juice-shop.herokuapp.com/FUZZ -w /usr/share/wordlists/dirb/common.txt -mc 200,301,403
```
Результат

2. path traversal (обход путей)
суть: попытка выйти за пределы корневой папки веб-сервера с помощью спецсимволов ../, чтобы получить доступ к системным файлам
```bash
# запрос к файлу passwd через директорию ftp
curl -k https://juice-shop.herokuapp.com/ftp/../../etc/passwd
```
Результат:
<img width="1502" height="742" alt="image" src="https://github.com/user-attachments/assets/9629f460-f57d-45c3-b54f-21655d46c7fa" />
уязвимость не подтверждена. сервер вернул код главной страницы (200 OK), а не содержимое системного файла. защита сработала корректно
3. SQL Injection (SQL-инъекция)
Суть: Внедрение вредоносного SQL-кода в поля ввода, чтобы манипулировать базой данных (например, для авторизации без пароля)
```bash
# отправка post-запроса с инъекцией в поле email
curl -X POST https://juice-shop.herokuapp.com/rest/user/login \
     -H "Content-Type: application/json" \
     -d '{"email": "admin@juice-sh.op'\''--", "password": "any"}'
```
Результат
<img width="1502" height="795" alt="image" src="https://github.com/user-attachments/assets/ccf07f6d-7dcf-4cfe-9511-7ca1bf26dfbd" />
уязвимость подтверждена. приложение не выполняет фильтрацию входных данных, из-за чего внедренный символ ' нарушает синтаксис SQL-запроса, вызывая критическую ошибку на стороне сервера
### Вывод
Учебный сайт для поиска уязвимостей оказался устойчив к базовым методам, возможно, если будет время, я попробую более продвинутые методы и другие сайты
