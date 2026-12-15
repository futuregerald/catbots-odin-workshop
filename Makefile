ODIN ?= $(shell command -v odin || echo /opt/homebrew/bin/odin)
PYTHON ?= python3
PORT ?= 8686

.PHONY: assets check test test-all test-asan build run dev qa clean

assets:
	$(PYTHON) tools/gen_aseprite_sheets.py

check:
	$(ODIN) check server -strict-style -vet
	$(ODIN) check server -debug -strict-style -vet
	$(ODIN) check starter-project -strict-style -vet
	$(ODIN) check starter-project -debug -strict-style -vet
	$(ODIN) check tower-defense-starter -strict-style -vet
	$(ODIN) check tower-defense-starter -debug -strict-style -vet
	$(ODIN) check rest-api-starter -strict-style -vet
	$(ODIN) check rest-api-starter -debug -strict-style -vet
	$(ODIN) check exercises/capstone-breakout -strict-style -vet

test:
	$(ODIN) test server -debug -strict-style -vet
	$(ODIN) test starter-project -debug -strict-style -vet
	$(ODIN) test tower-defense-starter -debug -strict-style -vet
	$(ODIN) test rest-api-starter -debug -strict-style -vet

test-all: test

test-asan:
	$(ODIN) test starter-project -debug -sanitize:address
	$(ODIN) test tower-defense-starter -debug -sanitize:address
	$(ODIN) test rest-api-starter -debug -sanitize:address

build:
	mkdir -p bin
	$(ODIN) build server -out:bin/odin-lab-server -strict-style -vet

run:
	$(ODIN) run server -- --port $(PORT) --odin $(ODIN) --root $(CURDIR)

dev:
	$(ODIN) run server -debug -- --port $(PORT) --odin $(ODIN) --root $(CURDIR)

qa:
	node scripts/qa_verify.mjs

clean:
	rm -rf bin/odin-lab-server odin-lab-server *.dSYM
