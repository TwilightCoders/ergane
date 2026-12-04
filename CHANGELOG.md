# CHANGELOG

## [Unreleased]

## [0.3.1] - 2026-12-03

### Added
- **`option ..., repeatable: true`** collects every occurrence of an option into an Array, in the order given: `--env A=1 -e B=2 --env=C=3` gives `["A=1", "B=2", "C=3"]`. Not given, it is an empty list, a fresh one per command instance; a `default:` is a list too, and values on the command line replace it rather than add to it. Help shows `(repeatable)`. A flag cannot be repeatable (it has no value to repeat), and declaring one raises `ArgumentError`. Before this, a second occurrence silently replaced the first.

## [0.3.0] - 2026-09-14

### Added
- **`argument ..., raw: true`** — marks a positional whose value is literal text the CLI does not get to interpret (keystrokes, a message body, a shell fragment). A leading `-` there is data, not a mistyped flag. `Command.argument_raw?(index)` answers per slot, so a consumer rejecting stray flags can exempt exactly that argument and nothing around or past it. An index beyond the declarations is never raw.

### Fixed
- **Re-declaring an `argument` now replaces it in place instead of appending a second copy.** `option` was always keyed by name; `argument` pushed onto an Array, so any second evaluation of a command's class body (a Zeitwerk reload, a `load` in a spec) doubled every argument list. Because positionals are matched by index, `[name, keys]` became `[name, keys, name, keys]` and index 2 — a `required: true` argument — could not be filled by any two-word invocation, so `input sess -abc` reported `Missing required argument: <name>` with `<name>` plainly supplied. Declaration order of the first appearance is preserved.

## [0.2.0] - 2026-05-25

### Changed
- **Unknown subcommands on a command group now raise `CommandNotFound`** (with a did-you-mean suggestion) and exit non-zero, instead of silently printing help. Scoped to command groups — leaf commands still treat unmatched tokens as positional arguments.
- **Positional `argument` declarations are now enforced.** Required-ness is derived from the command's `run` signature — a required parameter (`run(name)`) makes the argument required, while an optional one (`run(name = nil)`) or a splat (`run(*)`) makes it optional; an explicit `required:` on the `argument` overrides the signature. A missing required argument raises `MissingArgument`; an absent optional argument takes its `default:`; values are coerced to the declared `type:` (`String` is identity, `Integer`/`Float` via Kernel conversion raising `InvalidOption` on bad input). Previously these keywords affected only help text.

### Added
- `Ergane::DSL::Macros.dsl_value` — a class-level getter/setter accessor generator used by the DSL.

### Fixed
- `PathRegistry#abbreviate` now expands its input before matching (mirroring `#register`), so abbreviation is consistent across platforms (notably Windows, where un-expanded inputs failed to match drive-qualified prefixes) and accepts `~`-relative input.
- `OptionParser#order_recognized!` no longer drops the trailing tokens of a multi-token unknown option, and preserves argument order.
- `String#blank?` is guarded against external definitions (e.g. ActiveSupport) instead of unconditionally overriding them.
- Tool-rooted abstract intermediate commands are no longer stranded in the tool's registry when marked abstract.

### Internal
- Command registration unified into a single `register!` path (removed the duplicate `define_singleton_method`'d `inherited`/`inherited_command_name_set` hooks).
- `HelpFormatter` renders through a shared `section` helper with a per-render color cycler (no module-level mutable state).
- `Util::Debug` is no longer packaged in the gem (dev-only tooling).

## [0.1.0] - 2026-05-25

First release of the rewritten framework. A near-complete rewrite of the
original `0.0.1` proof of concept.

### Added
- Dual DSL: class-based and block-based command definitions, both producing the same command tree
- Zeitwerk autoloading
- Recursive subcommand resolution via Runner
- Tool base class with auto-created command base (`MyTool::Command`)
- Custom `command_class` for shared command behavior
- Abstract commands for grouping shared options
- Colorized help output with box-drawing characters
- Did-you-mean suggestions for unknown commands (Levenshtein)
- `--help` and `--version` flag handling
- Options, flags, and positional arguments, with optional values for options
- Path abbreviation registry (`Ergane.paths` / `PathRegistry`): collapses registered prefixes (default `$HOME` → `~`), longest-prefix-wins and boundary-safe; commands call `abbreviate_path`
- Interactive output helpers: `Ergane::Formatter.confirm?` and `Ergane::Formatter.time_ago`
- Core extensions (`blank?`, `present?`, `try`, `underscore`, `demodulize`, `Array.wrap`, `Hash#&`)
- `OptionParser#order_recognized!` for multi-level flag passthrough

## [0.0.1] - 2023-05-08

- Initial release
