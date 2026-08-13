.PHONY: init data build up down logs verify ps restart

init:
	./scripts/new-env.sh
	./scripts/prepare-data-dir.sh

data:
	./scripts/prepare-data-dir.sh

build:
	docker compose build

up:
	./scripts/prepare-data-dir.sh
	docker compose up -d --build

down:
	docker compose down

logs:
	docker compose logs -f --tail=200

ps:
	docker compose ps

restart:
	docker compose restart

verify:
	./scripts/verify.sh
