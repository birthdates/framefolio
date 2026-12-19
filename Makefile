.PHONY: all build test run demo bench clean

all: build

build:
	zig build -Doptimize=ReleaseSafe

test:
	zig build test

run: build
	./zig-out/bin/framefolio --help

demo: build
	./zig-out/bin/framefolio serve demo

bench: build
	./zig-out/bin/framefolio bench 1000

clean:
	rm -rf .zig-cache zig-out demo/public demo/.framefolio
