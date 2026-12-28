# Breaking Changes

This document describes all breaking changes introduced in CTSolvers.jl releases
and provides migration guides for users upgrading between versions.

---

## Non-breaking note (Unreleased)

- ExaModels 0.15, MadNLP 0.11, MadNLPGPU 0.11 and CUDSS 1 are allowed alongside the previous versions. The multipliers returned by CTSolvers keep the same convention with MadNLP 0.10 and 0.11. **No breaking change**; no migration required.

## Non-breaking note (0.7.1)

- **`DOCP.ocp_solution` restricted to a built DOCP**
  ([#338](https://github.com/control-toolbox/CTSolvers.jl/issues/338)). Its first argument is
  now a `BuiltModel{<:DiscretizedModel}` instead of any `BuiltModel`, like the new accessors
  `nlp_model(built)` and `ocp_model(built)`. On the `BuiltModel` of another problem type it
  throws a `MethodError` instead of forwarding to `build_solution`. **No breaking change** in
  practice: every known caller passes a `BuiltModel` of a `DiscretizedModel`. A caller with
  another problem type calls `Optimization.build_solution(built, stats, modeler)` instead,
  which `ocp_solution` was forwarding to.
- The pins of ct-conventions and ct-agents and the `Release` caller are documentation and CI only.

## v0.7.0 (2026-10-24)

### One multiplier convention for every solver

`CommonSolve.solve(nlp, solver)` returns the multipliers in one convention, the same for
every solver ([#288](https://github.com/control-toolbox/CTSolvers.jl/issues/288)): the
multipliers of the equivalent minimisation (`min f` and `max -f` have the same), nonnegative
bound multipliers (`∇F_min + Jᵀy − zL + zU = 0`), and a nonnegative multiplier for a row
with a single finite bound. Equalities and two-sided rows keep the signed `y = μU − μL`.

Changed: the multipliers of a maximisation (Ipopt, Uno: all; MadNLP, MadNCL: the rows), of
a row with only a lower bound (every solver), the lower-bound multipliers of Uno, and the
bound multipliers of Knitro (no longer swapped).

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

---

## v0.6.2 (2026-10-19)

**No breaking changes.**

---

## v0.6.1 (2026-10-15)

**No breaking changes.**

---

## v0.6.0 (2026-10-09)

Breaking for code that reads the internals of integration results; code that uses the
`AbstractIntegrationResult` accessors only needs no change.

- **`Integrators.merge` returns a `PiecewiseIntegrationResult`** for two SciML segments or
  more, instead of a `SciMLIntegrationResult` wrapping a flattened `dense=false`
  solution. The `AbstractIntegrationResult` accessors (`times`, `evaluate_at`,
  `final_state`, `status`, `successful`) behave as before — `evaluate_at` is now
  solver-accurate inside each phase — but code reading `merged.ode_sol` must use the
  accessors (or `merged.segments`).
- **Time grid with `saveat`:** `times(result)` is the `saveat` grid (as SciML's native
  saving returns it); with the trajectory options it used to be the union of `saveat`
  and every solver step (forced `save_everystep=true`), and evaluating between the points
  crashed. Pass `save_everystep=true` explicitly for the union.
- **Memory with `saveat`:** a dense trajectory with `saveat` keeps the full interpolant.
  Pass `dense=false` to store only the grid values (linear in between).
- **`SciMLIntegrationResult` has a second type parameter** (`grid`); the one-argument
  constructor `SciMLIntegrationResult(ode_sol)` is unchanged.

---

## v0.5.8 (2026-10-09)

**No breaking changes.**

The SciML integrator now accepts an explicitly provided ODE algorithm when
`OrdinaryDiffEqTsit5` is not loaded. The default behavior and public APIs are
unchanged when Tsit5 is available, and no migration is required.

---

## v0.5.7 (2026-10-04)

**No breaking changes.**

The compatibility bounds for `CTBase` and `CTModels` were narrowed to `0.30` and
`0.19`, respectively. Documentation-only list formatting was also updated. No
public API or behavior changed, and no migration is required.

---

## v0.5.6-beta (2026-08-28)

**No breaking changes.**

`[compat]` widened to accept CTBase 0.30 (`"0.29, 0.30"`) and CTModels 0.19
(`"0.18, 0.19"`). CTBase 0.30 adds the Makie plotting backend and CTModels 0.19
moves its plotting case layer into `CTModels.PlotCase`; both are purely additive
(see the respective `BREAKING.md` non-breaking notes). CTSolvers touches neither,
no source change, full suite green. No migration required.

---

## v0.5.5-beta (2026-08-27)

**No breaking changes.**

This release fixes the default dependency check in the MadNLP/MadNCL GPU fallback
diagnostic ([#222](https://github.com/control-toolbox/CTSolvers.jl/issues/222)): it
now correctly identifies which of `MadNLPGPU`, `CUDA`, and `CUDSS` is missing instead
of always naming all three. It also folds in the earlier unreleased test-runner
changes: detection recognises both the `kkt` and `occidata` self-hosted GPU runners
([#217](https://github.com/control-toolbox/CTSolvers.jl/issues/217)), GPU-dependent
testsets skip visibly with `Test.@test_skip` on CPU runners, and
`.github/workflows/CI.yml` runs its self-hosted GPU job on `occidata` only.

The internal helper `Solvers.__madnlp_gpu_extension_error` changed its optional
argument from a predicate `is_loaded::Function` to a collection `loaded_modules`.
This symbol is unexported and internal (`__`-prefixed), so it is not part of the
public API.

### Migration - v0.5.5-beta

**No action required.**

---

## v0.5.4 (2026-08-26)

**No breaking changes.**

This release fixes the GPU extension diagnostic for MadNLP/MadNCL. When the GPU
extension is unavailable, the fallback now names the missing dependency among
`MadNLPGPU`, `CUDA`, and `CUDSS` instead of always suggesting `MadNLPGPU`.

### Migration - v0.5.4

**No action required.** Existing code continues to work without changes.

---

## v0.5.2 (2026-08-01)

**No breaking changes.**

This release improves CI coverage and documentation quality. It adds Windows to the
GitHub Actions runner matrix, fixes cross-package and intra-package documentation links,
and improves strategy type display and documentation without changing the public API.

### Summary - v0.5.2

- `windows-latest` added to the GitHub Actions CI matrix
- Documentation references corrected to use fully qualified `@extref` targets
- Self-referencing CTSolvers InterLinks inventory added to `docs/make.jl`
- `describe()` strategy type names simplified while preserving parameter information
- `_strategy_type_name` documentation and dispatch cases refined
- Julia source and test files formatted automatically

### Migration - v0.5.2

**No action required.** All existing code continues to work without changes.

---

## v0.5.1 (2026-07-31)

**No breaking changes.**

This release adopts the control-toolbox Handbook's performance-verification
workflow: a permanent `JET.test_package` correctness gate, a
`BenchmarkTools.@ballocated` allocation contract for the SciML integrator hot
path, and a new performance guide. It also removes a legacy performance test
file that asserted wall-clock timing on setup-path code.

### Summary - v0.5.1

- `JET` added as a test/docs-only dependency; `test/suite/meta/test_jet.jl`
  runs `JET.test_package(CTSolvers; target_modules=(CTSolvers,))`
- `test/suite/meta/test_performance.jl` guards `Integrators.evaluate_at`
  (zero-overhead wrapper) and `options_point`/`options_trajectory`/
  `final_state`/`times`/`status`/`successful` (zero-allocation reads)
- `test_integrator_type_stability.jl` gains `@inferred` guards for
  `Integrators.status`/`Integrators.successful`
- `docs/src/guides/performance.md` added, with live `JET.@report_opt` checks
- `test/suite/integration/__test_performance_validation.jl` removed

### Migration - v0.5.1

**No action required.** All existing code continues to work without changes.

---

## v0.4.34-beta (2026-07-29)

**No breaking changes.**

This release fixes a dispatch freeze bug in the `CTSolversMadNLPGPU` extension, adds
`CUDSS` as a weak dependency for the GPU solver extension, and makes GPU test assertions
non-vacuous with a new test-environment contract.

### Summary - v0.4.34-beta

- `__madnlp_suite_consistent_linear_solver` methods in `CTSolversMadNLPGPU.jl` now
  dispatch on unbounded `linear_solver::Type` with runtime `=== MadNLPGPU.CUDSSSolver`
  comparison (was `Type{MadNLPGPU.CUDSSSolver}` in the dispatch signature, which could
  freeze against `Type{nothing}` at precompile time)
- `CUDSS` added to `[weakdeps]`, `[compat]`, `[extras]`, `[targets]`; the
  `CTSolversMadNLPGPU` extension now triggers on `["MadNLPGPU", "CUDA", "CUDSS"]`
- New `Main.TestCapabilities` module and `test/suite/environment/test_environment_contract.jl`
- GPU test assertions in `test_madnlp_gpu_linear_solver.jl` fixed to be non-vacuous
- `test/README.md` removed

### Migration - v0.4.34-beta

**No action required.** All existing code continues to work without changes.

---

## v0.4.33-beta (2026-07-28)

**No breaking changes.**

`Integrators.status`/`Integrators.successful` are now `CTModels.Solutions` generics.
CTSolvers adds methods for `AbstractIntegrationResult` (and `SciMLIntegrationResult` via
the SciML extension) to the generics already owned by `CTModels.Solutions`.

### Summary - v0.4.33-beta

- `Integrators.status` and `Integrators.successful` moved to `CTModels.Solutions` ownership
- Methods added for `AbstractIntegrationResult` and `SciMLIntegrationResult`

### Migration - v0.4.33-beta

**No action required.** Every existing call site keeps working; importing both
`CTSolvers.Integrators: status` and `CTModels.Solutions: status` into the same module
now succeeds instead of erroring.

---

## v0.4.32-beta (2026-07-22)

**Breaking change:** Internal builder stubs renamed with `_` prefix.

All `build_*_solver`, `build_*_modeler`, and `build_sciml_integrator` functions are
renamed to `_build_*_solver`, `_build_*_modeler`, and `_build_sciml_integrator`
respectively, following the Handbook convention for unexported internal functions.
`build_sciml_integrator` is also removed from `Integrators` exports.

### Summary - v0.4.32-beta

- `build_*_solver` → `_build_*_solver`
- `build_*_modeler` → `_build_*_modeler`
- `build_sciml_integrator` → `_build_sciml_integrator`
- `build_sciml_integrator` removed from `Integrators` exports

### Breaking Changes - v0.4.32-beta

#### 1. Internal builder stubs renamed

**Before:**

```julia
Integrators.build_sciml_integrator(...)
```

**After:**

```julia
Integrators._build_sciml_integrator(...)
```

### Migration - v0.4.32-beta

Use the public constructors (`SciML(...)`, `ADNLP(...)`, `Ipopt(...)`, etc.) instead of
the internal `build_*` stubs.

---

## v0.4.31-beta (2026-07-22)

**Breaking change:** `Integrators.build_integrator` removed.

The convenience wrapper that delegated to `SciML(; kwargs...)` is removed.

### Summary - v0.4.31-beta

- `Integrators.build_integrator` deleted

### Breaking Changes - v0.4.31-beta

#### 1. `build_integrator` removed

**Before:**

```julia
Integrators.build_integrator(...)
```

**After:**

```julia
Integrators.SciML(...)
```

### Migration - v0.4.31-beta

Replace any call to `Integrators.build_integrator(...)` with `Integrators.SciML(...)`.

---

## v0.4.30-beta (2026-07-19)

**No breaking changes.**

This release parameterizes the `Integrators.SciML` ODE integrator on the execution
device (`SciML{P<:Union{CPU,GPU}}`), mirroring the existing `Modelers.Exa{P}` /
`Solvers.MadNLP{P}` pattern. `SciML() ≡ SciML{CPU}` — zero breakage for every current
caller.

### Summary - v0.4.30-beta

- `SciML` struct gains a leading device parameter `P`; `SciML()` builds a `SciML{CPU}`
- `Strategies.parameter(SciML{P})` extracts `P`; `Strategies.default_parameter(SciML)`
  returns `CPU`; bare `Strategies.parameter(SciML)` returns `nothing` (back-compat)
- `Strategies.metadata(SciML{P})` specialized on the device; bare `metadata(SciML)`
  delegates through `SciML{CPU}`
- `build_sciml_integrator(SciMLTag, P; …)` takes the device parameter
- `__consistent_initial_condition(parameter_type, u0)` stub added to core;
  device-aware methods added in the `CTSolversCUDA` extension

### Migration - v0.4.30-beta

**No action required.** All existing code continues to work without changes.
`SciML(...)` still builds a CPU integrator, and the bare `parameter(SciML)` still
returns `nothing` for consumers that register `SciML` without a parameter.

---

## v0.4.29-beta (2026-07-15)

**No breaking changes.**

This release adds `status`/`successful` contract accessors to `AbstractIntegrationResult`
and fixes the `Integrators.merge` retcode aggregation.

### Summary - v0.4.29-beta

- New `status` and `successful` accessors on `AbstractIntegrationResult` (additive,
  `NotImplemented` stubs in core, implemented for `SciMLIntegrationResult`)
- `Integrators.merge` (SciML) no longer hard-codes `retcode=Success`; it aggregates the
  first non-successful segment's retcode (or `Success` if all segments succeeded)

### Migration - v0.4.29-beta

**No action required.** All existing code continues to work without changes.

---

## v0.4.28-beta (2026-07-15)

**No breaking changes.**

This release fixes a modeler options forwarding bug and applies JuliaFormatter normalization.

### Summary - v0.4.28-beta

- Fixed `OptimizationProblem`'s `build_model` methods to forward all modeler options
  (including `:backend`) to the wrapped builder closures, not just `base_type` or nothing
- JuliaFormatter run on all `.jl` source and test files (style normalization)

### Migration - v0.4.28-beta

**No action required.** All existing code continues to work without changes.

---

## v0.4.27-beta (2026-07-13)

**Breaking change:** Migration to CTBase 0.28 strategy parameter contract.
`Strategies._default_parameter` is renamed to `Strategies.default_parameter`, a new
`Strategies.parameter` contract method must be implemented by every strategy, and the
removed `Strategies.get_parameter_type` is replaced by `Strategies.parameter`.

### Summary - v0.4.27-beta

- `Strategies._default_parameter` renamed to `Strategies.default_parameter` in all strategies
- New `Strategies.parameter(::Type{<:S{P}}) where {P<:Bound} = P` implemented for all 7
  parameterized strategies (`ADNLP`, `Exa`, `Ipopt`, `Knitro`, `MadNLP`, `MadNCL`, `Uno`)
- `Strategies.parameter(::Type{<:SciML}) = nothing` added for the non-parameterized `SciML`
  integrator
- `Strategies.get_parameter_type` calls replaced by `Strategies.parameter` in all tests
- CTBase compat bumped to `0.28`, CTModels compat bumped to `0.15`

### Breaking Changes - v0.4.27-beta

#### 1. `_default_parameter` renamed to `default_parameter`

**Before:**

```julia
Strategies._default_parameter(::Type{<:MyStrategy}) = CPU
```

**After:**

```julia
Strategies.default_parameter(::Type{<:MyStrategy}) = CPU
```

#### 2. New `parameter` contract method required

**Before:** No explicit `parameter` method was required.

**After:** Every strategy must implement `parameter`:

```julia
# For parameterized strategies
Strategies.parameter(::Type{<:MyStrategy{P}}) where {P<:AbstractStrategyParameter} = P

# For non-parameterized strategies
Strategies.parameter(::Type{<:MyStrategy}) = nothing
```

#### 3. `get_parameter_type` removed

**Before:**

```julia
Strategies.get_parameter_type(MyStrategy{CPU})  # → CPU
```

**After:**

```julia
Strategies.parameter(MyStrategy{CPU})  # → CPU
```

### Migration - v0.4.27-beta

1. Rename `Strategies._default_parameter` to `Strategies.default_parameter` in all strategy
   implementations.
2. Add a `Strategies.parameter` method for every strategy (returning `P` for parameterized
   strategies, `nothing` for non-parameterized ones).
3. Replace all `Strategies.get_parameter_type(T)` calls with `Strategies.parameter(T)`.
4. Update CTBase compat to `0.28` and CTModels compat to `0.15`.

See the [CTBase.jl v0.28.0-beta breaking changes](https://github.com/control-toolbox/CTBase.jl/blob/v0.28.0-beta/BREAKING.md)
for full details on the upstream changes.

---

## v0.4.26-beta (2026-07-09)

**No breaking changes.**

This release widens compat for CTBase and CTModels.

### Summary - v0.4.26-beta

- Widen compat: `CTBase = "0.26, 0.27"`, `CTModels = "0.14, 0.15"`

### Migration - v0.4.26-beta

**No action required.** All existing code continues to work without changes.

---

## v0.4.23-beta (2026-06-27)

**Breaking change:** `build_model` returns an immutable `BuiltModel` bundle (not a
bare NLP), `build_solution` dispatches on that bundle, and `extract_solver_infos`
moved from `Optimization` to `Solvers`.

### Summary - v0.4.23-beta

- `Optimization.build_model(prob, init, modeler)` returns
  `Optimization.BuiltModel{problem, nlp, cache}` instead of a bare NLP model.
- `Optimization.build_solution(built, stats, modeler)` dispatches on the
  `BuiltModel` (previously `build_solution(prob, stats, modeler)`).
- `extract_solver_infos` now lives in `Solvers` (`Solvers.extract_solver_infos`).
- `KernelAbstractions` is again a hard dependency, so `Modelers.Exa(...)` only needs
  `using ExaModels` (no longer also `using KernelAbstractions`) — a relaxation of
  the v0.4.22 requirement.

### Breaking Changes - v0.4.23-beta

#### 1. `build_model` returns a `BuiltModel`

**Before:**

```julia
nlp = Optimization.build_model(prob, init, modeler)   # bare NLP
```

**After:**

```julia
built = Optimization.build_model(prob, init, modeler) # BuiltModel
nlp   = built.nlp                                     # or DOCP.nlp_model(prob, init, modeler)
```

#### 2. `build_solution` dispatches on the `BuiltModel`

**Before:**

```julia
sol = Optimization.build_solution(prob, stats, modeler)
```

**After:**

```julia
built = Optimization.build_model(prob, init, modeler)
stats = solve(built.nlp, solver)
sol   = Optimization.build_solution(built, stats, modeler)
```

Packages implementing the contract (e.g. discretizers) must now have `build_model`
return `BuiltModel(prob, nlp, cache)` and define
`build_solution(built::BuiltModel{<:MyProblem}, stats, modeler)`.

#### 3. `extract_solver_infos` moved to `Solvers`

**Before:**

```julia
Optimization.extract_solver_infos(stats)
```

**After:**

```julia
Solvers.extract_solver_infos(stats)   # CTSolvers.extract_solver_infos also resolves
```

### Migration - v0.4.23-beta

- Replace `build_model(...)` usages that expect a bare NLP with `build_model(...).nlp`
  or `DOCP.nlp_model(...)`.
- Update `build_solution` callers and implementers to dispatch on the `BuiltModel`.
- Replace `Optimization.extract_solver_infos` with `Solvers.extract_solver_infos`.
- `Modelers.Exa(...)` no longer requires `using KernelAbstractions`.

---

## v0.4.22-beta (2026-06-27)

**Breaking change:** `NLPModels`, `ADNLPModels`, `ExaModels`, and `KernelAbstractions` are
now *weak* dependencies. Code that uses ADNLP or Exa modelers must explicitly load the
corresponding package before using CTSolvers modeler constructors.

### Summary - v0.4.22-beta

- `NLPModels`, `ADNLPModels`, `ExaModels`, `KernelAbstractions` moved from `[deps]` to
  `[weakdeps]`; `SolverCore` remains a hard dependency
- `Modelers.ADNLP(...)` and its parameterised form now throw `ExtensionError` unless
  `ADNLPModels` is loaded in the session
- `Modelers.Exa(...)` and its parameterised form now throw `ExtensionError` unless both
  `ExaModels` and `KernelAbstractions` are loaded
- `Strategies.metadata` for `ADNLP{P}` and `Exa{P}` likewise throw `ExtensionError` until
  the respective extension is active

### Breaking Changes - v0.4.22-beta

#### 1. ADNLP modeler requires `using ADNLPModels`

**Before:**

```julia
using CTSolvers
modeler = Modelers.ADNLP()   # worked: ADNLPModels was a hard dep
```

**After:**

```julia
using CTSolvers
using ADNLPModels             # triggers CTSolversADNLPModels extension
modeler = Modelers.ADNLP()   # now works
```

#### 2. Exa modeler requires `using ExaModels`

**Before:**

```julia
using CTSolvers
modeler = Modelers.Exa()     # worked: ExaModels was a hard dep
```

**After:**

```julia
using CTSolvers
using ExaModels               # triggers CTSolversExaModels extension (KernelAbstractions loaded transitively)
modeler = Modelers.Exa()     # now works
```

#### 3. Solver extensions now co-trigger on `NLPModels`

Solver extensions (`CTSolversIpopt`, `CTSolversKnitro`, `CTSolversMadNLP`, `CTSolversMadNCL`,
`CTSolversUno`) now list `NLPModels` as a co-trigger alongside their backend package. Since
`NLPModels` is a hard dependency of every NLP backend, **no change is required** for typical
use (`using NLPModelsIpopt` continues to trigger `CTSolversIpopt` as before). This only
matters if an unusual environment has `NLPModels` absent despite the backend being loaded.

### Migration - v0.4.22-beta

1. Add `using ADNLPModels` before any call to `Modelers.ADNLP`, `Strategies.metadata(Modelers.ADNLP{P})`,
   or `Modelers.get_adnlp_available_backends()`.
2. Add `using ExaModels` before any call to `Modelers.Exa`, `Strategies.metadata(Modelers.Exa{P})`.
3. No changes required for solver use (`using NLPModelsIpopt` / `using MadNLP` etc.
   continue to work identically).

---

## v0.4.21-beta (2026-06-27)

**Breaking change:** The builder/closure indirection in the DOCP and Optimization layers has
been replaced by direct dispatch. Downstream packages implementing `AbstractBuilder`,
calling modelers as functions, or using `(solver)(nlp)` callables must be updated.

### Summary - v0.4.21-beta

- `DiscretizedModel` slimmed to `{ocp, discretizer, cache}`; `AbstractBuilder` removed
- `AbstractDiscretizer` relocated from extension code into `DOCP`
- `Optimization.build_model` / `build_solution` are now `NotImplemented` stubs typed on
  `AbstractOptimizationProblem`; concrete methods live downstream
- `(solver)(nlp)` callable replaced by `CommonSolve.solve(nlp, solver)` in all extensions
- Modelers no longer callable; they carry only options and metadata
- Deleted: `Optimization/builders.jl`, `Optimization/contract.jl`, `DOCP/contract_impl.jl`

### Breaking Changes - v0.4.21-beta

#### 1. `AbstractBuilder` and `get_*_builder` removed

**Before:**

```julia
struct MyBuilder <: AbstractBuilder ... end
get_model_builder(docp) = MyBuilder(...)
nlp = docp.builder()          # callable builder
```

**After:**

```julia
# Implement dispatch methods in your package
function CTSolvers.Optimization.build_model(prob::AbstractOptimizationProblem, modeler)
    ...
end
function CTSolvers.Optimization.build_solution(prob::AbstractOptimizationProblem, modeler, result)
    ...
end
```

#### 2. Modelers are no longer callable

**Before:**

```julia
nlp = modeler(docp)   # modeler was a functor
```

**After:**

```julia
nlp = CTSolvers.Optimization.build_model(docp, modeler)
```

#### 3. Solver callable replaced by `CommonSolve.solve`

**Before:**

```julia
result = solver(nlp)   # (solver)(nlp) callable
```

**After:**

```julia
using CommonSolve
result = solve(nlp, solver)
```

### Migration - v0.4.21-beta

1. Remove any `AbstractBuilder` / `get_*_builder` implementations.
2. Replace modeler functor calls with `Optimization.build_model(problem, modeler)`.
3. Replace `(solver)(nlp)` calls with `CommonSolve.solve(nlp, solver)`.
4. Implement `build_model` / `build_solution` / `discretize` stubs by dispatch on your
   `AbstractOptimizationProblem` subtype.

---

## v0.4.20-beta (2026-06-26)

**No breaking changes.**

This release updates the internal reference to `NotProvided` following its relocation in
CTBase 0.25.

### Summary - v0.4.20-beta

- Consume `CTBase.Core.NotProvided` instead of `CTBase.Options.NotProvided`
- Widen compat: `CTBase = "0.25"`, `CTModels = "0.12, 0.13"`

### Migration - v0.4.20-beta

**No action required.** All existing code continues to work without changes.

---

## v0.4.19-beta (2026-06-21)

**No breaking changes.**

### Summary - v0.4.19-beta

Version bump.

### Migration - v0.4.19-beta

**No action required.** All existing code continues to work without changes.

---

## v0.4.18-beta (2026-06-02)

**No breaking changes.**

This release adds convenient collection interface methods to `AbstractStrategy` for direct option access.

### Summary - v0.4.18-beta

- Added `Base.getindex(strategy::AbstractStrategy, key::Symbol)` for direct option access with alias resolution
- Added `Base.haskey(strategy::AbstractStrategy, key::Symbol)` for checking option existence
- Added `Base.keys(strategy::AbstractStrategy)` for listing all option names
- All methods delegate to `options(strategy)` for full StrategyOptions functionality
- Added comprehensive tests for the new collection interface
- Updated documentation to explain both access patterns (via `options()` getter and direct access)

### Migration - v0.4.18-beta

**No action required.** All existing code continues to work without changes.

**New behavior:**

Strategy instances now support bracket notation for option access, equivalent to calling `options(strategy)[key]`:

```julia
# New: Direct access (syntactic sugar)
strategy[:max_iter]  # Returns option value with alias resolution
haskey(strategy, :max_iter)  # Checks if option exists
keys(strategy)  # Lists all option names

# Existing: Via options getter (still works)
opts = options(strategy)
opts[:max_iter]  # Same result as above
```

**Benefits:**

- **More idiomatic Julia**: Bracket notation is familiar from Dict, NamedTuple, etc.
- **Less verbose**: No need to call `options()` for simple value access
- **Full functionality**: Aliases, provenance tracking, and all StrategyOptions features still work
- **No API changes**: All existing code continues to work unchanged

---

## v0.4.17 (2026-05-04)

**No breaking changes.**

This release adds a new `options_dict` method for `StrategyOptions` and refactors the existing `AbstractStrategy` method to delegate to it.

### Summary - v0.4.17

- Added `options_dict(opts::StrategyOptions)` method for direct conversion from StrategyOptions to Dict
- Refactored `options_dict(strategy::AbstractStrategy)` to delegate to the new StrategyOptions method
- Added comprehensive tests for the new StrategyOptions method (conversion, type stability, filtering)
- Updated docstrings for both methods with examples
- Updated documentation guide to mention the new method
- Improved architectural coherence by placing conversion logic on the type being converted

### Migration - v0.4.17

**No action required.** All existing code continues to work without changes.

**New behavior:**

- `options_dict` can now be called directly on `StrategyOptions` without a strategy instance
- The existing `options_dict(strategy::AbstractStrategy)` method delegates to the new method internally
- Both methods produce identical results

**Example:**

```julia
# New: Direct conversion from StrategyOptions
opts = Strategies.build_strategy_options(MyStrategy; max_iter=500, tol=1e-6)
dict = Strategies.options_dict(opts)  # Works directly on StrategyOptions

# Existing: Conversion via strategy (still works)
strategy = MyStrategy(opts)
dict = Strategies.options_dict(strategy)  # Delegates to StrategyOptions method
```

**Benefits:**

- **Better testability**: Direct conversion can be tested without creating full strategy instances
- **Reduced duplication**: Conversion logic is centralized in one place (StrategyOptions)
- **Architectural coherence**: Conversion logic belongs to the type being converted
- **No API changes**: All existing code continues to work unchanged

---

## v0.4.15 (2026-04-14)

**No breaking changes.**

This release adds optional strategy descriptions with multi-line display support.

### Summary - v0.4.15

- Added `_print_labeled_multiline()` helper for consistent multi-line text formatting
- Updated all `describe()` functions to use the helper for option and parameter descriptions
- Added `description()` contract for strategies (optional, returns `nothing` by default)
- Implemented `description()` for all modelers (ADNLP, Exa) and solvers (Ipopt, MadNLP, MadNCL, Uno, Knitro)
- Strategy descriptions include reference URLs to external documentation
- Added comprehensive tests for helper, default behavior, and multi-line alignment
- Improved Uno description to accurately reflect its unified modular nature

### Migration - v0.4.15

**No action required.** All existing code continues to work without changes.

**New behavior:**

- `describe()` now displays strategy descriptions (if defined) between hierarchy and metadata
- Multi-line descriptions (with `\n`) are properly indented in tree-style output
- Option descriptions can also use multi-line format (e.g., ADNLP backend option)

**Example:**

```julia
# New: strategy description with URL
describe(Modelers.ADNLP)
# → Shows:
# ADNLP (strategy type)
# ├─ id: :adnlp
# ├─ hierarchy: ADNLP → AbstractNLPModeler → AbstractStrategy
# ├─ description: NLP modeler using ADNLPModels with automatic differentiation.
# │              See: https://jso.dev/ADNLPModels.jl
# └─ metadata: ...
```

**Benefits:**

- **Better discovery**: Users can see what each strategy does and find documentation links
- **Cleaner display**: Multi-line descriptions are properly indented for readability
- **Optional**: Strategies without descriptions continue to work unchanged (default `nothing`)

---

## v0.4.14 (2026-04-12)

**No breaking changes.**

This release improves unknown option error messages with registry search functionality.

### Summary - v0.4.14

- Enhanced error messages when an option doesn't belong to any strategy in the current method
- Added `_find_option_in_registry()` helper function to search for options across all registered strategies
- Error messages now suggest if an option exists in other strategies not in the current method
- Lists all matching strategies with their IDs and family names
- Added comprehensive test coverage for registry search functionality

### Migration - v0.4.14

**No action required.** All existing code continues to work without changes.

**Improved behavior:**

When users provide an unknown option that doesn't exist in any strategy of the current method, the error message now includes helpful suggestions if the option exists in other registered strategies.

**Example:**

```julia
# Before: Generic error message
solve(ocp, :collocation, :adnlp, :ipopt; custom_opt=123)
# → Error: "Option :custom_opt doesn't belong to any strategy in method (:collocation, :adnlp, :ipopt). Available options: ..."

# After: Enhanced error with registry match
solve(ocp, :collocation, :adnlp, :ipopt; custom_opt=123)
# → Error: "Option :custom_opt doesn't belong to any strategy in method (:collocation, :adnlp, :ipopt).
#         This option exists in other strategies: :madnlp (solver).
#         Perhaps you selected the wrong strategy? Consider using a different method."
```

**Benefits:**

- **Better UX**: Users get actionable guidance when they may have chosen the wrong strategy
- **Faster debugging**: Identifies alternative strategies that support the requested option
- **No API changes**: Purely an enhancement of error messages

---

## v0.4.13 (2026-04-07)

### Display Changes (Non-Breaking)

The following changes improve the display format without breaking existing functionality:

#### Strategy Header Display

**Before:**

```text
ADNLP{CPU} (strategy)
```

**After:**

```text
ADNLP (strategy)
```

**Impact:** No functional changes - this is purely a display improvement. The parameter information (`{CPU}`) is still displayed in the "parameters" section below the header.

#### Options Display Order

**Before:**

```text
common options (1 option):
   base_type::DataType (default: Float64)

computed options for CPU:
   backend::Any (default: nothing [computed])
```

**After:**

```text
computed options for CPU:
   backend::Any (default: nothing [computed])

common options (1 option):
   base_type::DataType (default: Float64)
```

**Impact:** No functional changes - this reorders the display to show computed options (parameter-specific) before common options (shared across parameters).

### Migration Notes

No code changes are required. These are display improvements that:

1. **Reduce redundancy** in strategy headers by removing parameter information that's already shown elsewhere
2. **Improve information hierarchy** by showing dynamic computed options before static common options
3. **Maintain all existing information** in a more logical order

---

## v0.4.12 (2026-03-31)

**No breaking changes.**

This release applies code formatting for consistency.

### Summary - v0.4.12

- Applied JuliaFormatter to `src/Strategies/api/describe_registry.jl`
- Minor whitespace formatting for consistency

### Migration - v0.4.12

**No action required.** All existing code continues to work without changes.

---

## v0.4.11-beta (2026-03-29)

**No breaking changes.**

This release improves strategy type display and refactors internal implementation for better maintainability.

### Summary - v0.4.11-beta

- Strategy types in `describe()` output now show clean names without module prefixes
- `Exa{CPU}` instead of `CTSolvers.Modelers.Exa{CTSolvers.Strategies.CPU}`
- Preserves parameter information while removing module clutter
- Refactored `_strategy_type_name` with multiple dispatch for extensibility
- Applied comprehensive documentation standards to all methods

### Migration - v0.4.11-beta

**No action required.** All existing code continues to work without changes.

**Improved behavior:**

- `describe(:cpu, registry)` and `describe(:gpu, registry)` output is more readable
- Strategy type names are cleaner while preserving parameter information
- Internal implementation is more maintainable and follows Julia best practices

**Potential compatibility notes:**

- Output format has changed (improved) but no API changes
- Tests that check exact string output may need updating to expect cleaner type names
- This is purely a display improvement with no functional changes

---

## v0.4.10-beta (2026-03-17)

**No breaking changes.**

This release forces ANSI color codes in all contexts for consistent display.

### Summary - v0.4.10-beta

- Forced ANSI colors in `get_format_codes()` for consistent display across all contexts
- Colors now appear in Documenter documentation (local and remote)
- Improved `describe()`, `OptionDefinition`, `StrategyMetadata`, and `StrategyOptions` display
- Removed color detection to ensure colors work in all environments

### Migration - v0.4.10-beta

**No action required.** All existing code continues to work without changes.

**Improved behavior:**

- All pretty-printed objects now display colors in documentation
- Colors are consistent across terminal, documentation, and CI environments
- `describe()` functions show colored hierarchical output in generated HTML docs

**Potential compatibility notes:**

- Very old terminals that don't support ANSI codes may show escape sequences
- Log files will contain ANSI color codes (generally harmless)
- This follows modern Julia package conventions for colored output

---

## v0.4.8-beta (2026-03-16)

**No breaking changes.**

This release adds parameter description methods and improves hierarchy display across all describe functions.

### Summary - v0.4.8-beta

- Added `description` contract method for `AbstractStrategyParameter` with `NotImplemented` fallback
- Implemented `description` for built-in `CPU` and `GPU` parameters
- Added `describe` methods for parameters (type-direct and registry-aware)
- Display parameter ID, hierarchy chain, and description
- Registry-aware `describe` lists strategies using each parameter
- Improved strategy `describe` to show full hierarchy chain instead of just supertype
- Added `_supertype_chain` helper function for consistent hierarchy display
- Added comprehensive tests following `.windsurf` standards
- Export `description` function for parameters

### Migration - v0.4.8-beta

**No action required.** All existing code continues to work without changes.

**Improved behavior:**

- All `describe` methods now show full hierarchy: `Type → Parent → AbstractStrategy`
- New `describe(CPU)` and `describe(GPU)` provide parameter introspection
- New `describe(:cpu, registry)` and `describe(:gpu, registry)` show strategies using parameters
- Registry-aware `describe` now handles both strategy and parameter IDs with clear disambiguation

---

## v0.4.7-beta (2026-03-15)

**No breaking changes.**

This release adds registry-aware strategy description and enhanced display formatting.

### Summary - v0.4.7-beta

- Added new `Core` module with exception handling and utilities
- Added `describe(id::Symbol, registry::StrategyRegistry)` for comprehensive strategy introspection
- Enhanced pretty printing for strategy options with structured output
- Improved StrategyRegistry display without duplicate IDs
- Added visual separation between parameters and options
- Enhanced extension error display with red coloring and exact names
- Improved module organization and exports across the codebase
- Enhanced strategy registry and contract metadata handling
- Added comprehensive test suite with 53 tests

### Migration - v0.4.7-beta

**No action required.** All existing code continues to work without changes.

**Improved behavior:**

- Strategy registry display is now clearer without duplicate strategy IDs
- Extension errors are displayed in red with exact extension names
- New `describe` function provides detailed strategy introspection from registry
- Visual formatting improvements make output more readable

---

## v0.4.6 (2026-03-10)

**No breaking changes.**

This release fixes a bug in option validation that caused `MethodError` instead of clear error messages.

### Summary - v0.4.6

- Fixed option validator to check types before calling validators
- Improved error messages when wrong types are passed to options
- Added comprehensive tests for type validation

### Migration - v0.4.6

**No action required.** All existing code continues to work without changes.

**Improved behavior:** Code that previously threw `MethodError` (e.g., `ADNLP(backend=CUDABackend())`) now throws clear `IncorrectArgument` with helpful suggestions.

---

## v0.4.5 (2026-03-09)

**No breaking changes.**

This release applies code formatting for consistency.

### Summary - v0.4.5

- Applied JuliaFormatter to entire codebase

### Migration - v0.4.5

**No action required.** All existing code continues to work without changes.

---

## v0.4.3-beta (2026-03-07)

**Breaking change:** Extension-based backend validation for ADNLP modelers.

### Summary - v0.4.3-beta

- Replaced fragile `isdefined(Main, :Enzyme)` checks with Julia's extension system
- ADNLP backend validation now uses proper extension mechanism with tag dispatch
- Missing extensions now throw `ExtensionError` instead of warnings
- New extensions `CTSolversEnzyme` and `CTSolversZygote` required for AD backends

### Breaking Changes - v0.4.3-beta

#### 1. Extension-based backend validation

**Before:** Backend validation used fragile runtime checks:

```julia
# Old approach (fragile)
if isdefined(Main, :Enzyme)
    # Use Enzyme backend
else
    @warn "Enzyme not loaded, using fallback"
end
```

**After:** Backend validation uses Julia's extension system:

```julia
# New approach (robust)
validate_adnlp_backend(Val(:enzyme))  # Throws ExtensionError if not loaded
```

#### 2. Required extensions for AD backends

**Before:** AD backends worked if modules were loaded in Main scope.

**After:** Explicit extensions must be loaded:

```julia
# For Enzyme backend
using CTSolversEnzyme

# For Zygote backend  
using CTSolversZygote
```

#### 3. ExtensionError instead of warnings

**Before:** Missing backends emitted warnings:

```julia
@warn "Enzyme not loaded, using fallback backend"
```

**After:** Missing extensions throw structured errors:

```julia
throw(CTBase.ExtensionError(
    "Enzyme extension not loaded",
    suggestion="using CTSolversEnzyme"
))
```

### Migration - v0.4.3-beta

**For ADNLP backend users:**

```julia
# Add explicit extension loading
# Before
using CTSolvers
adnlp = ADNLP{CPU}()

# After
using CTSolvers
using CTSolversEnzyme  # or CTSolversZygote
adnlp = ADNLP{CPU}(backend=:enzyme)  # now works reliably
```

**For custom ADNLP extensions:**

```julia
# Use the new extension pattern
module CTSolversMyBackend
using CTSolvers
using CTSolvers: Modelers

function Modelers.validate_adnlp_backend(::Val{:mybackend})
    # Your validation logic here
    return true
end
end
```

### Benefits

- **Robust detection**: Extension loading works regardless of module context
- **Type safety**: Proper dispatch using Julia's multiple dispatch
- **Clear errors**: Structured exceptions with actionable suggestions
- **Consistency**: Matches existing CUDA and solver extension patterns

---

## v0.4.0-beta (2026-03-04)

**Breaking change:** Strategy parameter contract enforcement and mandatory parameterization.

### Summary - v0.4.0-beta

- All strategies must now explicitly implement parameter contract methods
- Non-parameterized strategy construction is no longer allowed
- Fallback implementations have been removed and now throw `NotImplemented`
- Enhanced error messages with actionable implementation guidance

### Breaking Changes - v0.4.0-beta

#### 1. Mandatory strategy parameterization

**Before:** Strategies could be constructed without parameters.

```julia
# Old (no longer supported)
solver = Ipopt()
modeler = ADNLP()
```

**After:** All strategies must specify a parameter type.

```julia
# New (required parameterization)
solver = Ipopt{CPU}()
modeler = ADNLP{CPU}()
```

#### 2. Required contract implementation

**Before:** Strategies could rely on default fallback implementations.

**After:** Strategies must implement explicit parameter contract methods:

```julia
# Required for all strategy implementations
function Strategies.parameter(::Type{<:MyStrategy{P}}) where {P<:AbstractStrategyParameter}
    return P
end

function Strategies.default_parameter(::Type{<:MyStrategy})
    return CPU  # or GPU depending on default
end
```

#### 3. Fallback methods removed

**Before:** Default implementations existed for `parameter` and `default_parameter`.

**After:** These methods now throw `NotImplemented` with detailed error messages:

```julia
# Now throws: NotImplemented with required_method, suggestion, and context
Strategies.parameter(MyStrategy)         # → NotImplemented
Strategies.default_parameter(MyStrategy)  # → NotImplemented
```

#### 4. Non-parameterized strategies rejected

**Before:** Parameterless strategy types were accepted.

**After:** Attempting to create non-parameterized strategies throws `IncorrectArgument`:

```julia
MyStrategy()  # → IncorrectArgument: "Strategy must be parameterized"
```

### Migration - v0.4.0-beta

**For existing strategy users:**

```julia
# Update all strategy instantiations
# Old
solver = Ipopt()
modeler = ADNLP()

# New
solver = Ipopt{CPU}()
modeler = ADNLP{CPU}()
```

**For custom strategy implementations:**

```julia
# Add these required methods to your strategy
struct MyStrategy{P<:AbstractStrategyParameter} <: AbstractStrategy
    options::StrategyOptions
end

# Required contract methods
function Strategies.parameter(::Type{<:MyStrategy{P}}) where {P<:AbstractStrategyParameter}
    return P  # Declare the parameter type
end

function Strategies.default_parameter(::Type{<:MyStrategy})
    return CPU  # Specify your default parameter
end
```

**For GPU-enabled strategies:**

```julia
# Support both CPU and GPU
function Strategies.parameter(::Type{<:MyGPUStrategy{P}}) where {P<:Union{CPU,GPU}}
    return P
end

function Strategies.default_parameter(::Type{<:MyGPUStrategy})
    return CPU  # Default to CPU for compatibility
end
```

### Benefits

- **Type safety**: Explicit parameter specification prevents runtime errors
- **Clear contracts**: Strategies must declare their parameter support upfront
- **Better error messages**: Detailed guidance for implementing contracts correctly
- **GPU support**: Clean separation between CPU and GPU execution paths
- **Extensibility**: Framework supports future parameter types beyond CPU/GPU

---

## v0.3.7-beta (2026-02-20)

**Breaking change:** Action option shadowing detection and `route_to` bypass behavior.

### Summary - v0.3.7-beta

- Action options that also exist in strategy families now trigger an `@info` warning
- `route_to(strategy=val)` correctly bypasses action option extraction
- Improved user guidance when action options shadow strategy options

### Breaking Changes - v0.3.7-beta

#### 1. Action option shadowing detection

**Before:** No warning when action options shadow strategy options.

**After:** An `@info` message is emitted when a user-provided action option also exists in a strategy family.

```julia
# Now emits: "Option `display` was intercepted as a global action option. 
# It is also available for the following strategy families: solver. 
# To pass it specifically to a strategy, use `route_to(display=...)`."
solve(ocp; display=false)
```

#### 2. Fixed `route_to` bypass for action options

**Before:** `route_to(strategy=val)` would fail with type error when the option was also defined as an action.

**After:** `route_to` correctly bypasses action extraction and reaches the strategy.

```julia
# Now works correctly - action gets default, strategy gets false
solve(ocp; display=route_to(solver=false))
```

### Migration Guide - v0.3.7-beta

#### No code changes required

These changes are **non-breaking** for existing code. They only add helpful warnings and fix a bug that previously prevented `route_to` from working with action-shadowed options.

#### Understanding the new behavior

```julia
# Action option that also exists in solver
solve(ocp; display=false)
# → Action gets false, solver gets default
# → @info warning emitted about shadowing

# Explicit routing to strategy
solve(ocp; display=route_to(solver=false))
# → Action gets default, solver gets false
# → No warning (user was explicit)
```

### Benefits

- **Better UX**: Users are warned when action options shadow strategy options
- **Fixed bug**: `route_to` now works correctly with action-shadowed options
- **Clear guidance**: Warning messages suggest `route_to` for explicit targeting

---

## v0.3.6-beta (2026-02-19)

**Breaking change:** The routing and validation system has been refactored to simplify responsibilities and introduce a new bypass mechanism.

### Summary - v0.3.6-beta

- `route_all_options()` no longer accepts a `mode` parameter
- `mode=:permissive` behavior is replaced by explicit `bypass(val)` wrapper
- New `BypassValue{T}` type and `bypass(val)` function for validation bypass
- Simplified separation of concerns: routing vs validation

### Breaking Changes - v0.3.6-beta

#### 1. Removed `mode` parameter from `route_all_options`

**Before:**
```julia
routed = Orchestration.route_all_options(
    method, families, action_defs, kwargs, registry;
    mode=:permissive  # or :strict
)
```

**After:**
```julia
routed = Orchestration.route_all_options(
    method, families, action_defs, kwargs, registry
)
```

#### 2. Replaced `mode=:permissive` with explicit bypass

**Before:**
```julia
# Accept unknown options with warning
strat = MySolver(unknown_opt=42; mode=:permissive)
```

**After:**
```julia
# Explicit bypass for unknown options
strat = MySolver(unknown_opt=Strategies.bypass(42))
```

#### 3. Updated `route_to` usage for unknown options

**Before:**
```julia
# Would fail even in permissive mode for unknown options
kwargs = (custom_opt = Strategies.route_to(my_solver=42),)
```

**After:**
```julia
# Explicit bypass for unknown options
kwargs = (custom_opt = Strategies.route_to(my_solver=Strategies.bypass(42)),)
```

### Migration Guide - v0.3.6-beta

#### Replace `mode=:permissive` usage

**For unknown options:**
```julia
# Old
MySolver(custom_opt=42; mode=:permissive)

# New
MySolver(custom_opt=Strategies.bypass(42))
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

#### Remove `mode` parameter from `route_all_options`

```julia
# Old
routed = Orchestration.route_all_options(
    method, families, action_defs, kwargs, registry;
    mode=:strict  # or :permissive
)

# New (no mode parameter)
routed = Orchestration.route_all_options(
    method, families, action_defs, kwargs, registry
)
```

#### Update error handling

`mode=:invalid_mode` now throws `MethodError` instead of `IncorrectArgument`:

```julia
# Old: Would throw IncorrectArgument
try
    Orchestration.route_all_options(...; mode=:invalid_mode)
catch e
    @test e isa Exceptions.IncorrectArgument
end

# New: Throws MethodError
try
    Orchestration.route_all_options(...; mode=:invalid_mode)
catch e
    @test e isa MethodError
end
```

### Benefits

- **Clearer API**: Explicit bypass makes intent obvious
- **Simpler architecture**: `route_all_options` only routes, `build_strategy_options` validates
- **Better error messages**: Unknown option errors now suggest `bypass()` usage
- **Type safety**: `BypassValue{T}` preserves type information through routing

---

## v0.3.3-beta (2026-02-16)

**Breaking change:** The base solver abstract type was renamed from
`AbstractOptimizationSolver` to `AbstractNLPSolver` for consistency with the
`AbstractNLPModeler` naming introduced in v0.3.0.

### Migration

Replace any references to the old abstract type:

```text
AbstractOptimizationSolver → AbstractNLPSolver
```

No other API changes are required.

---

## v0.3.2-beta (2026-02-15)

No breaking changes. This release focused on options getters/encapsulation
and documentation updates.

---

## v0.3.1-beta (2026-02-14)

No breaking changes.

---

## Breaking Changes — v0.3.0-beta

This document describes all breaking changes introduced in CTSolvers.jl v0.3.0-beta
and provides a migration guide for users upgrading from v0.2.x.

---

## Summary

All public types have been renamed to use shorter, module-qualified names.
This aligns with Julia conventions (`Module.Type`) and improves readability.

---

## Type Renaming

### Modelers

| v0.2.x                       | v0.3.0                 |
|------------------------------|------------------------|
| `ADNLPModeler`               | `Modelers.ADNLP`       |
| `ExaModeler`                 | `Modelers.Exa`         |
| `AbstractOptimizationModeler`| `AbstractNLPModeler`   |

### Solvers

| v0.2.x        | v0.3.0           |
|---------------|------------------|
| `IpoptSolver` | `Solvers.Ipopt`  |
| `MadNLPSolver`| `Solvers.MadNLP` |
| `MadNCLSolver`| `Solvers.MadNCL` |
| `KnitroSolver`| `Solvers.Knitro` |

### DOCP

| v0.2.x                             | v0.3.0             |
|------------------------------------|--------------------|
| `DiscretizedOptimalControlProblem` | `DiscretizedModel` |

---

## Migration Guide

### Search-and-replace

The simplest migration is a global search-and-replace in your codebase:

```text
ADNLPModeler                      →  Modelers.ADNLP
ExaModeler                        →  Modelers.Exa
AbstractOptimizationModeler       →  AbstractNLPModeler
IpoptSolver                       →  Solvers.Ipopt
MadNLPSolver                      →  Solvers.MadNLP
MadNCLSolver                      →  Solvers.MadNCL
KnitroSolver                      →  Solvers.Knitro
DiscretizedOptimalControlProblem  →  DiscretizedModel
```

### Code examples

**Before (v0.2.x):**

```julia
using CTSolvers

# Create modeler and solver
modeler = ADNLPModeler(backend=:sparse)
solver = IpoptSolver(max_iter=1000, tol=1e-6)

# Create DOCP
docp = DiscretizedOptimalControlProblem(ocp, builder)
```

**After (v0.3.0):**

```julia
using CTSolvers

# Create modeler and solver
modeler = Modelers.ADNLP(backend=:sparse)
solver = Solvers.Ipopt(max_iter=1000, tol=1e-6)

# Create DOCP
docp = DiscretizedModel(ocp, builder)
```

### Registry creation

**Before:**

```julia
registry = create_registry(
    AbstractOptimizationModeler => (ADNLPModeler, ExaModeler),
    AbstractNLPSolver => (IpoptSolver, MadNLPSolver)
)
```

**After:**

```julia
registry = create_registry(
    AbstractNLPModeler => (Modelers.ADNLP, Modelers.Exa),
    AbstractNLPSolver => (Solvers.Ipopt, Solvers.MadNLP)
)
```

---

## Other Changes

- **`src/Solvers/validation.jl`** has been removed. Validation is now handled
  entirely by the strategy framework (`Strategies.build_strategy_options`).
- **CTModels 0.9 compatibility** — this version requires CTModels v0.9.0-beta or later.
