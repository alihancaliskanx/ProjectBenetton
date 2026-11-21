BUILD_DIR := build
FIGHTER_DIR := $(BUILD_DIR)/fighters
ENGINE_BIN := engine/target/release/polyglot-engine

.PHONY: all engine fighters fighter-asm fighter-c fighter-cpp fighter-rust fighter-go fighter-java fighter-csharp run clean

all: engine fighters

run: all
	./run.sh

engine:
	cargo build --release --manifest-path engine/Cargo.toml

fighters: fighter-asm fighter-c fighter-cpp fighter-rust fighter-go fighter-java fighter-csharp

$(FIGHTER_DIR):
	mkdir -p $(FIGHTER_DIR)

fighter-asm: $(FIGHTER_DIR)
	nasm -f elf64 fighters/asm/main.asm -o $(FIGHTER_DIR)/asm.o
	ld $(FIGHTER_DIR)/asm.o -o $(FIGHTER_DIR)/asm
	rm -f $(FIGHTER_DIR)/asm.o

fighter-c: $(FIGHTER_DIR)
	gcc -O2 -Wall -Wextra fighters/c/main.c -o $(FIGHTER_DIR)/c

fighter-cpp: $(FIGHTER_DIR)
	g++ -O2 -std=c++20 -Wall -Wextra fighters/cpp/main.cpp -o $(FIGHTER_DIR)/cpp

fighter-rust: $(FIGHTER_DIR)
	rustc -O fighters/rust/main.rs -o $(FIGHTER_DIR)/rust

fighter-go: $(FIGHTER_DIR)
	go build -o $(FIGHTER_DIR)/go fighters/go/main.go

fighter-java: $(FIGHTER_DIR)
	mkdir -p $(FIGHTER_DIR)/java
	javac -d $(FIGHTER_DIR)/java fighters/java/Main.java

fighter-csharp: $(FIGHTER_DIR)
	mcs -optimize+ -out:$(FIGHTER_DIR)/csharp.exe fighters/csharp/Main.cs

clean:
	rm -rf $(BUILD_DIR)
	cargo clean --manifest-path engine/Cargo.toml
