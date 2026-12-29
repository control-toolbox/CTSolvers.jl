"""
CTSolversMadNLP Extension

Extension providing MadNLP solver metadata, constructor, and backend interface.
Implements the complete Solvers.MadNLP functionality with proper option definitions.
"""
module CTSolversMadNLP

using DocStringExtensions: TYPEDSIGNATURES
using CTSolvers: Optimization
using CTSolvers: Solvers
using CommonSolve: CommonSolve
using CTBase: Strategies
using CTBase: Options
using CTBase: Core
using CTBase: Exceptions
using MadNLP: MadNLP
using NLPModels: NLPModels
using SolverCore: SolverCore

# ============================================================================
# Helper Functions
# ============================================================================

"""
$(TYPEDSIGNATURES)

Return the default linear solver for CPU execution.

Returns `MadNLP.MumpsSolver` which is the standard CPU linear solver.
"""
function Solvers.__madnlp_suite_default_linear_solver(::Type{Strategies.CPU})
    return MadNLP.MumpsSolver
end

"""
$(TYPEDSIGNATURES)

Check if MumpsSolver is consistent with GPU parameter.

# Arguments
- `parameter_type::Type{Strategies.GPU}`: GPU parameter type
- `linear_solver::Type{MadNLP.MumpsSolver}`: CPU linear solver

# Returns
- `Bool`: false (CPU linear solver inconsistent with GPU parameter)

# Notes
- CPU linear solver should not be used with GPU parameter
- Other linear solvers fall through to default implementation (returns true)
"""
function Solvers.__madnlp_suite_consistent_linear_solver(
    ::Type{Strategies.GPU}, linear_solver::Type{MadNLP.MumpsSolver}
)
    return false
end

"""
$(TYPEDSIGNATURES)

Check if UmfpackSolver is consistent with GPU parameter.

# Arguments
- `parameter_type::Type{Strategies.GPU}`: GPU parameter type
- `linear_solver::Type{MadNLP.UmfpackSolver}`: CPU linear solver

# Returns
- `Bool`: false (CPU linear solver inconsistent with GPU parameter)

# Notes
- CPU linear solver should not be used with GPU parameter
- Other linear solvers fall through to default implementation (returns true)
"""
function Solvers.__madnlp_suite_consistent_linear_solver(
    ::Type{Strategies.GPU}, linear_solver::Type{MadNLP.UmfpackSolver}
)
    return false
end

"""
$(TYPEDSIGNATURES)

Check if LapackCPUSolver is consistent with GPU parameter.

# Arguments
- `parameter_type::Type{Strategies.GPU}`: GPU parameter type
- `linear_solver::Type{MadNLP.LapackCPUSolver}`: CPU linear solver

# Returns
- `Bool`: false (CPU linear solver inconsistent with GPU parameter)

# Notes
- CPU linear solver should not be used with GPU parameter
- Other linear solvers fall through to default implementation (returns true)
"""
function Solvers.__madnlp_suite_consistent_linear_solver(
    ::Type{Strategies.GPU}, linear_solver::Type{MadNLP.LapackCPUSolver}
)
    return false
end

"""
$(TYPEDSIGNATURES)

Check if LDLSolver is consistent with GPU parameter.

# Arguments
- `parameter_type::Type{Strategies.GPU}`: GPU parameter type
- `linear_solver::Type{MadNLP.LDLSolver}`: CPU linear solver

# Returns
- `Bool`: false (CPU linear solver inconsistent with GPU parameter)

# Notes
- CPU linear solver should not be used with GPU parameter
- Other linear solvers fall through to default implementation (returns true)
"""
function Solvers.__madnlp_suite_consistent_linear_solver(
    ::Type{Strategies.GPU}, linear_solver::Type{MadNLP.LDLSolver}
)
    return false
end

