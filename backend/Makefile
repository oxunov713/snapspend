.PHONY: db run build vet test up down

db:
	docker compose up -d db

run:
	set -a && . ./.env && set +a && go run ./cmd/api

build:
	go build -o bin/api ./cmd/api

vet:
	gofmt -l . && go vet ./...

test:
	go test ./...

# API + database together in Docker
up:
	docker compose --profile full up --build

down:
	docker compose --profile full down
