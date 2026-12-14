ODIN ?= $(shell command -v odin || echo /opt/homebrew/bin/odin)
PORT ?= 8686

.PHONY: check test build run dev qa clean

check:
	$(ODIN) check server -strict-style -vet
	$(ODIN) check server -debug -strict-style -vet
	$(ODIN) check starter-project -strict-style -vet
	$(ODIN) check starter-project -debug -strict-style -vet
	$(ODIN) check exercises/capstone-breakout -strict-style -vet

test:
	$(ODIN) test server -debug -strict-style -vet
	$(ODIN) test starter-project -debug -strict-style -vet

build:
	$(ODIN) build server -out:odin-lab-server -strict-style -vet

run:
	$(ODIN) run server -- --port $(PORT) --odin $(ODIN) --root $(CURDIR)

dev:
	$(ODIN) run server -debug -- --port $(PORT) --odin $(ODIN) --root $(CURDIR)

qa:
	node scripts/qa_verify.mjs

clean:
	rm -f odin-lab-server