"""
$(TYPEDSIGNATURES)

Check if CHOLMODSolver is consistent with GPU parameter.

# Arguments
- `parameter_type::Type{Strategies.GPU}`: GPU parameter type
- `linear_solver::Type{MadNLP.CHOLMODSolver}`: CPU linear solver

# Returns
- `Bool`: false (CPU linear solver inconsistent with GPU parameter)

# Notes
- CPU linear solver should not be used with GPU parameter
- Other linear solvers fall through to default implementation (returns true)
"""
function Solvers.__madnlp_suite_consistent_linear_solver(
    ::Type{Strategies.GPU}, linear_solver::Type{MadNLP.CHOLMODSolver}
)
    return false
end

# ============================================================================
# Metadata Definition
# ============================================================================

"""
$(TYPEDSIGNATURES)

Return metadata defining MadNLP options and their specifications.

The metadata is parameterized by the execution backend (CPU or GPU).
For GPU execution, the default linear solver is automatically set to
`MadNLPGPU.CUDSSSolver` instead of `MadNLP.MumpsSolver`.
"""
function Strategies.metadata(
    ::Type{Solvers.MadNLP{P}}
) where {P<:Strategies.AbstractStrategyParameter}
    return Strategies.StrategyMetadata(
        Solvers.__multipliers_option(),
        Strategies.OptionDefinition(;
            name=:max_iter,
            type=Integer,
            default=1000,
            description="Maximum number of interior-point iterations before termination. Set to 0 to evaluate initial point only.",
            aliases=(:maxiter, :max_iterations, :maxit),
            validator=x ->
                x >= 0 || throw(
                    Exceptions.IncorrectArgument(
                        "Invalid max_iter value";
                        got="max_iter=$x",
                        expected="non-negative integer (>= 0)",
                        suggestion="Provide a non-negative value for maximum iterations",
                        context="MadNLP max_iter validation",
                    ),
                ),
        ),
        Strategies.OptionDefinition(;
            name=:tol,
            type=Real,
            default=1e-8,
            description="Convergence tolerance for optimality conditions. The algorithm terminates when optimality error falls below this threshold.",
            validator=x ->
                x > 0 || throw(
                    Exceptions.IncorrectArgument(
                        "Invalid tolerance value";
                        got="tol=$x",
                        expected="positive real number (> 0)",
                        suggestion="Provide a positive tolerance value (e.g., 1e-6, 1e-8)",
                        context="MadNLP tol validation",
                    ),
                ),
        ),
        Strategies.OptionDefinition(;
            name=:print_level,
            type=MadNLP.LogLevels,
            default=MadNLP.INFO,
            description="Logging verbosity level. Valid values: MadNLP.TRACE, DEBUG, INFO (default), NOTICE, WARN, ERROR.",
        ),
        Strategies.OptionDefinition(;
            name=:linear_solver,
            type=Type{<:MadNLP.AbstractLinearSolver},
            default=Solvers.__madnlp_suite_default_linear_solver(P),
            description="Sparse linear solver for the KKT system. Default is MadNLP.MumpsSolver for CPU, MadNLPGPU.CUDSSSolver for GPU. Other options include MadNLP.UmfpackSolver, MadNLP.LDLSolver, MadNLP.CHOLMODSolver.",
            computed=true,  # Default is computed from parameter P
            validator=function (linear_solver)
                if !Solvers.__madnlp_suite_consistent_linear_solver(P, linear_solver)
                    param_str = P == Strategies.CPU ? "CPU" : "GPU"
                    @warn "Inconsistent linear solver ($linear_solver) for $param_str parameter" maxlog =
                        1
                end
                return linear_solver
            end,
        ),
        # ---- Termination options ----
        Strategies.OptionDefinition(;
            name=:acceptable_tol,
            type=Real,
            default=Core.NotProvided,
            description="Relaxed tolerance for acceptable solution. If optimality error stays below this for 'acceptable_iter' iterations, algorithm terminates with SOLVED_TO_ACCEPTABLE_LEVEL.",
            aliases=(:acc_tol,),
            validator=x ->
                x > 0 || throw(
                    Exceptions.IncorrectArgument(
                        "Invalid acceptable_tol value";
                        got="acceptable_tol=$x",
                        expected="positive real number (> 0)",
                        suggestion="Provide a positive tolerance (typically 1e-6)",
                        context="MadNLP acceptable_tol validation",
                    ),
                ),
        ),
        Strategies.OptionDefinition(;
            name=:acceptable_iter,
            type=Integer,
            default=Core.NotProvided,
            description="Number of consecutive iterations with acceptable (but not optimal) error required before accepting the solution.",
            validator=x ->
                x >= 1 || throw(
                    Exceptions.IncorrectArgument(
                        "Invalid acceptable_iter value";
                        got="acceptable_iter=$x",
                        expected="positive integer (>= 1)",
                        suggestion="Provide a positive integer (typically 15)",
                        context="MadNLP acceptable_iter validation",
                    ),
                ),
        ),
        Strategies.OptionDefinition(;
            name=:max_wall_time,
            type=Real,
            default=Core.NotProvided,
            description="Maximum wall-clock time limit in seconds. Algorithm terminates with MAXIMUM_WALLTIME_EXCEEDED if exceeded.",
            aliases=(:max_time, :maxtime, :time_limit),
            validator=x ->
                x > 0 || throw(
                    Exceptions.IncorrectArgument(
                        "Invalid max_wall_time value";
                        got="max_wall_time=$x",
                        expected="positive real number (> 0)",
                        suggestion="Provide a positive time limit in seconds",
                        context="MadNLP max_wall_time validation",
                    ),
                ),
        ),
        Strategies.OptionDefinition(;
            name=:diverging_iterates_tol,
            type=Real,
            default=Core.NotProvided,
            description="NLP error threshold above which algorithm is declared diverging. Terminates with DIVERGING_ITERATES status.",
            validator=x ->
                x > 0 || throw(
                    Exceptions.IncorrectArgument(
                        "Invalid diverging_iterates_tol value";
                        got="diverging_iterates_tol=$x",
                        expected="positive real number (> 0)",
                        suggestion="Provide a large positive value (typically 1e20)",
                        context="MadNLP diverging_iterates_tol validation",
                    ),
                ),
        ),
        # ---- NLP Scaling Options ----
        Strategies.OptionDefinition(;
            name=:nlp_scaling,
            type=Bool,
            default=Core.NotProvided,
            description="Whether to scale the NLP problem. If true, MadNLP automatically scales the objective and constraints.",
        ),
        Strategies.OptionDefinition(;
            name=:nlp_scaling_max_gradient,
            type=Real,
            default=Core.NotProvided,
            description="Maximum allowed gradient value when scaling the NLP problem. Used to prevent excessive scaling.",
            validator=x ->
                x > 0 || throw(
                    Exceptions.IncorrectArgument(
                        "Invalid nlp_scaling_max_gradient value";
                        got="nlp_scaling_max_gradient=$x",
                        expected="positive real number (> 0)",
                        suggestion="Provide a positive value (typically 100.0)",
                        context="MadNLP nlp_scaling_max_gradient validation",
                    ),
                ),
        ),
        # ---- Structural Options ----
        Strategies.OptionDefinition(;
            name=:jacobian_constant,
            type=Bool,
            default=Core.NotProvided,
            description="Whether the Jacobian of the constraints is constant (i.e., linear constraints). Can improve performance.",
            aliases=(:jacobian_cst,),
        ),
        Strategies.OptionDefinition(;
            name=:hessian_constant,
            type=Bool,
            default=Core.NotProvided,
            description="Whether the Hessian of the Lagrangian is constant (i.e., quadratic objective with linear constraints). Can improve performance.",
            aliases=(:hessian_cst,),
        ),
        # ---- Initialization Options ----
        Strategies.OptionDefinition(;
            name=:bound_push,
            type=Real,
            default=Core.NotProvided,
            description="Amount by which the initial point is pushed inside the bounds to ensure strictly interior starting point.",
            validator=x ->
                x > 0 || throw(
                    Exceptions.IncorrectArgument(
                        "Invalid bound_push value";
                        got="bound_push=$x",
                        expected="positive real number (> 0)",
                        suggestion="Provide a positive value (e.g., 0.01)",
                        context="MadNLP bound_push validation",
                    ),
                ),
        ),
        Strategies.OptionDefinition(;
            name=:bound_fac,
            type=Real,
            default=Core.NotProvided,
            description="Factor to determine how much the initial point is pushed inside the bounds.",
            validator=x ->
                x > 0 || throw(
                    Exceptions.IncorrectArgument(
                        "Invalid bound_fac value";
                        got="bound_fac=$x",
                        expected="positive real number (> 0)",
                        suggestion="Provide a positive value (e.g., 0.01)",
                        context="MadNLP bound_fac validation",
                    ),
                ),
        ),
        Strategies.OptionDefinition(;
            name=:constr_mult_init_max,
            type=Real,
            default=Core.NotProvided,
            description="Maximum allowed value for the initial constraint multipliers.",
            validator=x ->
                x >= 0 || throw(
                    Exceptions.IncorrectArgument(
                        "Invalid constr_mult_init_max value";
                        got="constr_mult_init_max=$x",
                        expected="non-negative real number (>= 0)",
                        suggestion="Provide a non-negative value (e.g., 1000.0)",
                        context="MadNLP constr_mult_init_max validation",
                    ),
                ),
        ),
        Strategies.OptionDefinition(;
            name=:fixed_variable_treatment,
            type=Type{<:MadNLP.AbstractFixedVariableTreatment},
            default=Core.NotProvided,
            description="Method to handle fixed variables. Options: MadNLP.MakeParameter, MadNLP.RelaxBound, MadNLP.NoFixedVariables.",
        ),
        Strategies.OptionDefinition(;
            name=:equality_treatment,
            type=Type{<:MadNLP.AbstractEqualityTreatment},
            default=Core.NotProvided,
            description="Method to handle equality constraints. Options: MadNLP.EnforceEquality, MadNLP.RelaxEquality.",
        ),
        # ---- Advanced Options ----
        Strategies.OptionDefinition(;
            name=:kkt_system,
            type=Union{Type{<:MadNLP.AbstractKKTSystem},UnionAll},
            default=Core.NotProvided,
            description="KKT system solver type (e.g., MadNLP.SparseKKTSystem, MadNLP.DenseKKTSystem).",
        ),
        Strategies.OptionDefinition(;
            name=:hessian_approximation,
            type=Union{Type{<:MadNLP.AbstractHessian},UnionAll},
            default=Core.NotProvided,
            description="Hessian approximation method (e.g., MadNLP.ExactHessian, MadNLP.CompactLBFGS, MadNLP.BFGS).",
        ),
        Strategies.OptionDefinition(;
            name=:inertia_correction_method,
            type=Type{<:MadNLP.AbstractInertiaCorrector},
            default=Core.NotProvided,
            description="Method for assumption of inertia correction (e.g., MadNLP.InertiaAuto, MadNLP.InertiaBased).",
        ),
        Strategies.OptionDefinition(;
            name=:mu_init,
            type=Real,
            default=Core.NotProvided,
            description="Initial value for the barrier parameter mu. Sets `barrier=MadNLP.MonotoneUpdate(; mu_init, mu_min)`, the other fields keeping MadNLP's defaults; not with `barrier`.",
            validator=x ->
                x > 0 || throw(
                    Exceptions.IncorrectArgument(
                        "Invalid mu_init value";
                        got="mu_init=$x",
                        expected="positive real number (> 0)",
                        suggestion="Provide a positive value (e.g., 1e-1)",
                        context="MadNLP mu_init validation",
                    ),
                ),
        ),
        Strategies.OptionDefinition(;
            name=:mu_min,
            type=Real,
            default=Core.NotProvided,
            description="Minimum value for the barrier parameter mu. Sets `barrier=MadNLP.MonotoneUpdate(; mu_init, mu_min)`, the other fields keeping MadNLP's defaults; not with `barrier`.",
            validator=x ->
                x > 0 || throw(
                    Exceptions.IncorrectArgument(
                        "Invalid mu_min value";
                        got="mu_min=$x",
                        expected="positive real number (> 0)",
                        suggestion="Provide a positive value (e.g., 1e-11)",
                        context="MadNLP mu_min validation",
                    ),
                ),
        ),
        Strategies.OptionDefinition(;
            name=:barrier,
            type=MadNLP.AbstractBarrierUpdate,
            default=Core.NotProvided,
            description="Update rule of the barrier parameter, with its `mu_init` and `mu_min` (e.g., MadNLP.MonotoneUpdate(; mu_init=1e-3), MadNLP.LOQOUpdate(), MadNLP.QualityFunctionUpdate()). Default: MadNLP.MonotoneUpdate, with `mu_min` from `tol`.",
        ),
        Strategies.OptionDefinition(;
            name=:tau_min,
            type=Real,
            default=Core.NotProvided,
            description="Lower bound for the fraction-to-the-boundary parameter tau.",
            validator=x ->
                x > 0 && x < 1 || throw(
                    Exceptions.IncorrectArgument(
                        "Invalid tau_min value";
                        got="tau_min=$x",
                        expected="real number between 0 and 1 (exclusive)",
                        suggestion="Provide a value between 0 and 1 (e.g., 0.99)",
                        context="MadNLP tau_min validation",
                    ),
                ),
        ),
    )
