# Лабораторная 2.2 - Docker Compose

Стек из трёх сервисов: Nginx (reverse proxy), HTTP-приложение на Go из лабораторной 2.1 и PostgreSQL. Nginx и приложение находятся в сети `frontend`, приложение и база данных в `backend`. На хосте опубликован только порт 80 Nginx. PostgreSQL хранит данные в именованном томе `pgdata`.

## Запуск

Требуются Docker и Docker Compose v2. Порт 80 должен быть свободен.

```bash
cp .env.example .env
```

Укажите непустой пароль PostgreSQL в `.env`.

```bash
docker compose up -d --build
docker compose ps
curl -i http://localhost/health
```

Ожидается HTTP 200 и `{"status":"ok"}`. Дождитесь статуса healthy у приложения и БД.

## Проверка сохранения данных PostgreSQL

Создайте таблицу и запись:

```bash
docker compose exec -T db psql -U labuser -d labdb -c "CREATE TABLE IF NOT EXISTS demo (id integer PRIMARY KEY, message text); INSERT INTO demo VALUES (1, 'persistent data') ON CONFLICT (id) DO UPDATE SET message = EXCLUDED.message;"
```

Пересоздайте контейнеры, сохранив том:

```bash
docker compose down
docker compose up -d
```

После готовности БД:

```bash
docker compose exec -T db psql -U labuser -d labdb -c 'SELECT * FROM demo;'
```

Ожидается строка `1 | persistent data`. Если изменили пользователя или имя БД в `.env`, подставьте их вместо `labuser` и `labdb`. Приложение не использует БД напрямую, её сохранность проверяется через psql.

## Проверка портов

```bash
docker compose ps
docker compose port nginx 80
```

Только у Nginx должна быть привязка порта хоста (`0.0.0.0:80->80/tcp`). Записи `8080/tcp` или `5432/tcp` без привязки к хосту не означают публикацию порта.

## Остановка

```bash
docker compose down
```

Том сохраняется. `docker compose down -v` удаляет также данные PostgreSQL

## Скриншоты

### Статус контейнеров и опубликованные порты

![Статус контейнеров](screenshots/01-containers.png)

### HTTP-ответ через Nginx

![HTTP-ответ](screenshots/02-health.png)

### Создание таблицы и добавление записи

![Добавление записи](screenshots/03-db-insert.png)

### Чтение данных PostgreSQL после пересоздания контейнеров

![Чтение данных](screenshots/04-db-persistence.png)
