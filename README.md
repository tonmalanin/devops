# Лабораторная 4 - Kubernetes

Перенос проекта Docker Compose из лабораторной 2 в локальный Kubernetes (Minikube). Исходники Go и Dockerfile сохранены. Nginx проксирует запросы к `app:8080`, PostgreSQL (`db:5432`) использует PVC `pgdata`. Только Nginx имеет Service типа NodePort, остальные - ClusterIP. Приложение не обращается к БД. Сети Compose заменены общей сетью Kubernetes.

## Запуск

Нужны Docker, Minikube и kubectl. Docker должен быть запущен.

```bash
minikube start --driver=docker
kubectl config use-context minikube
docker build -t lab-app:1.0 .
minikube image load lab-app:1.0
```

Создайте `.env` из `.env.example`, если его ещё нет, и заполните POSTGRES_PASSWORD непустым паролем. Если используете существующий PVC, оставьте прежние учётные данные.

```bash
kubectl create secret generic postgres-secret --from-env-file=.env
kubectl apply -f kube/postgres.yaml
kubectl apply -f kube/app.yaml
kubectl apply -f kube/nginx.yaml
kubectl rollout status deployment/db --timeout=300s
kubectl rollout status deployment/app --timeout=300s
kubectl rollout status deployment/nginx --timeout=300s
kubectl get pods,svc,pvc
minikube service nginx --url
```

При повторном запуске с существующим Secret пропустите его создание. Для проверки HTTP подставьте URL, который вернула последняя команда:

```bash
curl -i URL/health
```

Ожидается HTTP 200 и `{"status":"ok"}`.

## Остановка

`minikube stop` - остановить локальный кластер, сохранив его состояние. Для удаления только рабочих нагрузок: `kubectl delete deployment app nginx db` и `kubectl delete service app nginx db`. PVC сохраняется. Удаление PVC или всего Minikube может привести к потере данных.

## Скриншоты

### Состояние кластера

![Узел Minikube в состоянии Ready](screenshots/01-nodes.png)

### Ресурсы Kubernetes

![Pods, Services и PVC](screenshots/02-resources.png)

### Проверка приложения через Nginx

![HTTP 200 OK через NodePort](screenshots/03-health.png)
