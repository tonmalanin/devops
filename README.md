# Лабораторная 5 - Jenkins

Два Jenkins Pipeline job реализуют сборку и развёртывание Go-приложения. `lab-build` компилирует приложение, выполняет статический анализ (`go vet`) и unit-тесты, формирует отчёт Allure и публикует бинарный файл в Nexus. Затем автоматически запускается `lab-deploy`, который скачивает выбранную версию артефакта, развёртывает её через Ansible и проверяет `/health`.

## Запуск инфраструктуры

Требуются Docker, Docker Compose и Git. Порты 8080–8082 должны быть свободны.

```sh
cp .env.example .env
# Указать собственный TARGET_PASSWORD в .env
docker compose up -d --build
docker compose ps
```

Jenkins доступен на http://localhost:8080, Nexus на http://localhost:8081. Приложение после деплоя доступно на http://localhost:8082.

## Настройка Nexus

Получить первоначальный пароль:

```sh
docker compose exec -T nexus cat /nexus-data/admin.password
```

Войти как `admin`, задать новый пароль и отключить анонимный доступ. Настройки Base URL оставить по умолчанию. В Settings/Repositories/Create repository создать репозиторий `raw (hosted)` с именем `lab-app`, blob store `default` и Deployment policy `Allow redeploy`.

## Настройка Jenkins

```sh
docker compose exec -T jenkins cat /var/jenkins_home/secrets/initialAdminPassword
```

Разблокировать Jenkins, завершить первоначальную настройку, создать администратора и оставить Jenkins URL `http://localhost:8080/`. Необходимые плагины уже устанавливаются при сборке образа. Дополнительная установка плагинов не требуется.

В Manage Jenkins/Tools/Allure Commandline добавить установку `allure` и включить автоматическую установку Allure 3.

В Manage Jenkins/Credentials/System/Global credentials создать две записи типа Username with password:

| ID | Username | Password |
|---|---|---|
| `nexus_cred` | `admin` | Новый пароль Nexus |
| `target_cred` | `admin` | `TARGET_PASSWORD` из `.env` |

## Создание Pipeline job

Исходный код должен быть доступен в ветке `jenkins` Git-репозитория. Создать два задания New Item/Pipeline:

| Поле | lab-build | lab-deploy |
|---|---|---|
| Definition | Pipeline script from SCM | Pipeline script from SCM |
| SCM | Git | Git |
| Repository URL | URL репозитория проекта | Тот же URL |
| Branch Specifier | `*/jenkins` | `*/jenkins` |
| Script Path | `Jenkinsfile` | `Jenkinsfile.deploy` |

Для приватного репозитория настроить SCM credentials. Оба задания необходимо сохранить до запуска сборки.

## Сборка и развёртывание

Запустить Build Now у `lab-build`. После публикации бинарника первый pipeline автоматически запускает `lab-deploy`, передавая номер сборки в `ARTIFACT_VERSION`. Дождаться успешного завершения обоих заданий.

При первом запуске `lab-deploy` параметр может ещё не быть зарегистрирован в Jenkins. Если первый автоматический деплой завершился ошибкой скачивания, проверить наличие артефакта в Nexus и регистрацию параметра, затем повторно запустить `lab-build`. Для ручного деплоя выбрать Build with Parameters у `lab-deploy` и указать номер существующей успешной сборки.

## Проверка

```sh
docker compose ps
curl -i http://localhost:8082/health
```

Ожидается HTTP 200 OK и `{"status":"ok"}`. В Jenkins открыть Allure Report успешной сборки: три теста должны быть пройдены. В Nexus/Browse/lab-app проверить наличие бинарника по пути `<BUILD_NUMBER>/lab-app`. В Console Output задания `lab-deploy` проверить `PLAY RECAP` с `failed=0` и `Finished: SUCCESS`.

## Скриншоты

### Запущенные контейнеры

![Docker Compose](screenshots/01-containers.png)

### Сборка приложения

![Build pipeline](screenshots/02-build.png)

### Результаты тестирования Allure

![Allure Report](screenshots/03-allure.png)

### Артефакт в Nexus

![Nexus artifact](screenshots/04-nexus.png)

### Развёртывание через Ansible

![Deploy pipeline](screenshots/05-deploy.png)

### Проверка приложения

![HTTP health check](screenshots/06-health.png)

## Остановка

```sh
docker compose down
```

Тома Jenkins и Nexus сохраняются. Не используйте `-v`, если нужно сохранить настройки и артефакты. После пересоздания `apphost` повторите деплой.
