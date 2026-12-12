# Docker #1 - лабораторная 2.1

Минимальное HTTP-приложение на Go с эндпоинтом `/health`. Dockerfile использует multi-stage build: компиляция в Go-образе, затем копирование статического бинарного файла в Alpine. Приложение запускается от непривилегированного пользователя `app`. Порт задаётся переменной `PORT` (по умолчанию 8080).

## Сборка и запуск

Требуются Docker Engine и Docker Compose v2.

```bash
docker build -t lab-app:1.0 .
docker run -d --name lab21-app -p 8080:8080 -e PORT=8080 lab-app:1.0
curl -i http://localhost:8080/health
docker ps --filter name=lab21-app
docker exec lab21-app id
```

Ожидается HTTP 200 и `{"status":"ok"}`. Статус контейнера после первой успешной проверки - `healthy`, UID пользователя не равен 0.

Перед запуском через Compose освободите порт:

```bash
docker rm -f lab21-app
docker compose up -d --build
docker compose ps
curl -i http://localhost:8080/health
docker compose down
```

## Остановка

```bash
docker rm -f lab21-app
```

## Сборка и выгрузка образа в registry

Скрипт `build-push.sh` собирает образ с указанным тегом и отправляет его в выбранный registry. Для выгрузки необходимы учётная запись и права на запись в соответствующий репозиторий.

```bash
docker login
./build-push.sh USERNAME/lab-app:1.0
```

## Скриншоты

### Статус контейнера

![Запущенный контейнер со статусом healthy](screenshots/01-containers.png)

### Проверка HTTP-эндпоинта

![HTTP 200 OK](screenshots/02-health.png)

### Запуск от непривилегированного пользователя

![UID 100, пользователь app](screenshots/03-non-root.png)

### Размер образа

![Размер собранного образа](screenshots/04-image.png)
