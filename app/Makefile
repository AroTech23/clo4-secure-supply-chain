.PHONY: validate test build up down logs

validate:
	docker compose config -q

test:
	./scripts/ci/test-all.sh

build:
	docker compose build

up:
	docker compose build && docker compose up -d

down:
	docker compose down

logs:
	docker compose logs -n 100