end

# ============================================================================
# Constructor implementation
# ============================================================================

"""
$(TYPEDSIGNATURES)

Build a MadNLP with validated options.

# Arguments
- `::Type{Solvers.MadNLPTag}`: Tag type for dispatch
- `parameter::Type{<:Strategies.AbstractStrategyParameter}`: Execution parameter type (`Strategies.CPU` or `Strategies.GPU`)
- `mode::Symbol=:strict`: Validation mode (`:strict` or `:permissive`)
  - `:strict` (default): Rejects unknown options with detailed error message
  - `:permissive`: Accepts unknown options with warning, stores with `:user` source
- `kwargs...`: Options to pass to the MadNLP constructor

# Example

```julia
# Conceptual usage
solver_cpu = _build_madnlp_solver(MadNLPTag, Strategies.CPU; max_iter=1000)
solver_gpu = _build_madnlp_solver(MadNLPTag, Strategies.GPU; max_iter=1000)  # requires MadNLPGPU, CUDA, CUDSS
```
"""
function Solvers._build_madnlp_solver(
    ::Type{Solvers.MadNLPTag},
    parameter::Type{<:Strategies.AbstractStrategyParameter};
    mode::Symbol=:strict,
    kwargs...,
)
    opts = Strategies.build_strategy_options(
        Solvers.MadNLP{parameter}; mode=mode, kwargs...
    )
    options = Strategies.options_dict(opts)
    if haskey(options, :barrier) && any(k -> haskey(options, k), BARRIER_PARAMETERS)
        throw(
            Exceptions.IncorrectArgument(
                "Conflicting barrier options";
                got="barrier together with $(join(filter(k -> haskey(options, k), BARRIER_PARAMETERS), ", "))",
                expected="either barrier, or mu_init and mu_min",
                suggestion="Set mu_init and mu_min in the barrier update, e.g. barrier=MadNLP.MonotoneUpdate(; mu_init=1e-3)",
                context="MadNLP barrier options",
            ),
        )
    end
    return Solvers.MadNLP{parameter}(opts)
