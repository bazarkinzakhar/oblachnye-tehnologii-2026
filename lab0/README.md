# Лабораторная работа 0. Свой сервис

## Задание
Сделать страницу с формой и списком, backend и отдельную базу данных.

## Ход работы
- Страница отправляет запись и показывает список.
- Backend на Flask записывает и читает данные через /api/items.
- Данные хранятся в PostgreSQL.

## Запуск
Нужны Python 3 и Docker.

1. Запустить базу:
```sh
docker run -d --name devops-lab-db -e POSTGRES_USER=app -e POSTGRES_PASSWORD=app -e POSTGRES_DB=app -p 127.0.0.1:5432:5432 postgres:16
```

2. Установить зависимости и запустить backend:
```sh
python3 -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
python app.py
```

3. Открыть http://127.0.0.1:5001/static/index.html.
Добавить запись и обновить страницу: запись должна остаться в списке.

## Результат

![Страница с записью](screenshot.png)
