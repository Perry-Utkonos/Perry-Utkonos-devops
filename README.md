# Perry-Utkonos: локальный запуск

Docker Compose для локального запуска приложения знакомств **Fate**: React/Vite frontend за Nginx, ASP.NET Core 10 API и PostgreSQL 17. Redis больше не нужен: новый backend использует собственный WebSocket-шлюз `/ws`, а не SignalR с Redis backplane. Исходники frontend и backend лежат в отдельных репозиториях; `scripts/prepare_sources.sh` скачивает выбранные ветки/коммиты в локальные игнорируемые каталоги `frontend/` и `backend/`.

## Быстрый запуск

Нужны Docker Engine с Compose v2 и Buildx, Git и Python 3. На Arch Linux:

```bash
sudo pacman -Syu --needed docker docker-compose docker-buildx git python
sudo systemctl enable --now docker.service
```

Затем:

```bash
git clone https://github.com/Perry-Utkonos/Perry-Utkonos-devops.git
cd Perry-Utkonos-devops
bash scripts/prepare_sources.sh
python3 scripts/init_env.py
sudo docker compose config --quiet
sudo docker compose up --build -d
sudo docker compose ps
```

Откройте <http://127.0.0.1:8080>. Порт меняется через `WEB_PORT` в локальном `.env`. По умолчанию сайт доступен только на этой машине.

`prepare_sources.sh` скачивает по умолчанию:

| Репозиторий | Ветка |
|---|---|
| [Perry-Utkonos-frontend](https://github.com/Perry-Utkonos/Perry-Utkonos-frontend) | `feat/perry-api-integration` |
| [Perry-Utkonos-backend](https://github.com/Perry-Utkonos/Perry-Utkonos-backend) | `feat/frontend-contracts` |

Для закрепления конкретных версий передайте коммиты или теги через переменные:

```bash
FRONTEND_REF=<commit-sha> BACKEND_REF=<commit-sha> bash scripts/prepare_sources.sh
```

Повторный запуск скрипта обновляет локальные копии, если в них нет незакоммиченных изменений.

## Что делает подготовка

1. Скачивает frontend и backend из GitHub в локальные каталоги `frontend/` и `backend/`.
2. `init_env.py` создаёт `.env` со случайными `POSTGRES_PASSWORD`, `JWT_SIGNING_KEY` и `WEB_PORT=8080` (права `0600`). Существующий файл не перезаписывается.
3. Docker Compose собирает оба приложения из их собственных `Dockerfile`.

Backend получает настройки через переменные окружения и при `Database__ApplySchema=true` сам создаёт схемы PostgreSQL (`identity`, `chat`, `profiles`, `matching`) при старте. Включены Auth, Chat и Social; внешние модули Scrapper/Recommendations выключены, чтобы демонстрация не зависела от доступа к сайту гороскопов.

## Как устроен запуск

- `postgres` — PostgreSQL 17, данные в volume `postgres_data`.
- `api` — ASP.NET Core 10 API на `http://api:8080` внутри сети Compose.
- `web` — Nginx раздаёт собранный frontend, проксирует `/api/`, `/auth/` и WebSocket `/ws` в API.

Наружу открыт только `127.0.0.1:8080`. PostgreSQL и API доступны только внутри сети Compose. Nginx не пишет query-параметры запросов в access log и отключает подробный error log для `/ws`, чтобы JWT в `access_token` не попадал в журналы.

## Управление и диагностика

```bash
sudo docker compose ps
sudo docker compose logs --tail=100 api
sudo docker compose logs --tail=100 web
sudo docker compose down
```

`down` сохраняет данные в volume. `down -v` удаляет базу — используйте только если данные больше не нужны. Проверка API: `curl http://127.0.0.1:8080/api/health`.

Если `web` не становится healthy, проверьте `sudo docker compose logs api`: при первом старте API применяет SQL-схемы и может занять несколько секунд. Для обновления приложения закрепите новые версии через `FRONTEND_REF`/`BACKEND_REF` (или обновите ветки) и выполните `sudo docker compose up --build -d`.

## Демонстрация и тестовые анкеты

При запуске сервис `seed` загружает в PostgreSQL 30 демонстрационных анкет из файла `seed/profiles.sql` (идемпотентно, после создания схем API). Данные хранятся в БД; frontend получает анкеты, фото, лайки, совместимость и историю чатов только через API.

Пароль у всех демо-аккаунтов: `Demo12345!`

Логины: `mila`, `leo`, `anya`, `sasha`, `ivan`, `daria`, `maksim`, `elena`, `kirill`, `olga`, `artem`, `sofia`, `dima`, `vika`, `roma`, `katya`, `pavel`, `alina`, `denis`, `nastya`, `igor`, `yulia`, `sergey`, `polina`, `anton`, `marina`, `vlad`, `ksenia`, `gleb`, `tanya`.

Для проверки знакомства зарегистрируйте свой аккаунт, поставьте лайк анкете, затем войдите под этим демо-логином и поставьте лайк в ответ. Либо войдите как `mila`/`leo` или `anya`/`sasha` — между ними уже созданы мэтчи и переписка.
