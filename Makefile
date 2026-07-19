.PHONY: help fmt vet test test-race verify run opensearch-up opensearch-down

help:
	@echo "Available targets: fmt vet test test-race verify run opensearch-up opensearch-down"

fmt:
	gofmt -w main.go

vet:
	go vet ./...

test:
	go test -v ./...

test-race:
	go test -race ./...

verify: fmt vet test test-race

run:
	go run .

opensearch-up:
	docker compose up -d --wait

opensearch-down:
	docker compose down
