BUILD_DIR := build
FIGHTER_DIR := $(BUILD_DIR)/fighters
ENGINE_BIN := engine/target/release/polyglot-engine

.PHONY: all engine fighters fighter-asm fighter-c fighter-rust fighter-go run clean

all: engine fighters

run: all
	./run.sh

engine:
	cargo build --release --manifest-path engine/Cargo.toml

fighters: fighter-asm fighter-c fighter-rust fighter-go

$(FIGHTER_DIR):
	mkdir -p $(FIGHTER_DIR)

fighter-asm: $(FIGHTER_DIR)
	nasm -f elf64 fighters/asm/main.asm -o $(FIGHTER_DIR)/asm.o
	ld $(FIGHTER_DIR)/asm.o -o $(FIGHTER_DIR)/asm
	rm -f $(FIGHTER_DIR)/asm.o

fighter-c: $(FIGHTER_DIR)
	gcc -O2 -Wall -Wextra fighters/c/main.c -o $(FIGHTER_DIR)/c

fighter-rust: $(FIGHTER_DIR)
	rustc -O fighters/rust/main.rs -o $(FIGHTER_DIR)/rust

fighter-go: $(FIGHTER_DIR)
	go build -o $(FIGHTER_DIR)/go fighters/go/main.go

clean:
	rm -rf $(BUILD_DIR)
	cargo clean --manifest-path engine/Cargo.toml
