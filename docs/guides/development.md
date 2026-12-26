# Development

## Required toolchain

The repository pins its toolchain in [`.tool-versions`](../../.tool-versions):

- Erlang/OTP `29.2.1`
- Gleam `1.19.2`

Install the versions with a version manager that reads `.tool-versions`, such
as [mise](https://mise.jdx.dev/) or [asdf](https://asdf-vm.com/), from the
repository root:

```sh
mise install
# or
asdf install
```

GitHub Actions installs the same versions from `.tool-versions` with
[`erlef/setup-beam`](https://github.com/erlef/setup-beam).

## Runtime package

The Gleam package lives in [`apps/runtime/`](../../apps/runtime/). Run all
Gleam commands from that directory.

```sh
cd apps/runtime
```

Run the application:

```sh
gleam run
```

Format the source, or check formatting without writing changes:

```sh
gleam format
gleam format --check
```

Type check the package:

```sh
gleam check
```

Run the complete test suite without filters:

```sh
gleam test
```

## Selective test execution

`unitest` discovers the `_test` functions in `test/` and supports filtering
through arguments after `gleam test --`.

Run one test or several named tests:

```sh
gleam test -- --test ningyoshi_test.startup_message_test
gleam test -- --test test_one --test test_two
```

Run all tests in a file:

```sh
gleam test -- test/ningyoshi_test.gleam
```

Tag a test in the source, then run tests with that tag:

```gleam
pub fn expensive_test() {
  use <- unitest.tag("slow")
  // test body
}
```

```sh
gleam test -- --tag slow
```

Use `--trace` to print each test as it finishes, including its order.

## Reproducible randomized order

`gleam test` runs tests in a random order and prints the seed it used.
Repeat a specific order with `--seed`:

```sh
gleam test -- --seed 12345
gleam test -- --seed 12345 --trace
```

The same seed and test set produce the same order. Use a different seed when
checking that tests do not depend on execution order.
