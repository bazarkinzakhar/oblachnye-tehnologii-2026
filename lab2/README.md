# Лабораторная работа 2

## Задание
Сравнить плохой и исправленный Dockerfile, запустить приложение через Docker Compose и проверить восстановление и ограничения ресурсов.

## Dockerfile
В Dockerfile.bad используются python:latest, root и копирование всех файлов до установки зависимостей. Нет healthcheck и multi-stage сборки.
В Dockerfile указана версия python:3.12.8-slim, зависимости устанавливаются отдельным слоем, используется multi-stage, пользователь app, healthcheck и .dockerignore.

| Проверка | Dockerfile.bad | Dockerfile |
|---|---:|---:|
| Размер образа | 1.69 GB | 256 MB |
| Пользователь | root | app |
| Пересборка после изменения app.py | 9.08 с | 0.30 с |

Для сравнения:
```sh
docker build -f Dockerfile.bad -t lab2-bad .
docker compose build backend
docker image ls 'lab2*'
docker run --rm --entrypoint whoami lab2-bad
docker compose exec backend whoami
```

## Docker Compose
```sh
docker compose up -d --build
docker compose ps
```
Приложение доступно на http://localhost:8080. База хранит данные в томе pgdata. Frontend подключён только к сети web, база — к data, backend — к обеим.

## Проверки
После добавления записи ComposeTest контейнер базы был пересоздан. Запись сохранилась в томе:
```sh
docker compose stop db
docker rm lab2-db-1
docker compose up -d db
curl http://localhost:8080/api/items
docker compose exec frontend getent hosts db
```
Имя db из frontend не разрешается. Все три сервиса имеют статус healthy.

## Задание со звёздочкой
Настроены healthcheck, restart: unless-stopped и depends_on с service_healthy. База была остановлена внутри контейнера:
```sh
docker compose exec -T -u postgres db pg_ctl -D /var/lib/postgresql/data stop -m immediate
docker inspect -f 'restart={{.RestartCount}} state={{.State.Status}} health={{.State.Health.Status}}' lab2-db-1
```
Контейнер запустился снова: restart=1, state=running, health=healthy. Запись осталась доступна через API.

Для backend и db установлены лимиты 0.5 CPU и 256 MB, для frontend — 0.5 CPU и 128 MB.
При 200 GET-запросах с параллельностью 10 получено 200 ответов HTTP 200. В cpu.stat backend nr_throttled вырос с 39 до 94.
Во время нагрузки docker stats показал: backend 50.25% CPU и 50.20 MiB, db 14.16% и 27.34 MiB, frontend 1.93% и 19.1 MiB.

При лимите 40 MiB отдельный backend после нагрузки завершился с OOMKilled=true, exit=137. Для проверки:

```sh
docker run -d --name lab2-tight --memory 40m --memory-swap 40m --cpus 0.5 --network lab2_data -e DATABASE_URL=postgresql://app:app@db:5432/app -p 127.0.0.1:5005:5001 lab2-backend
seq 1 200 | xargs -P 50 -I{} curl -s -o /dev/null http://127.0.0.1:5005/api/items
docker inspect -f "OOM={{.State.OOMKilled}} exit={{.State.ExitCode}}" lab2-tight
```

![Удаление контейнера БД и OOM](volume-oom.png)

![Проверка](screenshot.png)

Команды для проверки нагрузки:
```sh
docker compose exec -T backend cat /sys/fs/cgroup/cpu.stat
seq 1 200 | xargs -P 10 -I{} curl -s -o /dev/null -w '%{http_code}\n' http://localhost:8080/api/items | sort | uniq -c
docker compose exec -T backend cat /sys/fs/cgroup/cpu.stat
docker stats --no-stream
```
Время пересборки измерено командой time после добавления пустой строки в app.py.