end

# Since MadNLP 0.10 the barrier parameter is read from the option `barrier` only: MadNLP
# ignores `mu_init` and `mu_min` given on their own (#321). They are moved into the default
# barrier update of MadNLP, built with the same `tol`, so that its other fields keep their
# defaults (`mu_min` computed from `tol`).
const BARRIER_PARAMETERS = (:mu_init, :mu_min)

function _barrier!(options::AbstractDict{Symbol})
    given = filter(k -> haskey(options, k), BARRIER_PARAMETERS)
    isempty(given) && return options
    # `callback`, `kkt_system` and `linear_solver` have no default; they do not change the barrier.
    defaults = (k => options[k] for k in (:tol, :barrier_tol_factor) if haskey(options, k))
    barrier = MadNLP.MadNLPOptions{Float64}(;
        callback=MadNLP.SparseCallback,
        kkt_system=MadNLP.SparseKKTSystem,
        linear_solver=MadNLP.MumpsSolver,
        defaults...,
    ).barrier
    for k in given
        setfield!(barrier, k, Float64(pop!(options, k)))
    end
    options[:barrier] = barrier
    return options
end

# ============================================================================
# Solve method with display handling
# ============================================================================

"""
$(TYPEDSIGNATURES)

Solve an NLP problem using MadNLP.

# Arguments
- `nlp::NLPModels.AbstractNLPModel`: The NLP problem to solve
- `display::Bool`: Whether to show solver output (default: true)

# Returns
- `MadNLP.MadNLPExecutionStats`: MadNLP execution statistics,
  with the multipliers in the convention of CTSolvers (see
  `Solvers.normalize_multipliers!`)
"""
function CommonSolve.solve(
    nlp::NLPModels.AbstractNLPModel, solver::Solvers.MadNLP; display::Bool=true
)::MadNLP.MadNLPExecutionStats
    options = Strategies.options_dict(solver)
    mult = pop!(options, :multipliers)
    options[:print_level] = display ? options[:print_level] : MadNLP.ERROR
    _barrier!(options)
    stats = solve_with_madnlp(nlp; options...)
    return mult === :native ? stats : _normalize_multipliers!(stats, solver, nlp)
