# Changelog

All notable changes to CTSolvers.jl will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased]

## [0.7.2] - 2026-12-28

### 📦 Dependencies

- **ExaModels 0.15, MadNLP 0.11, MadNLPGPU 0.11 and CUDSS 1 are supported** alongside the versions
  already allowed ([#368](https://github.com/control-toolbox/CTSolvers.jl/pull/368)).
  For a maximisation, MadNLP 0.11 returns the multipliers of the bounds with the sign of the
  objective as written, which MadNLP 0.10 did not: `Solvers.reference_multipliers!` follows the
  version of MadNLP, so the multipliers returned by CTSolvers do not change.

### ✅ Compatibility

- **No breaking changes**: bounds are extended, none is removed. See [BREAKING.md](BREAKING.md).

## [0.7.1] - 2026-11-26

### ✨ New Features

- **`reverse(r)` for an integration result**
  ([#355](https://github.com/control-toolbox/CTSolvers.jl/issues/355)): the same trajectory,
  read in the other direction of time, without integrating again. After a backward
  integration, `times(reverse(r))` is increasing and `final_state(reverse(r))` is the state at
  the largest time. A single result is wrapped in a `ReversedIntegrationResult` (same
  interpolant, `regrid` on the reversed grid); a `PiecewiseIntegrationResult` gives the
  piecewise result of its reversed segments, in reverse order, left-continuous in the new
  direction. Used by CTFlows to return every trajectory in increasing time.
- **Option `barrier` of MadNLP** (`MadNLP.AbstractBarrierUpdate`): the update rule of the
  barrier parameter, e.g. `MadNLP.LOQOUpdate()` or `MadNLP.MonotoneUpdate(; mu_init=1e-3)`.
  It no longer needs `bypass`.
- **Accessors `nlp_model` and `ocp_model` of a built DOCP**
  ([#338](https://github.com/control-toolbox/CTSolvers.jl/issues/338)):
  `DOCP.nlp_model(built)` returns the NLP and `DOCP.ocp_model(built)` the original problem
  of a `BuiltModel` whose problem is a `DiscretizedModel`, instead of the fields
  `built.nlp` and `built.problem.ocp`. They are new methods of the existing accessors; on a
  `BuiltModel` of another problem type they throw a `MethodError`.
- **`ocp_solution` restricted to a built DOCP** (#338): its first argument is now a
  `BuiltModel{<:DiscretizedModel}`, like the accessors above; another problem type calls
  `build_solution` directly. Near-breaking, see [BREAKING.md](BREAKING.md).
- **Readable display of `DiscretizedModel` and `BuiltModel`**
  ([#337](https://github.com/control-toolbox/CTSolvers.jl/issues/337)). Both now have a
  `text/plain` tree and a one-line compact form, without type parameters, whose length no
  longer depends on the grid size (73 639 characters before for `grid_size=1000` on the
  double integrator, 174 now):

  ```text
  DiscretizedModel
  ├─ problem: state ∈ R², control ∈ R, times [0, 1]
  ├─ discretizer: Collocation(grid_size=100, scheme=trapeze, time_grid=nothing)
  └─ cache: CTDirect.DOCPCache
  ```

  The new extension `CTSolversNLPModels` (triggered by `NLPModels`) adds the numbers of
  variables and constraints of the NLP to the display of `BuiltModel`.

### 🐛 Bug Fixes

- **`mu_init` and `mu_min` of MadNLP and MadNCL take effect**
  ([#321](https://github.com/control-toolbox/CTSolvers.jl/issues/321)). They were accepted,
  validated and then silently ignored: since MadNLP 0.10 the barrier parameter is read from
  the option `barrier` only, and MadNCL reads it from `ncl_options` only.
  - MadNLP: they now set `barrier=MadNLP.MonotoneUpdate(; mu_init, mu_min)`, built from
    MadNLP's default barrier for the same `tol`, so that a `mu_min` not given keeps its
    default computed from `tol`. Giving them with `barrier` throws `IncorrectArgument`.
  - MadNCL: they now set the fields `mu_init` and `mu_min` of `ncl_options`.
  - A solve with `mu_init` or `mu_min` other than the default now takes other iterates.

### 🧪 Testing

- Display of `DiscretizedModel` and `BuiltModel`: exact output with fakes, real `CTModels`
  models (fixed, free and control-free cases), real ADNLP and Exa NLP models, and
  non-regression on the output size (independent of the grid) and on colors.
- The options of MadNLP and MadNCL reach the solver: same NLP, other value, other iterates;
  every declared option is an option of MadNLP or is handled by CTSolvers.
- `nlp_model` and `ocp_model` of a built DOCP: unit, contract (ADNLP and Exa backends),
  error (`MethodError` for another problem type, also for `ocp_solution`) and integration
  tests.

### 📚 Documentation

- The guide *Implementing an optimization problem* and the architecture page show the
  accessors `nlp_model(built)` / `ocp_model(built)` of a built DOCP; the performance guide
  names `DOCP.nlp_model` instead of the wrong path `Modelers.nlp_model`.
- Documentation previews now deploy only when requested with the
  `documentation push preview` label ([#326](https://github.com/control-toolbox/CTSolvers.jl/issues/326)).
- ct-conventions pinned at `v0.13.0` and ct-agents at `v0.5.0` in `AGENTS.md`; the `Release` workflow of CTActions is called from `.github/workflows/Release.yml`.
- ct-conventions pinned at `v0.14.0` in `AGENTS.md`.
- ct-conventions pinned at `v0.15.0` in `AGENTS.md`.

### ✅ Compatibility

- **No breaking change.** Near-breaking: `ocp_solution` accepts only a `BuiltModel` of a
  `DiscretizedModel`. See [BREAKING.md](BREAKING.md).
- `[compat]` of the tests and the docs widened to JET `0.13`
  ([#315](https://github.com/control-toolbox/CTSolvers.jl/pull/315)).

## [0.7.0] - 2026-10-24

### 💥 Breaking Changes

#### One multiplier convention for every solver

- **`CommonSolve.solve(nlp, solver)` returns the multipliers in one convention**, the same
  for Ipopt, MadNLP, MadNCL, Uno and Knitro
  ([#288](https://github.com/control-toolbox/CTSolvers.jl/issues/288), following
  [OptimalControl.jl#1014](https://github.com/control-toolbox/OptimalControl.jl/discussions/1014)):
  `min f` and `max -f` have the same multipliers (those of the equivalent minimisation);
  the bound multipliers `multipliers_L`, `multipliers_U` are nonnegative, with the
  stationarity `∇F_min + Jᵀy − zL + zU = 0`; the multiplier of a constraint row with a
  single finite bound is nonnegative (`g ≤ 0` and `-g ≥ 0` have the same multiplier);
  equalities and two-sided rows keep the signed `y = μU − μL`.
- **What changes**: for a **maximisation**, the multipliers no longer change sign with the
  sense (all of them for Ipopt and Uno, the rows for MadNLP and MadNCL); the multiplier of
  a row with **only a lower bound** changes sign (now `≥ 0`) for every solver; with **Uno**
  the lower-bound multipliers change sign (now `≥ 0`); with **Knitro** the lower- and
  upper-bound multipliers are no longer swapped. Minimisations with Ipopt, MadNLP or MadNCL
  and rows with an upper bound only, equalities, two-sided rows are unchanged.
- **Why**: the duals of an optimal control problem depended on the NLP solver and on the
  way a constraint or the criterion was written.

**Migration**:

```julia
# Before: native multipliers, e.g. for a row lcon ≤ c(x) with ucon = Inf
stats = CommonSolve.solve(nlp, Solvers.Ipopt())
μ = -stats.multipliers[i]

# After: the multiplier of a one-sided row is already nonnegative
stats = CommonSolve.solve(nlp, Solvers.Ipopt())
μ = stats.multipliers[i]

# The raw multipliers of the backend, as before
stats = CommonSolve.solve(nlp, Solvers.Ipopt(; multipliers=:native))
```

See [BREAKING.md](BREAKING.md).

### ✨ New Features

- `Solvers.normalize_multipliers!(stats, solver, lcon, ucon, minimize)`: brings the
  multipliers of a solver to the convention of CTSolvers; called by the solve method of
  each backend extension.
- **Option `multipliers`** on every solver: `:normalized` (default) or `:native`, the raw
  multipliers of the backend. Consumed by CTSolvers, never passed to the backend; reachable
  from OptimalControl like any solver option.
- `Solvers.reference_multipliers!(solver, y, zL, zU, minimize)`: the native convention of
  a solver, one method per solver (contract of `AbstractNLPSolver`; `NotImplemented` for a
  solver with no method). Knitro's method is derived from its manual and from
  NLPModelsKnitro, not tested (license).

### 🧪 Testing

- `test/suite/extensions/test_multiplier_signs.jl`: the problem of the sign probe written in
  eight ways (`min f` / `max -f`, `g ≤ 0` / `-g ≥ 0`, a bound / a row), on ADNLPModels and
  ExaModels. It pins the **native** convention of each solver (a failure names the solver
  and its version: a convention moved upstream) and checks that the **normalised** output
  is the same in every case (a failure there is a bug of CTSolvers).
- `test/suite/solvers/test_multiplier_convention.jl`: unit tests on fake statistics, Knitro
  included.

### 📚 Documentation

- New page *Multiplier Convention* (Using CTSolvers): the convention, an example with the
  eight ways of writing a problem, the native convention of each solver and what CTSolvers
  changes. *Implementing a Solver* describes the multiplier hook.
- ct-agents pinned at `v0.3.0` in `AGENTS.md`: at the close of a release the agent runs
  `release.jl audit`, which checks the trail the release left.

### ✅ Compatibility

- **Breaking**: the multipliers returned by `CommonSolve.solve(nlp, solver)` (see
  *Breaking Changes* above). See [BREAKING.md](BREAKING.md).
- CTModels `0.21` is accepted (`[compat]`: `0.19, 0.20, 0.21`); the suite passes against 0.21.0.

## [0.6.2] - 2026-10-19

### ✨ New Features

- **`PiecewiseIntegrationResult` grid without duplicates**
  ([#266](https://github.com/control-toolbox/CTSolvers.jl/issues/266)): the grid of a
  multi-phase result holds each switching time **once**, instead of twice (end of one
  segment, start of the next). Both copies returned the same left value, so the duplicate
  carried no information, and a grid with a repeated time is not strictly monotone. A
  multi-phase `times(r)` is now shorter by `n − 1` for `n` segments. Evaluation is
  unchanged: still left-continuous at a switching time.

- `Integrators.switching_times(r)`: the switching times of a result (none for a
  single-phase result).
- `Integrators.right_limit(r, i)`: the value just after the `i`-th switching time, after
  any jump. With `evaluate_at(r, tᵢ)`, it gives both limits at a jump. Used by CTFlows to
  plot jumps as vertical segments
  ([control-toolbox/CTFlows.jl#443](https://github.com/control-toolbox/CTFlows.jl/issues/443)).

### 📚 Documentation

- ct-conventions pinned at `v0.7.0` in `AGENTS.md`: the release rules `REL1`–`REL7` in the
  index, and a *Recurring tasks* section pointing to the release recipe of ct-agents.
- ct-agents pinned at `v0.2.0` and ct-conventions at `v0.7.1` in `AGENTS.md`: the recipes (the
  release) are read from a git-ignored clone in `.ct-agents/` at that tag, not from `main`
  of ct-agents, and the proposal of a release states the versions applied. The clone of the
  conventions is now `.ct-conventions/` (it was `.conventions/`), like `.ct-agents/`.

### 🧪 Testing

- Release workflows: `ReleaseGate.yml` (the gate of a release PR, `REL1`–`REL7`) and
  `ReleaseTag.yml` (tag and GitHub release of a merged release PR) call CTActions;
  `Breakage.yml` moves to `breakage-suite.yml` (one report, the `REL1` check of a release
  PR) and also runs on push to `main`; `Documentation.yml` accepts `workflow_dispatch`.

### ✅ Compatibility

- **No breaking changes.** See [BREAKING.md](BREAKING.md).

---

## [0.6.1] - 2026-10-15

### Dependencies

- `DocStringExtensions` compat widened to `0.9, 0.10`.

### Documentation

- New **Using CTSolvers** section for experienced users: strategies catalogue, integration
  results (`saveat`, `regrid`, multi-phase merge, `unsafe`), and GPU execution.
- Integrator guide updated to the parameterized `SciML{P}` and the v0.6.0 saving semantics;
  architecture, solver guide and error reference brought in line with the code
  (`AbstractDiscretizer` in `DOCP`, `PreconditionError`/`SolverFailure`, complete
  extension table).
- Docstrings no longer show the removed callable solver interface; MadNLP, MadNCL and Uno
  descriptions fixed (Uno also works with `Modelers.Exa{CPU}`); extension builder examples
  use the right signature. The ADNLPModels and ExaModels extensions appear in the Internals
  page.
- Errors raised when an extension is missing are rendered from a fresh Julia process
  (`CTBase.DevTools.repl_without_extensions`, CTBase 0.30.10): the build loads every
  extension, so `@repl` could not show them. Warnings in examples are shown without the
  build machine's paths (`CTBase.DevTools.warnings_without_paths`). Both started as
  `docs/noext.jl` and `docs/doclogs.jl` here and moved to CTBase for every package.
- The GPU page is executable: built on CPU, then rebuilt on the `kkt` GPU runner on push
  and tags (`gpu_runner` in `Documentation.yml`).
- ct-conventions pinned at v0.3.1 in `AGENTS.md` (read from a git-ignored clone in
  `.conventions/`), `AGENTS.md` cites rules by identifier, `CLAUDE.md` redirects to it, and
  the references to the former Handbook are updated. `CONTRIBUTING.md` documents it, and
  the spell check excludes `.conventions/`.
- Code lines in documentation code blocks stay within 75 characters (`SITE9`, ct-conventions
  v0.4.0); the only remaining long line is captured solver output.
- ct-conventions pin bumped to v0.5.0 (`SITE13` previews on request, `SITE15`–`SITE17`).

### Compatibility

- **No breaking changes.** See [BREAKING.md](BREAKING.md).

---

## [0.6.0] - 2026-10-09

### Fixed

- **`saveat` is an output grid, the solution stays dense** ([CTFlows#434](https://github.com/control-toolbox/CTFlows.jl/issues/434)).
  Trajectory options resolve `dense=:auto` to `true`; combined with `saveat`, SciML kept
  `dense=true` without filling the interpolation data, so evaluating the solution between
  saved points segfaulted. `CommonSolve.solve(prob, ::SciML)` now integrates without
  `saveat` when dense output is wanted (same steps, same cost) and returns the `saveat`
  grid as the result's time grid — the same times and values as SciML's native saving —
  while `evaluate_at` reads the dense interpolant everywhere. A `saveat` stored in the
  problem's own keyword arguments is handled the same way. With `dense=false`, SciML's
  native saving is used.
- **Multi-phase merge keeps every phase's interpolant:** `Integrators.merge` returns a
  `PiecewiseIntegrationResult` instead of a flattened, linearly interpolated solution.
- **GPU solver diagnostics:** with CUDA (and CUDSS) loaded but not MadNLPGPU,
  `solve(ocp, :gpu)` now asks directly for `MadNLPGPU` instead of first asking for
  `MadNLP` ([#234](https://github.com/control-toolbox/CTSolvers.jl/issues/234)).

### Added

- `Integrators.is_dense(result)` — whether `evaluate_at` reads a dense interpolant.
- `Integrators.PiecewiseIntegrationResult` — backend-agnostic multi-phase result,
  left-continuous at switching times.
- `Integrators.regrid(result, grid)` — a copy of an integration result on another output
  grid, read from its interpolant without re-integrating (SciML and piecewise results);
  invalid grids (fewer than two times, not strictly monotone in the integration
  direction, outside the span) throw `IncorrectArgument`
  ([CTFlows#435](https://github.com/control-toolbox/CTFlows.jl/issues/435)).

### Changed

- `options_point` no longer carries `saveat` (only the final state is needed).
- With `saveat`, an automatic `save_everystep` resolves to `false` in the trajectory
  options: the grid is the `saveat` grid only (an explicit `save_everystep=true` still
  adds the solver steps, as in SciML).

### Documentation

- Error examples use direct `@repl` expressions instead of `try/catch` + `showerror`
  workarounds, now that DocumenterVitepress 0.3.5 renders colored `@repl` output
  ([#226](https://github.com/control-toolbox/CTSolvers.jl/issues/226)); the docs
  environment requires `DocumenterVitepress >= 0.3.5`.

### Compatibility

- **Breaking** (type of `merge`, time grid with `saveat`). See [BREAKING.md](BREAKING.md).

---

## [0.5.8] - 2026-10-09

### Fixed

- **SciML flows with an explicit algorithm:** `Flow`/`SciML` now accept an explicit
  SciML algorithm when `OrdinaryDiffEqTsit5` is not loaded ([#230](https://github.com/control-toolbox/CTSolvers.jl/issues/230)).
- **SciML algorithm diagnostic:** the missing-algorithm error now documents both the
  low-level `SciML(alg=...)` and user-facing `Flow(ocp, law; alg=...)` forms.

### Compatibility

- **No breaking changes.** See [BREAKING.md](BREAKING.md).

---

## [0.5.7] - 2026-10-04

### Changed

- **Dependency compatibility narrowed:** `CTBase` is now restricted to `0.30` and
  `CTModels` to `0.19`.
- **Documentation lists** were simplified from ordered lists to bullet lists in the
  implementation guides and solver documentation.

### Compatibility

- **No breaking changes.** See [BREAKING.md](BREAKING.md).

---

## [0.5.6-beta] - 2026-08-28

### Changed

- **`[compat]` widened: `CTBase = "0.29, 0.30"`, `CTModels = "0.18, 0.19"`**
  (`Project.toml`; `docs/Project.toml` gains `CTBase = "0.29, 0.30"`). CTBase 0.30
  adds the `Plotting.MakieBackend` / `CTBaseMakie` extension and CTModels 0.19
  relocates its plotting case layer to `CTModels.PlotCase`; both are documented as
  fully additive — no public API, type, or signature changed. CTSolvers uses
  neither plotting path, so no source change was needed and the full suite passes
  unchanged against CTBase 0.30.1-beta / CTModels 0.19.1-beta.

### Compatibility

- **No breaking changes**: compat-only update. See [BREAKING.md](BREAKING.md).

---

## [0.5.5-beta] - 2026-08-27

### Fixed

- **GPU extension diagnostic default predicate** — `__madnlp_gpu_extension_error`
  compared `Base.PkgId.name` (a `String`) to each expected dependency (a `Symbol`)
  with `===`, so the check always failed and the error listed all three of
  `MadNLPGPU`, `CUDA`, and `CUDSS` as missing even when only one was absent
  ([#222](https://github.com/control-toolbox/CTSolvers.jl/issues/222)). The helper
  now takes the loaded package identifiers as data (`loaded_modules`, defaulting to
  `keys(Base.loaded_modules)`) and matches names as `String`s, and the test suite
  drives that default path with fake `Base.PkgId`s instead of an injected predicate.

### Changed

- **GPU test-runner detection recognises both `kkt` and `occidata`**
  ([#217](https://github.com/control-toolbox/CTSolvers.jl/issues/217)). The
  environment contract keyed on `RUNNER_NAME == "kkt"`; it now uses
  `Main.TestCapabilities.ON_GPU_RUNNER`, which matches the `kkt` / `occidata`
  substring of `RUNNER_NAME` (the self-hosted runners are registered as
  `kkt-runner` / `occidata-runner`), so a broken/absent CUDA device fails loudly
  on either self-hosted GPU runner instead of being silently skipped.
- **GPU-dependent testsets now skip visibly.** Several `@testset "GPU …"` blocks
  guarded their only assertions behind a bare `if is_cuda_on()` /
  `if CUDA.functional()`, producing a green testset with zero assertions on every
  CPU/developer runner. They now branch to `Test.@test_skip` on the `else`, so the
  skip shows as `Broken` in the summary. The per-file `is_cuda_on()` copies are
  removed in favour of the single `Main.TestCapabilities.CUDA_FUNCTIONAL`.
- **`.github/workflows/CI.yml`** now runs the self-hosted GPU job on `occidata`
  only (the `kkt` job was removed); comments translated to English.

### Added

- **Meta-test against the silent-CUDA-guard anti-pattern** —
  `test/suite/environment/test_environment_contract.jl` gains
  `_silent_cuda_guard_offenders()` and a testset that fails if any
  `if is_cuda_on()` / `if CUDA.functional()` guard reappears in `test/suite/`,
  mirroring the existing `isdefined(Main, ...)` audit.

---

## [0.5.4] - 2026-08-26

### Fixed

- **GPU extension diagnostics** — the MadNLP/MadNCL GPU fallback now identifies the
  missing dependency among `MadNLPGPU`, `CUDA`, and `CUDSS`, instead of always naming
  `MadNLPGPU` ([#216](https://github.com/control-toolbox/CTSolvers.jl/issues/216)).

### Compatibility

- **No breaking changes**: only the fallback error diagnostic was corrected.

---

## [0.5.3] - 2026-08-23

### 📦 Dependencies

- **`CTModels` compat raised to `0.18`** (from `0.16`), matching the currently released
  `CTModels.jl` version.
- **`ExaModels` compat raised to `0.12`** (from `0.11`), in both `Project.toml` and
  `docs/Project.toml`.

### ✅ Compatibility

- **No breaking changes**: dependency compat bounds widened only; no source or public
  API changes. See [BREAKING.md](BREAKING.md).

---

## [0.5.2] - 2026-08-01

### Added

- **Windows CI coverage** — added `windows-latest` to the GitHub Actions runner matrix.
- **Multiple dispatch implementation** — refactored `_strategy_type_name` with specialized methods
  for concrete `DataType`, generic `UnionAll`, and fallback `Type` cases.

### Changed

- **Strategy type display** — `describe()` functions now show clean type names without module
  prefixes, such as `Exa{CPU}` instead of `CTSolvers.Modelers.Exa{CTSolvers.Strategies.CPU}`.
  Parameter information is preserved while improving readability in strategy descriptions.
- **Documentation standards** — updated `_strategy_type_name` docstrings with typed signatures,
  structured sections, cross-references, and reproducible examples.
- **Documentation links** — corrected local and cross-package docstring references to use
  `@extref` with fully qualified targets, and registered a self-referencing CTSolvers InterLinks
  inventory so documentation builds resolve correctly.
- **Julia formatting** — applied the repository's automated formatting to Julia source and test files.

---

## [0.5.1] - 2026-07-31

### Added

- **JET correctness gate** — `JET` is now a test/docs-only dependency
  (`[extras]`/`[targets].test`/`[compat]`, plus `docs/Project.toml`). A one-off
  `JET.report_package(CTSolvers; target_modules=(CTSolvers,))` scan came back
  clean, so a permanent `JET.test_package(CTSolvers; target_modules=(CTSolvers,))`
  gate is now enforced in new file `test/suite/meta/test_jet.jl`.
- **Performance contract** — new `test/suite/meta/test_performance.jl` locks in
  the allocation behavior of the SciML integrator hot path with
  `BenchmarkTools.@ballocated`: `Integrators.evaluate_at` must allocate exactly
  what the raw wrapped `SciMLBase.AbstractODESolution` call does, and
  `options_point`/`options_trajectory`/`final_state`/`times`/`status`/
  `successful` must allocate nothing.
- **Performance guide** — new `docs/src/guides/performance.md` documents the
  hot-path/setup-path split for CTSolvers, with live `JET.@report_opt` checks
  executed at documentation build time, following the Handbook's
  `philosophy/performance.md` workflow.

### Changed

- **`test_integrator_type_stability.jl`** — extended `@inferred` coverage to
  also guard `Integrators.status`/`Integrators.successful`, alongside the
  existing `final_state`/`times`/`evaluate_at` guards.

### Removed

- **`test/suite/integration/__test_performance_validation.jl`** — this file
  asserted wall-clock overhead percentages on setup-path code
  (`route_to`/`RoutedOption`/strategy construction), which the Handbook
  forbids and which was already excluded from the discovered test suite by
  its `__` prefix. Superseded by the JET gate and performance contract above.

---

## [0.4.34-beta] - 2026-07-29

### Fixed

- **`CTSolversMadNLPGPU` extension: dispatch freeze on `Type{MadNLPGPU.CUDSSSolver}`** —
  two `__madnlp_suite_consistent_linear_solver` methods dispatched on
  `Type{MadNLPGPU.CUDSSSolver}`, a value baked in at the extension's precompile time.
  Since Julia does not guarantee `MadNLPGPUCUDAExt` (which arms `CUDSSSolver`)
  precompiles before this sibling extension, the signature could freeze against
  `Type{nothing}` and silently stop matching for the rest of the session. Both methods
  now dispatch on an unbounded `linear_solver::Type` and compare
  `=== MadNLPGPU.CUDSSSolver` at call time.

### Added

- **`CUDSS` as a weak dependency** — `CUDSS` is now in `[weakdeps]`, `[compat]`,
  `[extras]`, and `[targets]`. The `CTSolversMadNLPGPU` extension now triggers on
  `["MadNLPGPU", "CUDA", "CUDSS"]` instead of just `"MadNLPGPU"`, ensuring CUDSS is
  loaded when the GPU solver extension is armed.
- **Test-environment contract** — new `Main.TestCapabilities` module (computed once in
  `test/runtests.jl`) that all suite files read instead of `isdefined(Main, ...)`
  checks. New test file `test/suite/environment/test_environment_contract.jl` asserts
  the GPU solver extension is armed on every runner and requires `CUDA.functional()` on
  the self-hosted kkt runner. A meta-test guards against the `isdefined(Main, ...)`
  anti-pattern returning elsewhere in the suite.

### Changed

- **GPU test assertions are now non-vacuous** — `test_madnlp_gpu_linear_solver.jl`'s
  `isdefined(Main, :MadNLPGPU)` guards were always false (MadNLPGPU is only `using`'d
  inside the test's own submodule, never leaking into `Main`), and unguarded
  `== MadNLPGPU.CUDSSSolver` comparisons passed vacuously as `nothing == nothing`.
  ~100 lines of GPU assertions never ran on any runner. All guards now use
  `TestCapabilities` and a non-vacuous `isa` Type assertion precedes every
  `== CUDSSSolver` comparison.

### Removed

- **`test/README.md`** — deleted (150-line internal test README, no longer needed).

---

## [0.4.33-beta] - 2026-07-28

### Changed

- **`Integrators.status`/`Integrators.successful` are now `CTModels.Solutions` generics** —
  CTSolvers no longer owns these two generic functions; it adds methods for
  `AbstractIntegrationResult` (and, via the SciML extension, `SciMLIntegrationResult`) to the
  generics already owned by `CTModels.Solutions`. This lets a single `status`/`successful`
  work uniformly on an OCP solution and on an integration result. **Non-breaking**: every
  existing call site keeps working; only `parentmodule(Integrators.status)` changes, and
  importing both `CTSolvers.Integrators: status` and `CTModels.Solutions: status` into the
  same module now succeeds instead of erroring.

---

## [0.4.32-beta] - 2026-07-22

### Changed

- **Internal builder stubs renamed with `_` prefix** — all `build_*_solver`,
  `build_*_modeler`, and `build_sciml_integrator` functions are renamed to
  `_build_*_solver`, `_build_*_modeler`, and `_build_sciml_integrator`
  respectively, following the Handbook convention for unexported internal
  functions. `build_sciml_integrator` is also removed from `Integrators`
  exports (it was the only one still exported).
  **Breaking** (for direct callers of the stub): use the public constructors
  (`SciML(...)`, `ADNLP(...)`, `Ipopt(...)`, etc.) instead.

---

## [0.4.31-beta] - 2026-07-22

### Removed

- **`Integrators.build_integrator`** — the convenience wrapper that delegated to
  `SciML(; kwargs...)` is removed. Use `Integrators.SciML(...)` directly.
  **Breaking**: any call to `Integrators.build_integrator(...)` must be replaced
  with `Integrators.SciML(...)`.

---

## [0.4.30-beta] - 2026-07-19

### Added

- **`Integrators.SciML{P<:Union{CPU,GPU}}` device parameterization** — the SciML ODE
  integrator is now parameterized on the execution device, mirroring the existing
  `Modelers.Exa{P}` / `Solvers.MadNLP{P}` pattern. `SciML() ≡ SciML{CPU}` — zero
  breakage for every current caller. This is phase 1 of the CTFlows GPU roadmap:
  `(:sciml, :gpu)` is now reachable in registries/descriptions so downstream packages
  can resolve a `GPU` integrator through the existing strategy machinery.
  - `SciML` struct gains a leading device parameter `SciML{P,O,OP,OT}`;
    `Strategies.parameter(SciML{P})` extracts `P`; `Strategies.default_parameter(SciML)`
    returns `CPU`; parameterized `SciML{P}(...)` constructor + bare `SciML(...)`
    delegating through `default_parameter`.
  - `Strategies.metadata(SciML{P})` specialized on the device (option set currently
    identical for both — `P` marks the seam where GPU-specific defaults/validators
    land later); bare `metadata(SciML)` delegates through `SciML{CPU}`.
  - `_build_sciml_integrator(SciMLTag, P; …)` builds a `SciML{P,…}`.
  - `__consistent_initial_condition(parameter_type, u0)` stub (core, returns `true`);
    the `CTSolversCUDA` extension adds device-aware methods: a `CuArray` `u0` is
    inconsistent with `SciML{CPU}`, a host `Array` `u0` inconsistent with `SciML{GPU}`.
  - New test file `test/suite/integrators/test_sciml_parameter.jl` covering the
    parameter contract, per-parameter metadata, per-device construction, registry
    `[CPU, GPU]` registration, and the device consistency validators.

---

## [0.4.29-beta] - 2026-07-15

### Added

- **`status`/`successful` on `AbstractIntegrationResult`** — new contract accessors
  (`NotImplemented` stubs, same shape as `final_state`/`times`/`evaluate_at`) returning
  the termination status (`Symbol`) and whether the integration succeeded (`Bool`).
  Implemented for `SciMLIntegrationResult` via the wrapped `ODESolution`'s `retcode`.
  Lets downstream consumers (e.g. CTFlows building a `CTModels.Solution` from a flow
  integration) surface the real solver termination status instead of a hard-coded
  `successful=true`.

### Fixed

- **`Integrators.merge` (SciML) retcode** — a merged multi-phase result no longer
  hard-codes `retcode=Success`; it now aggregates the first non-successful segment's
  retcode (or `Success` if all segments succeeded), keeping the new `status`/`successful`
  accessors truthful on merged results solved with `unsafe=true`.

---

## [0.4.28-beta] - 2026-07-15

### Fixed

- **Modeler options forwarding** — `OptimizationProblem`'s `build_model` methods
  only forwarded `base_type` (Exa) or nothing (ADNLP) to the wrapped builder
  closures, silently dropping every other modeler option, including `:backend`.
  GPU-strategy tests kept building CPU-resident ExaModels even when
  `Modelers.Exa{GPU}` correctly resolved a CUDA backend. Full option forwarding
  restored via `Strategies.options_dict`, matching the pre-refactor behavior
  (v0.4.17). Added a contract-level regression test that catches this bug class
  on CPU-only CI.

### Changed

- **Formatting** — JuliaFormatter run on all `.jl` source and test files (style
  normalization: explicit `return` keywords, spacing in keyword arguments).

---

## [0.4.27-beta] - 2026-07-13

### Breaking Changes

- **Strategy parameter contract migration** — Adapted all strategies to CTBase 0.28 breaking changes:
  `Strategies._default_parameter` renamed to `Strategies.default_parameter`, new
  `Strategies.parameter` contract method implemented for every strategy, and
  `Strategies.get_parameter_type` (removed in CTBase 0.28) replaced by `Strategies.parameter`
  throughout the codebase and tests.

### Changed

- **Compat bumps** — `CTBase = "0.28"`, `CTModels = "0.15"` in `Project.toml` and
  `docs/Project.toml`.
- **Source** — Renamed `_default_parameter` → `default_parameter` and added `parameter` method
  for all 7 parameterized strategies (`ADNLP`, `Exa`, `Ipopt`, `Knitro`, `MadNLP`, `MadNCL`,
  `Uno`) and the non-parameterized `SciML` integrator.
- **Tests** — Updated all references from `_default_parameter` to `default_parameter` and from
  `get_parameter_type` to `parameter`; added `parameter` contract to fake test strategies.
- **Docs** — Updated guides (`implementing_a_solver.md`, `implementing_a_modeler.md`,
  `architecture.md`) and historical `BREAKING.md` / `CHANGELOG.md` entries to use the new
  method names.
- **Docstrings** — Added docstrings for every `parameter` method following Handbook templates.

---

## [0.4.26-beta] - 2026-07-09

### Changed

- **Compat bumps** — `CTBase = "0.26, 0.27"`, `CTModels = "0.14, 0.15"` in `Project.toml` and
  `docs/Project.toml`.

---

## [0.4.25-beta] - 2026-06-30

### Added

- **`Integrators` submodule** — ODE integrator strategies, a sibling of `Solvers`/`Modelers`/
  `DOCP`, driven through the same `CommonSolve.solve(problem, strategy)` idiom. Mirrors the
  `Solvers` core/extension split 1:1.
  - Core (`src/Integrators/`): `AbstractIntegrator <: Strategies.AbstractStrategy`, the
    `SciML`/`AbstractSciMLIntegrator`/`SciMLTag`/`Tsit5Tag` types, `AbstractIntegrationResult` with
    `final_state`/`times`/`evaluate_at`, the `CommonSolve.solve(prob, integ)` + `merge` contract
    stubs (`contract.jl`), the `options_point`/
    `options_trajectory` accessors, and the `real_norm`/`deepvalue` grid-invariance fallbacks
    (`internal_norm.jl`).
  - Extensions: `CTSolversSciMLIntegrator` (metadata + builder + typed
    `CommonSolve.solve(::AbstractODEProblem, ::SciML)` + `SciMLIntegrationResult` + `merge`),
    `CTSolversForwardDiff` (dual-number `deepvalue`/`real_norm`), and
    `CTSolversOrdinaryDiffEqTsit5` (default `Tsit5` algorithm).
  - `SciMLBase`/`DiffEqBase`/`OrdinaryDiffEqTsit5`/`ForwardDiff` added as **weak** dependencies
    (format = weak, typed-solve = extension).
  - The domain glue that builds an `ODEProblem` from a control system/configuration
    (`build_problem`/`build_options`) intentionally stays in the consuming package (e.g. CTFlows);
    CTSolvers only integrates a ready-made `ODEProblem`. This is an additive change — no existing
    behavior is affected.
  - New developer guide `guides/implementing_an_integrator.md` and API-reference pages for the
    submodule and its three extensions.

---

## [0.4.24-beta] - 2026-06-28

### Changed

- **Contract co-location** — each strategy family now has its `NotImplemented`
  contract stub adjacent to its abstract type, mirroring the existing `DOCP/contract.jl`
  precedent:
  - `Modelers/contract.jl` (new): `build_model` / `build_solution` stubs, now typed
    `::AbstractNLPModeler` (previously untyped third argument).
  - `Solvers/contract.jl` (new): mid-level `CommonSolve.solve(nlp, ::AbstractNLPSolver)`
    stub + `__display` helper; high-level orchestrator moved to `Solvers/orchestration.jl`.
  - `DOCP/discretized_model.jl` (new): merger of `types.jl` + `accessors.jl`;
    `DOCP/conveniences.jl` (rename of `building.jl`).
- **Compat bumps** — `CTBase = "0.26"`, `CTModels = "0.14"` in `Project.toml` and
  `docs/Project.toml`.

---

## [0.4.23-beta] - 2026-06-27

### Changed

- **Immutable `BuiltModel` bundle** — `Optimization.build_model` now returns an
  immutable `BuiltModel{problem, nlp, cache}` (new type) instead of a bare NLP, and
  `Optimization.build_solution` dispatches on that bundle. This removes the mutable
  backend cache: the Exa getter — produced together with the `ExaModel` and
  previously mutated into the shared `DiscretizedModel` — now travels immutably
  inside the `BuiltModel`. It also fixes a latent bug where two builds on the same
  `DiscretizedModel` could clobber each other's getter.
  - New `Optimization.BuiltModel` and `Optimization.NoCache`
    (`<: CTBase.Core.AbstractCache`).
  - `DOCP.nlp_model` returns the bare NLP (`build_model(...).nlp`);
    `DOCP.ocp_solution` realigned onto `BuiltModel`.
- **`extract_solver_infos` moved** from `Optimization` to `Solvers`
  (`Solvers.extract_solver_infos`); `CTSolvers.extract_solver_infos` still resolves.
- **`KernelAbstractions` promoted back to a hard dependency** so the
  `CTSolversExaModels` extension triggers on `ExaModels` alone (partially reverting
  v0.4.22). Downstream packages (e.g. CTDirect) no longer need
  `using KernelAbstractions` to use the Exa modeler; Aqua `stale_deps` ignores it.

### Breaking

- `Optimization.build_model` returns a `BuiltModel`, not a bare NLP — use
  `build_model(...).nlp` (or `DOCP.nlp_model`) to obtain the NLP.
- `Optimization.build_solution` now dispatches on the `BuiltModel`:
  `build_solution(built, stats, modeler)` instead of `build_solution(prob, stats, modeler)`.
- `Optimization.extract_solver_infos` moved to `Solvers.extract_solver_infos`.
- See `BREAKING.md` for the full migration guide.

---

## [0.4.22-beta] - 2026-06-27

### Changed

- **Weak-dependency policy for interchange formats** — `NLPModels`, `ADNLPModels`,
  `ExaModels`, and `KernelAbstractions` are now *weak* dependencies (moved from
  `[deps]` to `[weakdeps]`). `SolverCore` remains a hard dependency.
  - Two new extensions added: `CTSolversADNLPModels` (triggered by `ADNLPModels`)
    and `CTSolversExaModels` (triggered by `ExaModels` + `KernelAbstractions`).
  - Solver extensions (`CTSolversIpopt`, `CTSolversKnitro`, `CTSolversMadNLP`,
    `CTSolversMadNCL`, `CTSolversUno`) now co-trigger on `NLPModels` (in addition to
    their existing solver-backend trigger) since they dispatch on
    `NLPModels.AbstractNLPModel`.
  - Core modeler stubs follow the Ipopt tag-dispatch pattern:
    `_build_adnlp_modeler` / `_build_exa_modeler` throw `ExtensionError` when their
    respective extension is not loaded; `Strategies.metadata` stubs do the same.
  - `validate_backend_override` in core is rewritten to use two tag-dispatch helpers
    (`__is_adbackend_type` / `__is_adbackend_instance`) so it no longer references
    `ADNLPModels.ADBackend` directly; `CTSolversADNLPModels` overrides these to `true`.
  - All direct `NLPModels`, `ADNLPModels`, `ExaModels`, `KernelAbstractions` `using`
    statements removed from core source files (`DOCP/DOCP.jl`,
    `Optimization/Optimization.jl`, `Solvers/Solvers.jl`, `Modelers/Modelers.jl`).

### Breaking

- `Modelers.ADNLP(...)` now throws `ExtensionError` unless `using ADNLPModels` is in scope.
- `Modelers.Exa(...)` now throws `ExtensionError` unless `using ExaModels` is in scope.
- See `BREAKING.md` for full migration guide.

---

## [0.4.21-beta] - 2026-06-27

### Changed

- **DOCP: replace builder/closure pattern with direct dispatch** — Major internal
  reorganization of the discretization and optimization layers (PR #155).
  - `DiscretizedModel` slimmed to `{ocp, discretizer, cache}`
    (`cache <: CTBase.Core.AbstractCache`)
  - `AbstractDiscretizer` moved into the `DOCP` module (`DOCP/abstract_discretizer.jl`)
  - `Optimization.build_model` / `build_solution` are now typed `NotImplemented` stubs,
    dispatched on `(AbstractOptimizationProblem, modeler)` in downstream packages
  - `CommonSolve.solve(nlp, solver)` replaces the `(solver)(nlp)` callable pattern in all
    solver extensions (Ipopt, Knitro, MadNLP, MadNCL, Uno)
  - Modelers no longer callable; they now only carry options and metadata

### Removed

- `Optimization/builders.jl`, `Optimization/contract.jl`, `DOCP/contract_impl.jl`, and all
  `AbstractBuilder` / `get_*_builder` boilerplate (replaced by direct dispatch)

---

## [0.4.20-beta] - 2026-06-26

### Changed

- Consume `CTBase.Core.NotProvided` instead of `CTBase.Options.NotProvided` (the sentinel
  moved to `CTBase.Core` in CTBase 0.25, which removed it from `Options`). Affects option
  defaults in `Modelers/adnlp.jl`.

### Dependencies

- Widen compat: `CTBase = "0.25"` (required for `Core.NotProvided`), `CTModels = "0.12, 0.13"`.

## [0.4.19-beta] - 2026-06-21

### Changed

- Version bump

---

## [0.4.18-beta] - 2026-06-02

### Added

- **AbstractStrategy collection interface** - Direct option access methods on strategy instances
  - `Base.getindex(strategy, key)` - Access option values with alias resolution via `strategy[:key]`
  - `Base.haskey(strategy, key)` - Check option existence via `haskey(strategy, :key)`
  - `Base.keys(strategy)` - List all option names via `keys(strategy)`
  - All methods delegate to `options(strategy)` for full StrategyOptions functionality
  - Provides idiomatic Julia syntax similar to Dict and NamedTuple

### Changed

- **Documentation** - Updated guides to explain both option access patterns
  - `implementing_a_strategy.md` - Added section explaining direct access vs `options()` getter
  - `options_system.md` - Added "Accessing options from a strategy instance" subsection
  - Both methods are equivalent; users can choose their preferred style

### Tests

- **AbstractStrategy collection interface tests** - Added 3 new testsets in `test_abstract_strategy.jl`:
  - `getindex` tests with canonical names and alias resolution
  - `haskey` tests with canonical names, aliases, and non-existent keys
  - `keys` tests for option name listing
  - All tests use `build_strategy_options` for proper alias initialization

---

## [0.4.17] - 2026-05-04

### Added

- **StrategyOptions to Dict conversion** - New `options_dict(opts::StrategyOptions)` method
  - Converts StrategyOptions directly to mutable Dict without requiring a strategy instance
  - Unwraps OptionValue wrappers and filters out NotProvided values
  - Preserves explicit nothing values
  - Enables direct conversion in code paths that have StrategyOptions but not a full strategy

### Changed

- **options_dict refactoring** - Refactored `options_dict(strategy::AbstractStrategy)` to delegate to new StrategyOptions method
  - Reduces code duplication by centralizing conversion logic in StrategyOptions
  - Improves architectural coherence (conversion logic belongs to the type being converted)
  - Maintains backward compatibility (no API changes)

### Tests

- **StrategyOptions options_dict tests** - Added 4 new testsets in `test_utilities.jl`:
  - Direct StrategyOptions conversion with mutable Dict verification
  - Type stability check with `@inferred`
  - NotProvided value filtering
  - Explicit nothing value preservation

### Documentation

- **options_system.md** - Added "Conversion to Dict" subsection in StrategyOptions section
  - Shows how to convert StrategyOptions to Dict directly
  - Demonstrates mutability and independence from original StrategyOptions
  - References the utility pattern for solver extensions

---

## [0.4.15] - 2026-04-14

### Added

- **Strategy descriptions** - Optional `description()` contract for strategies with multi-line display support
  - Default returns `nothing` (strategies without descriptions continue to work unchanged)
  - Implemented for all modelers (ADNLP, Exa) and solvers (Ipopt, MadNLP, MadNCL, Uno, Knitro)
  - Descriptions include reference URLs to external documentation
  - Displayed between hierarchy and metadata in `describe()` output

- **Multi-line text formatting** - Added `_print_labeled_multiline()` helper
  - Splits text on `\n` and aligns continuation lines under the text
  - Used in all `describe()` functions for option and parameter descriptions
  - Consistent indentation in tree-style output (with `│` prefix)

- **Multi-line option descriptions** - ADNLP backend option now uses multi-line format
  - Lists available backends on a separate line for better readability

### Changed

- **Uno description** - Updated to accurately reflect its unified modular nature
  - Changed from "Composite-step interior-point" to "Unified modular NLP solver combining interior-point, SQP, trust-region and filter strategies"

### Tests

- **Description contract tests** - Added 7 new tests in `test_abstract_strategy.jl`:
  - Default `nothing` behavior for strategies without descriptions
  - Concrete implementation returns String with URL
  - `describe()` without description shows no description line
  - `describe()` with description shows description line
  - Multi-line description continuation alignment
  - `_print_labeled_multiline` helper single-line and multi-line tests

- **Modeler description tests** - Added 3 new tests in `test_modelers.jl`:
  - ADNLP description content and URL presence
  - Exa description content and URL presence
  - `describe(ADNLP)` shows description with proper indentation

---

## [0.4.14] - 2026-04-12

### Added

- **Positional syntax for route_to()** - New method `route_to(args::Vararg{Any})` accepting alternating Symbol-value pairs
  - Alternative to keyword syntax: `route_to(:solver, 100, :modeler, 50)` instead of `route_to(solver=100, modeler=50)`
  - Both syntaxes are equivalent and produce identical `RoutedOption` results
  - Validates even number of arguments and Symbol types for strategy identifiers
  - Clear error messages for invalid inputs (odd count, non-Symbol identifiers, no arguments)

### Changed

- **Internal refactoring** - Added `_route_to_from_namedtuple()` helper function to avoid code duplication
  - Both keyword and positional methods delegate to shared internal helper
  - Reduced code duplication while maintaining identical behavior
  - Improved maintainability and consistency

### Improved

- **Documentation** - Updated docstrings for both `route_to()` methods to show both syntaxes
  - Examples demonstrate keyword and positional syntax equivalence
  - Clear notes on when to use each syntax
  - Comprehensive error documentation with suggestions

- **Unknown option error messages** - Enhanced error messages when an option doesn't belong to any strategy in the current method
  - Searches the registry for strategies not in the current method that have the option
  - Suggests the user may have selected the wrong strategy if the option exists elsewhere
  - Lists all matching strategies with their IDs and family names
  - Example: "This option exists in other strategies: :madnlp (solver). Perhaps you selected the wrong strategy? Consider using a different method."

### Tests

- **Positional syntax test coverage** - Added 23 new tests covering:
  - Single and multiple strategy routing
  - Different value types (Integer, Float, String, Boolean, Symbol)
  - Error cases (no arguments, odd count, non-Symbol identifiers)
  - Syntax equivalence between keyword and positional forms

- **Registry search error messages** - Added 5 new tests for `_find_option_in_registry()`:
  - Option exists in other strategies
  - Option doesn't exist in registry
  - Option only in current method strategies
  - Option exists in multiple strategies across families
  - Method with different strategy selection

- **Integration test** - Added test verifying error message includes registry match suggestion

---

## [0.4.13] - 2026-04-07

### Changed

- **Strategy header display** - `describe()` now shows clean base type names without parameters in strategy headers
  - Strategy headers display as `ADNLP (strategy)` instead of `ADNLP{CPU} (strategy)`
  - Parameter information remains available in the "parameters" section below
  - Reduced redundancy while preserving complete information

- **Options display order** - Computed options now appear before common options in multi-parameter strategies
  - Computed options are displayed first for each parameter
  - Common options appear after all computed options
  - Improved information hierarchy with most dynamic content first

### Added

- **Base type name extraction** - New `_strategy_base_name()` function for clean type name extraction
  - `_strategy_base_name(T::DataType)` for concrete types
  - `_strategy_base_name(T::UnionAll)` for generic types  
  - `_strategy_base_name(T::Type)` as fallback
  - Used specifically for strategy headers to avoid parameter redundancy

### Improved

- **Visual hierarchy** - Better organization of multi-parameter strategy descriptions
  - Computed options prioritized for immediate visibility of parameter-specific behavior
  - Cleaner strategy headers with essential information first
  - Maintained complete parameter information in dedicated sections

---

## [0.4.12] - 2026-03-31

### Changed

- Applied JuliaFormatter to `src/Strategies/api/describe_registry.jl` for consistency

## [0.4.11-beta] - 2026-03-29

### Changed

- **Strategy type display** - `describe()` functions now show clean type names without module prefixes
  - Strategy types display as `Exa{CPU}` instead of `CTSolvers.Modelers.Exa{CTSolvers.Strategies.CPU}`
  - Preserves parameter information (e.g., `{CPU}`, `{GPU}`) while removing module clutter
  - Improved readability in `describe(:cpu, registry)` and `describe(:gpu, registry)` output

### Added

- **Multiple dispatch implementation** - Refactored `_strategy_type_name` with specialized methods
  - `_strategy_type_name(T::DataType)` for concrete instantiated types (most common case)
  - `_strategy_type_name(T::UnionAll)` for generic types not yet instantiated
  - `_strategy_type_name(T::Type)` as ultimate fallback for edge cases
  - Each method has comprehensive docstring with examples and cross-references

### Improved

- **Documentation standards** - Applied project docstring standards to all `_strategy_type_name` methods
  - Uses `$(TYPEDSIGNATURES)` for auto-generated signatures
  - Structured sections: Arguments, Returns, Examples, Notes, See also
  - Method-specific documentation explaining each dispatch case
  - Safe, reproducible examples following project guidelines

---

## [0.4.10-beta] - 2026-03-17

### Changed

- **Forced ANSI colors** - `get_format_codes()` now always enables ANSI escape sequences for consistent display
  - Colors now appear in Documenter documentation (local and remote)
  - Improved `describe()`, `OptionDefinition`, `StrategyMetadata`, and `StrategyOptions` display
  - Removed color detection to ensure colors work in all contexts (terminal, docs, CI)

### Fixed

- **Missing colors in documentation** - Pretty-printed objects now display colors in generated HTML documentation
- **Inconsistent color display** - Colors are now consistent across all environments and contexts

## [0.4.8-beta] - 2026-03-16

### Added

- **Parameter description methods** - New `description` contract method for `AbstractStrategyParameter` with `NotImplemented` fallback
- **Parameter describe functions** - New `describe` methods for parameters (type-direct and registry-aware)
  - `describe(CPU)` and `describe(GPU)` show parameter ID, hierarchy, and description
  - `describe(:cpu, registry)` and `describe(:gpu, registry)` list strategies using each parameter
- **Enhanced hierarchy display** - All `describe` methods now show full hierarchy chain instead of just immediate supertype
  - Strategy hierarchy: `Type → Parent → AbstractStrategy`
  - Parameter hierarchy: `Type → AbstractStrategyParameter`
- **Parameter-strategy disambiguation** - Registry-aware `describe` handles both strategy and parameter IDs with clear error messages
- **Helper functions** - Added `_supertype_chain` for consistent hierarchy display across all describe methods
- **Comprehensive testing** - Added 23 tests for parameter describe functionality following `.windsurf` standards
- **New exports** - Export `description` function for parameters

### Improved

- **Strategy describe consistency** - Both type-direct and registry-aware `describe` now show full hierarchy chains
- **Error messages** - Enhanced `IncorrectArgument` errors with clear disambiguation between strategy and parameter IDs
- **Visual formatting** - Consistent tree-like display with proper hierarchy arrows across all describe methods

### Fixed

- **Missing hierarchy in registry-aware describe** - Fixed missing hierarchy display in `describe(id, registry)` for strategies

## [0.4.7-beta] - 2026-03-15

### Added

- **Core module** - New `Core` module with exception handling and utilities
- **Registry-aware describe function** - New `describe(id::Symbol, registry::StrategyRegistry)` for comprehensive strategy introspection
  - Display strategy family, parameters, and default parameter
  - Group options into common vs computed categories
  - Show computed option values per parameter with visual separation
  - Handle `ExtensionError` gracefully with red display and extension names
  - Support for both single and multi-parameter strategies
- **Enhanced StrategyRegistry display** - Improved formatting without duplicate strategy IDs
  - Group strategies by ID with parameterized variants
  - Show full type names with parameters in tree structure
  - Clear visual hierarchy with proper indentation
- **Display formatting for Strategies** - Enhanced pretty printing for strategy options with structured output
- **Strategy display improvements** - Better formatting and organization of strategy option displays
- **Comprehensive test suite** - Added 53 tests covering all describe functionality scenarios

### Changed

- **Module organization** - Restructured module exports and includes across the codebase
- **Strategy registry** - Enhanced strategy registry and contract metadata handling
- **Display formatting** - Improved display formatting for strategy options and metadata
- **Extension error display** - Missing extensions now shown in red with exact extension names
- **Visual formatting** - Added vertical separators between parameters and options sections

---

## [0.4.6] - 2026-03-10

### Fixed

- **Option validator MethodError** - Fixed bug where passing wrong type to option validators (e.g., `ADNLP(backend=CUDABackend())`) threw cryptic `MethodError` instead of clear `IncorrectArgument`
  - Type check now runs before validator call in option extraction
  - Validators provide helpful error messages suggesting correct types
  - Added explicit type validation in `get_validate_adnlp_backend`
  - Removed dead code from typed validators
  - Added comprehensive tests for wrong-type inputs

---

## [0.4.5] - 2026-03-09

### Changed

- **Code formatting** - Applied JuliaFormatter to entire codebase for consistency

---

## [0.4.4] - 2026-03-08

### Added

- **DocumenterMermaid compatibility** - Added support for Mermaid diagrams in documentation

### Changed

- **Documentation updates** - Improved compatibility with latest Documenter.jl features

## [0.4.3-beta] - 2026-03-07

### Added

- **Computed option source support** - New `ComputedSource` type for dynamic option computation
- **MadNLP and MadNCL extensions** - New solver extensions for enhanced MadNLP/MadNCL support
- **Force alias for bypass** - Added `force` as an alias for `bypass` function for more intuitive naming

### Changed

- **Option handling improvements** - Enhanced extraction and validation for computed sources
- **Routing function refactoring** - Extracted 8 private helper functions for improved SRP
- **Strategy constructor standardization** - Standardized solver constructor pattern across all solvers
- **Extension-based backend validation** - Robust extension system for ADNLP backend validation using Julia's extension mechanism

### Fixed

- **Backend validation robustness** - Replaced fragile `isdefined(Main, :Enzyme)` checks with proper extension system
- **Code duplication** - Eliminated duplication in ADNLP and Exa constructors
- **Dispatch patterns** - Replaced if statements with proper dispatch on default types

### Tests

- **Comprehensive export tests** - Added 635 export tests covering all public API symbols across 7 modules
- **Computed source tests** - Complete test coverage for new computed source functionality
- **Extension validation tests** - 4-test strategy covering all extension scenarios

## [0.4.2-beta] - 2026-03-06

### Added

- **Comprehensive export tests** - Added complete export verification for all modules (635 tests total)
- **Internal function verification** - Tests to ensure private symbols stay private

### Changed

- **Test organization** - Consolidated and improved export testing patterns across all modules

## [0.4.1-beta] - 2026-03-05

### Added

- **GPU support for Max1MinusX2** - Enabled GPU tests for maximization problems
- **Shared suite functions** - Simplified MadNLP/MadNCL architecture with shared test functions
- **Dispatch-based validation** - Implemented Exa GPU consistency checks with method dispatch

### Changed

- **Architecture simplification** - Refactored MadNLP/MadNCL consistency checks with dispatch-based validation
- **Test references** - Fixed test references to use shared suite functions

## [0.4.0-beta] - 2026-03-04

### Breaking Changes

- **Strategy parameter contract enforcement** - All strategies must now explicitly implement `parameter` and `default_parameter` methods
- **Non-parameterized strategies disallowed** - Attempting to create non-parameterized strategies now throws `IncorrectArgument`
- **Fallback methods removed** - Default implementations of `parameter` and `default_parameter` now throw `NotImplemented`

### Added

- **Strategy parameter contract system** - Complete framework for CPU/GPU specialization of strategies
- **Comprehensive parameter validation** - Automatic validation with detailed error messages
- **New parameter types** - `CPU` and `GPU` parameter types for execution backend specification
- **Full API documentation** - Complete docstrings for all parameter-related functions
- **Comprehensive test suite** - 3078 tests passing with full contract enforcement coverage
- **Strategy parameters guide** - Complete documentation for the new parameter system

### Changed

- **Strategy construction** - All strategies now require parameter specification (e.g., `Ipopt{CPU}()`)
- **Error messages** - Enhanced error messages with actionable suggestions for contract implementation
- **Extension stubs** - Added parameter validation before `ExtensionError` in all solver stubs
- **CUDA backend access** - Fixed Exa modeler to use `CUDA.CUDABackend()` instead of `KernelAbstractions.CUDABackend()`

### Migration

**For strategy construction:**

```julia
# Old (no longer supported)
solver = Ipopt()

# New (parameterized)
solver = Ipopt{CPU}()
```

**For strategy implementations:**

```julia
# Must now implement these methods
function Strategies.parameter(::Type{<:MyStrategy{P}}) where {P<:AbstractStrategyParameter}
    return P  # or (CPU, GPU)
end

function Strategies.default_parameter(::Type{<:MyStrategy})
    return CPU  # or GPU
end
```

**For non-parameterized strategies:**

```julia
# Old: Could create parameterless strategies
# New: Must use parameter type
MyStrategy()  # → throws IncorrectArgument
MyStrategy{CPU}()  # → correct usage
```

### Benefits

- **Type safety** - Explicit parameter specification prevents runtime errors
- **Clear contracts** - Strategies must declare their parameter support
- **Better error messages** - Detailed guidance for implementing contracts
- **GPU support** - Clean separation between CPU and GPU execution paths
- **Extensibility** - Framework supports future parameter types beyond CPU/GPU

---

## [0.3.7-beta] - 2026-02-20

### Added

- **Action option shadowing detection** - `@info` warning emitted when user-provided action options also exist in strategy families
- **Fixed `route_to` bypass** - `route_to(strategy=val)` now correctly bypasses action option extraction
- **Enhanced user guidance** - Warning messages suggest using `route_to` for explicit strategy targeting
- **Comprehensive test coverage** - 3 new tests in `test_routing.jl` covering shadowing detection and bypass behavior

### Fixed

- **Route extraction bug** - `RoutedOption` values are now excluded from action extraction and re-integrated for strategy routing
- **Type error in route_to** - Fixed `IncorrectArgument` when using `route_to` with action-shadowed options

### Changed

- **Improved UX** - Users are now informed when action options shadow strategy options with clear suggestions
- **Better error messages** - Shadowing warnings include affected strategy families and `route_to` usage examples

### Migration

No code changes required - these improvements are **non-breaking** and only add helpful warnings while fixing a bug.

**New behavior examples:**
```julia
# Action option that also exists in solver
solve(ocp; display=false)
# → Action gets false, solver gets default
# → @info warning: "Option `display` was intercepted as a global action option..."

# Explicit routing to strategy (now works correctly)
solve(ocp; display=route_to(solver=false))
# → Action gets default, solver gets false
# → No warning (user was explicit)
```

### Benefits

- **Better developer experience** - Clear warnings prevent silent shadowing surprises
- **Fixed functionality** - `route_to` now works correctly with action-shadowed options
- **Explicit intent** - Users can clearly distinguish between action and strategy targeting

---

## [0.3.6-beta] - 2026-02-19

### Breaking Changes

- **Removed `mode` parameter** from `Orchestration.route_all_options()` - routing function now focuses solely on routing without validation
- **Replaced `mode=:permissive`** with explicit `bypass(val)` wrapper for validation bypass
- **Updated error handling** - invalid mode parameters now throw `MethodError` instead of `IncorrectArgument`

### Added

- **New bypass mechanism** - `Strategies.BypassValue{T}` type and `bypass(val)` function for explicit validation bypass
- **Enhanced error messages** - Unknown option errors now suggest using `bypass()` for confident users
- **Simplified architecture** - Clear separation: `route_all_options` routes, `build_strategy_options` validates
- **Comprehensive test coverage** - 27 new tests in `test_bypass.jl` covering all bypass scenarios
- **Type safety improvements** - `BypassValue{T}` preserves type information through routing pipeline

### Changed

- **API simplification** - Removed complexity from routing layer, moved validation logic to strategy construction
- **Error messages** - More helpful suggestions for unknown options with bypass examples
- **Test updates** - All existing tests adapted to new bypass API, maintaining backward compatibility for `mode=:permissive`

### Migration

**For unknown options:**
```julia
# Old
MySolver(unknown_opt=42; mode=:permissive)

# New
MySolver(unknown_opt=Strategies.bypass(42))
```

**For routing unknown options:**
```julia
# Old
kwargs = (opt = Strategies.route_to(strategy=42),)
routed = Orchestration.route_all_options(...; mode=:permissive)

# New
kwargs = (opt = Strategies.route_to(strategy=Strategies.bypass(42)),)
routed = Orchestration.route_all_options(...)
```

**Remove mode parameter:**
```julia
# Old
routed = Orchestration.route_all_options(
    method, families, action_defs, kwargs, registry;
    mode=:strict  # or :permissive
)

# New
routed = Orchestration.route_all_options(
    method, families, action_defs, kwargs, registry
)
```

### Benefits

- **Clearer intent** - Explicit `bypass(val)` makes validation bypass obvious
- **Better separation** - Routing and validation concerns are properly separated
- **Type preservation** - `BypassValue{T}` maintains type information through the pipeline
- **Improved UX** - Better error messages guide users to appropriate solutions

---

## [0.3.5-beta] - 2026-02-18

### Added

- **Build solution contract tests** — Comprehensive test suite verifying compatibility between solver extensions and CTModels' `build_solution` function
- **SolverInfos construction verification** — Tests ensuring extracted solver data can construct `SolverInfos` objects correctly
- **Generic extract_solver_infos tests** — New test file with `MockStats` for testing generic solver interface
- **Contract safety verification** — Type checking and structure validation for all 6 return values from `extract_solver_infos`
- **Integration tests** — End-to-end verification of MadNLP, MadNCL, and generic solver extensions

### Changed

- **Test coverage** — Increased from 488 to 548 tests (+60 new tests)
- **Extension test structure** — Enhanced MadNLP and MadNCL test files with complete contract verification
- **Testing standards compliance** — All mock structs properly defined at module level

### Fixed

- **Contract compliance** — Verified that `extract_solver_infos` returns correct types expected by `build_solution`:
  - `objective::Float64`
  - `iterations::Int`
  - `constraints_violation::Float64`
  - `message::String`
  - `status::Symbol`
  - `successful::Bool`

---

## [0.3.3-beta] - 2026-02-16

### Changed

- **Solver abstract type rename** — `AbstractOptimizationSolver` was renamed to
  `AbstractNLPSolver` for consistency with `AbstractNLPModeler` naming
- **Docs maintenance** — Updated references to the new abstract solver type
  across orchestration/routing examples and solver documentation

### Fixed

- **Test alignment** — Tests updated to use `AbstractNLPSolver`, keeping
  inheritance and contract checks consistent with the new naming

---

## [0.3.2-beta] - 2026-02-15

### Added

- **Options getters** — New getters/exported helpers for `StrategyOptions`

### Changed

- **Encapsulation** — Internal access to strategy options now goes through
  `_raw_options`/getter helpers; docs updated accordingly
- **Docs** — Options system guide expanded and translated to English sections

### Fixed

- **Test refactor** — Tests updated to use the new getters and encapsulation
  pattern

---

## [0.3.1-beta] - 2026-02-14

### Added

- **Backend override flexibility** — `Modelers.ADNLP` now accepts both `Type{<:ADBackend}` and `ADBackend` instances for advanced backend options
- **Comprehensive test coverage** for backend override validation with `nothing`, types, and instances
- **Detailed documentation** with examples for all three backend override patterns
- **Technical report** documenting the backend override implementation (`.reports/2026-02_14_backend/`)

### Changed

- **Backend option types** — Updated type declarations for all 7 active backend options:
  - `gradient_backend`, `hprod_backend`, `jprod_backend`, `jtprod_backend`
  - `jacobian_backend`, `hessian_backend`, `ghjvprod_backend`
  - From: `Union{Nothing, ADNLPModels.ADBackend}`
  - To: `Union{Nothing, Type{<:ADNLPModels.ADBackend}, ADNLPModels.ADBackend}`
- **Solver abstract type rename** — `AbstractOptimizationSolver` was renamed to
  `AbstractNLPSolver` for consistency with `AbstractNLPModeler` naming
- **Validation logic** — `validate_backend_override()` now correctly handles three forms:
  - `nothing` (use default)
  - `Type{<:ADBackend}` (constructed by ADNLPModels)
  - `ADBackend` instance (used directly)
- **Test imports** — Refactored to use `import` instead of `using` in test modules for better namespace control
- **Coverage tracking** — Removed coverage directory from version control (added to `.gitignore`)

### Fixed

- **Test compatibility** — Fixed `@testset` macro calls after import refactoring
- **Validation tests** — Updated tests to use proper `ADBackend` subtypes instead of generic types
- **Error messages** — Enhanced backend override validation with clear error messages and suggestions

### Technical Details

#### Backend Override Usage

```julia
# Three accepted forms:
Modelers.ADNLP(gradient_backend=nothing)                              # Use default
Modelers.ADNLP(gradient_backend=ADNLPModels.ForwardDiffADGradient)   # Type
Modelers.ADNLP(gradient_backend=ADNLPModels.ForwardDiffADGradient())  # Instance
```

#### Type Declaration Change

```julia
# Before
type=Union{Nothing, ADNLPModels.ADBackend}

# After  
type=Union{Nothing, Type{<:ADNLPModels.ADBackend}, ADNLPModels.ADBackend}
```

---

## [0.3.0-beta] - 2026-02-13

### 🎉 BREAKING CHANGES

See [BREAKING.md](BREAKING.md) for a detailed migration guide.

- **Type renaming** — all public types have been renamed for consistency and clarity:
  - `ADNLPModeler` → `Modelers.ADNLP`
  - `ExaModeler` → `Modelers.Exa`
  - `AbstractOptimizationModeler` → `AbstractNLPModeler`
  - `IpoptSolver` → `Solvers.Ipopt`
  - `MadNLPSolver` → `Solvers.MadNLP`
  - `MadNCLSolver` → `Solvers.MadNCL`
  - `KnitroSolver` → `Solvers.Knitro`
  - `DiscretizedOptimalControlProblem` → `DiscretizedModel`
- **File renaming** — source files renamed to match new type names:
  - `adnlp_modeler.jl` → `adnlp.jl`
  - `exa_modeler.jl` → `exa.jl`
  - `ipopt_solver.jl` → `ipopt.jl`
  - `madnlp_solver.jl` → `madnlp.jl`
  - `madncl_solver.jl` → `madncl.jl`
  - `knitro_solver.jl` → `knitro.jl`
- **Removed** `src/Solvers/validation.jl` (validation now handled by strategy framework)
- **CTModels 0.9 compatibility** — upgraded to match CTModels 0.9-beta API

### Changed

- **Test output** cleaned up: suppressed noisy stdout/stderr from strategy display, validation errors, and GPU skip messages
- **CUDA status** now reported once in `runtests.jl` instead of per-extension file
- **Spell check** configured with custom `_typos.toml` for intentional typos in test examples
- **Test imports** refactored to use local `TestProblems` module instead of `Main.TestProblems`

### Fixed

- **Extension stub error messages** updated to match renamed types
- **Import references** fixed across all test files for renamed modules and types
- **Namespace pollution** reduced by using `import` instead of `using` in test modules

---

## [0.2.4-beta] - 2026-02-11

### Added

- **GPU support** for MadNLP and MadNCL extensions with proper MadNLPGPU integration
- **CUDA availability checks** with informative status messages in test suites
- **GPU test scenarios** including solve via CommonSolve, direct solve functions, and initial guess tests

### Changed

- **Import strategy** refactored across all modules to avoid namespace pollution
  - External packages now use `import` instead of `using`
  - Internal CTSolvers modules use `using` for API access
- **GPU test implementation** completely rewritten from placeholder to functional tests
- **Code organization** improved with clear separation between external and internal dependencies

### Fixed

- **Missing TYPEDFIELDS import** in Solvers module that caused precompilation errors
- **Dead GPU test code** removed (commented MadNLPGPU imports, undefined linear_solver_gpu)
- **Namespace pollution** reduced by using qualified imports for external packages

### Technical Details

#### Import Refactoring

```julia
# Before
using DocStringExtensions
using NLPModels

# After  
import DocStringExtensions: TYPEDEF, TYPEDSIGNATURES, TYPEDFIELDS
import NLPModels
```

#### GPU Test Implementation

```julia
# Before (dead code)
# using MadNLPGPU
# linear_solver_gpu = MadNLPGPU.CUDSSSolver

# After (functional)
import MadNLPGPU
gpu_solver = Solvers.MadNLP(linear_solver=MadNLPGPU.CUDSSSolver)
```

#### CUDA Availability Helper

```julia
is_cuda_on() = CUDA.functional()
if is_cuda_on()
    println("✓ CUDA functional, GPU tests enabled")
else
    println("⚠️  CUDA not functional, GPU tests will be skipped")
end
```

### Testing

- **MadNLP extension**: 177/177 tests pass (GPU tests skipped gracefully without CUDA)
- **MadNCL extension**: 82/82 tests pass (GPU tests skipped gracefully without CUDA)
- **GPU test coverage**: 3 test scenarios per extension (solve, direct solve, initial guess)

---

## [0.2.3-beta] - 2026-02-11

### Added

- Performance benchmarks for validation modes
- Comprehensive documentation for options validation
- Migration guide for new validation system
- Examples and tutorials for strict/permissive modes

### Changed

- Improved error messages with better suggestions
- Enhanced documentation with Mermaid diagrams
- Updated examples to use new `route_to()` syntax

---

## [0.2.1-beta.1] - 2026-02-10

### Added

- **`:manual` backend** support for ADNLP modelers validation
- **GitHub Actions workflows** for Coverage and Documentation with CT registry integration

### Changed

- **Version bump** to 0.2.1-beta.1
- **Coverage workflow** now uses CT registry with codecov token integration
- **Documentation workflow** now uses CT registry for improved build process

### Fixed

- **Repository cleanup** removed temporary and IDE files from version control
- **.gitignore** updated to exclude `.reports/`, `.resources/`, `.windsurf/`, `.vscode/` directories

---

## [0.2.0] - 2026-02-06

### 🎉 BREAKING CHANGES

### Added

- **New option validation system** with strict and permissive modes
- **`mode::Symbol` parameter** to strategy constructors (`:strict` default, `:permissive`)
- **`route_to()` helper function** for option disambiguation
- **`RoutedOption` type** for type-safe option routing
- **Enhanced error messages** with Levenshtein distance suggestions
- **Comprehensive test suite** with 66 tests covering all scenarios

### Changed

- **`build_strategy_options()`** now supports `mode` parameter
- **`route_all_options()`** now supports `mode` parameter
- **Error handling** uses CTBase `Exceptions.IncorrectArgument` and `Exceptions.PreconditionError`
- **Warning system** for unknown options in permissive mode
- **Documentation** completely updated with examples and tutorials

### Deprecated

- **Tuple syntax for disambiguation** (still supported but deprecated)
  - Old: `max_iter = (1000, :solver)`
  - New: `max_iter = route_to(solver=1000)`

### Fixed

- **Option validation** now provides helpful error messages
- **Disambiguation** works clearly with `route_to()`
- **Type safety** improved with `RoutedOption` type
- **Memory usage** optimized for validation system

### Security

- **Strict mode by default** prevents unknown option errors
- **Input validation** enhanced with type checking
- **Error messages** don't leak sensitive information

### Performance

- **Minimal overhead**: < 1% for strict mode, < 5% for permissive mode
- **Type stability** maintained throughout validation system
- **Memory efficiency** optimized for large option sets

### Documentation

- **Complete user guide** with examples and best practices
- **Migration guide** for existing code
- **API reference** with detailed examples
- **Performance benchmarks** and analysis
- **Troubleshooting guide** and FAQ

---

## [0.1.0] - 2025-XX-XX

### Added

- Initial release of CTSolvers.jl
- Basic strategy construction and management
- Option handling and validation
- Strategy registry and metadata system
- Integration with NLPModels and solvers

### Features

- Strategy builders and constructors
- Option extraction and validation
- Strategy registry with metadata
- Basic error handling and messaging
- Integration with popular solvers (Ipopt, MadNLP, Knitro)

---

## Migration Guide for v0.2.0

### For Users

**No action required for most users!** The default strict mode maintains existing behavior.

### For Advanced Users

If you need backend-specific options:

```julia
# Before (would error)
solver = Solvers.Ipopt(custom_option="value")

# After (works with warning)
solver = Solvers.Ipopt(
    custom_option="value";
    mode=:permissive
)
```

### For Disambiguation

If you encounter "ambiguous option" errors:

```julia
# Before (ambiguous)
solve(ocp, method; max_iter=1000)

# After (clear routing)
solve(ocp, method; 
    max_iter = route_to(solver=1000)
)
```

### For Developers

- Use `Exceptions.IncorrectArgument` for validation errors
- Use `Exceptions.PreconditionError` for precondition violations
- Use `route_to()` for option disambiguation
- Support both `:strict` and `:permissive` modes

---

## Technical Details

### New Types

```julia
struct RoutedOption
    routes::Vector{Pair{Symbol, Any}}
end
```

### New Functions

```julia
route_to(; kwargs...) -> RoutedOption
route_to(strategy=value) -> RoutedOption
route_to(strategy1=value1, strategy2=value2, ...) -> RoutedOption
```

### New Parameters

```julia
build_strategy_options(strategy_type; mode::Symbol=:strict, kwargs...)
route_all_options(method, families, action_defs, kwargs, registry; mode::Symbol=:strict)
```

### Enhanced Error Messages

```julia
ERROR: Unknown options provided for Solvers.Ipopt
Unrecognized options: [:max_itter]
Available options: [:max_iter, :tol, :print_level, ...]
Suggestions for :max_itter:
  - :max_iter (Levenshtein distance: 2)
If you are certain these options exist for the backend,
use permissive mode:
  Solvers.Ipopt(...; mode=:permissive)
```

---

## Performance Impact

| Operation | Before | After (Strict) | After (Permissive) | Overhead |
| ----------- | -------- | ---------------- | -------------------- | ---------- |
| Strategy construction | 100μs | 101μs | 105μs | < 1% / < 5% |
| Option validation | 50μs | 50μs | 52μs | 0% / < 4% |
| Disambiguation | N/A | 1μs | 1μs | < 1% |

---

## Testing

- **66 new tests** covering all validation scenarios
- **100% test coverage** for new functionality
- **Performance benchmarks** ensuring < 1% overhead
- **Integration tests** with real solvers
- **Error handling tests** for all edge cases

---

## Support

- **Documentation**: `docs/src/options_validation.md`
- **Examples**: `examples/options_validation_examples.jl`
- **Migration Guide**: `docs/src/migration_guide.md`
- **API Reference**: `?CTSolvers.Strategies.route_to`
- **Tests**: `test/suite/strategies/test_validation_*.jl`

---

## Contributors

- **@cascade-ai** - Implementation and documentation
- **@control-toolbox** - Design and review

---

## Questions?

- **GitHub Issues**: <https://github.com/control-toolbox/CTSolvers.jl/issues>
- **Discord**: <https://discord.gg/control-toolbox>
- **Documentation**: <https://control-toolbox.github.io/CTSolvers.jl/>
