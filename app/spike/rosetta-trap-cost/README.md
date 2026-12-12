# rosetta-trap-cost

Benchmarks of hardware exceptions under Rosetta and in native arm64 code.

## Usage

With the Xcode command line tools:

```bash
./build.sh
./sigbench 200000
./sigbench_arm64 200000
./smcbench
```

`sigbench` and `sigbench_arm64` take the number of exceptions and, optionally, the number of busy
threads.