end

# For a maximisation, the rows are those of F as written (`unpack_y!` applies the sign of the
# objective). The bounds are those of the minimisation with MadNLP 0.10, and those of F as
# written since MadNLP 0.11, where `unpack_z!` applies the sign as well.
const _BOUNDS_AS_WRITTEN = pkgversion(MadNLP) >= v"0.11"

function Solvers.reference_multipliers!(
    ::Solvers.MadNLP,
    y::AbstractVector,
    zL::AbstractVector,
    zU::AbstractVector,
    minimize::Bool,
)
    minimize && return nothing
    y .= .-y
    if _BOUNDS_AS_WRITTEN
        zL .= .-zL
        zU .= .-zU
    end
    return nothing
end

# Multipliers in the convention of CTSolvers (see `Solvers.normalize_multipliers!`).
function _normalize_multipliers!(stats, solver, nlp::NLPModels.AbstractNLPModel)
    return Solvers.normalize_multipliers!(
        stats,
        solver,
        NLPModels.get_lcon(nlp),
        NLPModels.get_ucon(nlp),
        NLPModels.get_minimize(nlp),
    )
end

# ============================================================================
# Backend solver interface
# ============================================================================

"""
$(TYPEDSIGNATURES)

Backend interface for MadNLP solver.

Calls MadNLP to solve the NLP problem.
"""
function solve_with_madnlp(
    nlp::NLPModels.AbstractNLPModel; kwargs...
)::MadNLP.MadNLPExecutionStats
    solver = MadNLP.MadNLPSolver(nlp; kwargs...)
    return MadNLP.solve!(solver)
end

"""
$(TYPEDSIGNATURES)

Extract solver information from MadNLP execution statistics.

# Arguments
- `nlp_solution::MadNLP.MadNLPExecutionStats`: MadNLP execution statistics

# Returns
A 6-element tuple `(objective, iterations, constraints_violation, message, status, successful)`:
- `objective::Float64`: The final objective value
- `iterations::Int`: Number of iterations performed
- `constraints_violation::Float64`: Maximum constraint violation (primal feasibility)
- `message::String`: Solver identifier string ("MadNLP")
- `status::Symbol`: Termination status from SolverCore
- `successful::Bool`: Whether the solver converged successfully
"""
function Solvers.extract_solver_infos(nlp_solution::MadNLP.MadNLPExecutionStats)
    objective = nlp_solution.objective
    iterations = nlp_solution.iter
    constraints_violation = nlp_solution.primal_feas
    status = Symbol(nlp_solution.status)
    successful = (status == :SOLVE_SUCCEEDED) || (status == :SOLVED_TO_ACCEPTABLE_LEVEL)
    return objective, iterations, constraints_violation, "MadNLP", status, successful
end

end
