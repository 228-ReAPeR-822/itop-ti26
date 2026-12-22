# iTop ITSM & Helpdesk (Docker)

Self-hosted ITSM/Helpdesk для интернет-провайдера: iTop 3.2.2 + MariaDB 11.4 + Nginx (TLS) + Mailpit.

## Состав стека и ресурсы

- `vbkunin/itop:3.2.2` — веб-приложение iTop (PHP 8.3, Apache 2.4; квота: 1.5 CPU, 2 ГБ RAM)
- `mariadb:11.4` — база данных (`--max-allowed-packet=32M`; квота: 1.0 CPU, 512 МБ RAM)
- `nginxinc/nginx-unprivileged:1.27-alpine` — reverse proxy, TLS, заголовки безопасности, rate limiting (квота: 0.5 CPU, 128 МБ RAM)
- `axllent/mailpit:v1.35.1` — локальный SMTP-перехватчик писем (квота: 0.25 CPU, 128 МБ RAM)
- `alpine:3.20` — служебные init-контейнеры (`certgen`, `itop-init`)

## Установка

1. Подготовить окружение:
```bash
cp .env.example .env
chmod 600 .env
# отредактировать пароли и DOMAIN в .env
```

2. Добавить домен 3-го уровня в `/etc/hosts`:
```bash
echo "127.0.0.1 itop.helpdesk.local" | sudo tee -a /etc/hosts
```

3. Запустить стек:
```bash
docker compose up -d
docker compose ps
```

4. Первичная настройка:
- Открыть `https://itop.helpdesk.local` и пройти мастер установки (хост БД: `db`, логин/пароль/база из `.env`, URL приложения: `https://itop.helpdesk.local`).
- После завершения установки заблокировать конфиг на запись:
```bash
docker exec itop-app chmod 444 /var/www/html/conf/production/config-itop.php
```

## Доступ

- Приложение и портал абонентов: `https://itop.helpdesk.local`
- Почта (Mailpit): `http://127.0.0.1:8025`

## Бэкап и восстановление

```bash
./scripts/backup.sh
./scripts/restore.sh
```

Дампы БД и архивы файлов сохраняются в `backups/` (исключён из Git).

## Безопасность и архитектура

- **Сетевая изоляция:** наружу открыты только порты 80/443 (Nginx); БД и приложение работают во внутренней bridge-сети `itop_net`; интерфейс Mailpit привязан к `127.0.0.1:8025`.
- **Периметр и заголовки:** TLS 1.2/1.3, редирект HTTP→HTTPS, HSTS, CSP, `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`, `Permissions-Policy`. Доступ к `/conf/`, `/log/`, `/setup/` и исполнение скриптов в `/data/` и `/env-production/` заблокированы на уровне Nginx.
- **Защита входа и контента:** `rate limiting` в Nginx (`10r/m` на точки входа и API), закрытая саморегистрация (учётные записи и RBAC-профили назначаются администратором вручную), встроенный санитайзер HTML и журнал аудита изменений (вкладка «История»).
- **Компенсирующие меры:**
  - В редакции `iTop 3.2.2 Community` встроенная 2FA/MFA отсутствует (поддерживается с ветки 3.3.0) — компенсируется закрытой регистрацией, HTTPS, rate limiting и ограничением доступа на периметре.
  - Для `itop-app` (`phusion/baseimage`) полный `read_only` не применяется из-за требований супервизора; компенсировано изоляцией в `itop_net`, лимитами CPU/RAM/PIDs и правами `444` на `config-itop.php`.
- **Мониторинг и обновления:** для всех постоянных сервисов настроены Docker `HEALTHCHECK` и ротация логов (`json-file`). Обновление тегов образов проводится ежемесячно после проверки на тестовом стенде.
