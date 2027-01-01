#!/usr/bin/env julia

using TOML

const WORKSPACE_ROOT = normpath(joinpath(@__DIR__, ".."))
const ENVIRONMENT_PATH = joinpath(WORKSPACE_ROOT, "environments", "public-smoke")
const LOCK_PATH = joinpath(WORKSPACE_ROOT, "workspace.lock.toml")
const CHILDREN = [
    (name = "AIMORA.jl", path = "AIMORA.jl"),
    (name = "AIMORAPlatform", path = "AIMORAPlatform"),
    (name = "AIMORAResources", path = "AIMORAResources"),
    (name = "AIMORAStudio", path = "AIMORAStudio"),
]

function git_command(arguments...; directory = WORKSPACE_ROOT)
    return Cmd(Cmd(["git", String.(arguments)...]); dir = directory)
end

git_output(arguments...; directory = WORKSPACE_ROOT) = read(git_command(arguments...; directory), String)
git_run(arguments...; directory = WORKSPACE_ROOT) = run(git_command(arguments...; directory))

function julia_command(arguments...; directory = WORKSPACE_ROOT)
    return Cmd(`$(Base.julia_cmd()) --startup-file=no $(String.(arguments))`; dir = directory)
end

function initialized(child)
    return ispath(joinpath(WORKSPACE_ROOT, child.path, ".git"))
end

function index_gitlink(path)
    return strip(git_output("rev-parse", ":$(path)"))
end

function child_head(child)
    initialized(child) || error("uninitialized public child: $(child.path); run init")
    return strip(git_output("rev-parse", "HEAD"; directory = joinpath(WORKSPACE_ROOT, child.path)))
end

function root_gitlinks()
    paths = String[]
    for line in split(git_output("ls-files", "--stage"), '\n'; keepempty = false)
        fields = split(line)
        fields[1] == "160000" && push!(paths, fields[4])
    end
    return sort(paths)
end

function verify_topology()
    expected = sort([child.path for child in CHILDREN])
    root_gitlinks() == expected || error("public workspace must contain exactly four canonical root Gitlinks")
    all(length(split(path, '/')) == 1 for path in expected) || error("nested public Gitlink path")
    ispath(joinpath(WORKSPACE_ROOT, "components")) && error("retired components directory is present")
    module_text = read(joinpath(WORKSPACE_ROOT, ".gitmodules"), String)
    occursin("branch =", module_text) && error("branch-following submodule configuration is prohibited")
    occursin("git@", module_text) && error("public submodules must use public HTTPS URLs")
    for child in CHILDREN
        initialized(child) || continue
        for line in split(git_output("ls-files", "--stage"; directory = joinpath(WORKSPACE_ROOT, child.path)), '\n'; keepempty = false)
            startswith(line, "160000 ") && error("nested active submodule in $(child.path)")
        end
    end
    return nothing
end

function child_dirty(child)
    return !isempty(strip(git_output("status", "--porcelain"; directory = joinpath(WORKSPACE_ROOT, child.path))))
end

function write_lock()
    verify_topology()
    for child in CHILDREN
        initialized(child) || error("cannot lock uninitialized child: $(child.path)")
        child_dirty(child) && error("cannot lock dirty child: $(child.path)")
        child_head(child) == index_gitlink(child.path) || error("child HEAD differs from Gitlink: $(child.path)")
        git_run("fetch", "--quiet", "origin", "main"; directory = joinpath(WORKSPACE_ROOT, child.path))
        success(git_command("merge-base", "--is-ancestor", child_head(child), "origin/main"; directory = joinpath(WORKSPACE_ROOT, child.path))) ||
            error("child revision is not reachable from remote main: $(child.path)")
    end
    open(LOCK_PATH, "w") do stream
        println(stream, "schema = \"aimora-open-workspace-lock-v1\"")
        println(stream, "generated_from_gitlinks = true")
        println(stream, "workspace_commit = \"uncommitted\"")
        for child in CHILDREN
            println(stream)
            println(stream, "[[child]]")
            println(stream, "name = \"$(child.name)\"")
            println(stream, "path = \"$(child.path)\"")
            println(stream, "visibility = \"public\"")
            println(stream, "commit = \"$(index_gitlink(child.path))\"")
        end
    end
    println("Wrote ", LOCK_PATH)
    return nothing
end

function verify_lock()
    verify_topology()
    isfile(LOCK_PATH) || error("missing workspace.lock.toml")
    lock = TOML.parsefile(LOCK_PATH)
    lock["schema"] == "aimora-open-workspace-lock-v1" || error("unexpected lock schema")
    lock["generated_from_gitlinks"] || error("lock is not generated from Gitlinks")
    rows = Dict(String(row["path"]) => row for row in lock["child"])
    sort(collect(keys(rows))) == sort([child.path for child in CHILDREN]) || error("lock child set differs from Gitlinks")
    for child in CHILDREN
        initialized(child) || error("uninitialized child: $(child.path)")
        revision = index_gitlink(child.path)
        child_head(child) == revision || error("HEAD/Gitlink mismatch: $(child.path)")
        rows[child.path]["commit"] == revision || error("lock/Gitlink mismatch: $(child.path)")
        rows[child.path]["visibility"] == "public" || error("nonpublic lock visibility: $(child.path)")
        child_dirty(child) && error("dirty public child: $(child.path)")
    end
    println("workspace.lock.toml matches all four public Gitlinks and child HEADs")
    return nothing
end

function setup_environment()
    run(julia_command(joinpath(WORKSPACE_ROOT, "tools", "setup-environment.jl")))
end

function public_api_smoke()
    expression = """
        using AIMORA
        @assert !AIMORA.solver_available()
        result = AIMORA.prepare_study(nothing, :emt)
        @assert result isa AIMORA.SolverUnavailableResult
        @assert result.operation == :prepare_study
        @assert result.mode == :open_core
        println(\"Optional production backend: unavailable (expected public mode)\")
    """
    run(julia_command("--project=$(ENVIRONMENT_PATH)", "-e", expression))
end

function initialize_workspace()
    verify_topology()
    git_run("submodule", "sync", "--", (child.path for child in CHILDREN)...)
    git_run("submodule", "update", "--init", "--", (child.path for child in CHILDREN)...)
    setup_environment()
    verify_lock()
    println("AIMORA public workspace initialized at exact Gitlink revisions")
    return nothing
end

function doctor()
    Sys.which("git") === nothing && error("Git is required")
    verify_lock()
    public_api_smoke()
    node = Sys.which("node")
    npm = Sys.which(Sys.iswindows() ? "npm.cmd" : "npm")
    println("Julia: ", VERSION)
    println("Git: available")
    println("Node: ", node === nothing ? "unavailable; Studio workflows disabled" : "available")
    println("npm: ", npm === nothing ? "unavailable; Studio workflows disabled" : "available")
    println("Public workspace doctor passed")
    return nothing
end

function status(machine_output)
    verify_topology()
    lock = isfile(LOCK_PATH) ? TOML.parsefile(LOCK_PATH) : Dict{String,Any}()
    rows = haskey(lock, "child") ? Dict(String(row["path"]) => row for row in lock["child"]) : Dict{String,Any}()
    machine_output && println("schema = \"aimora-open-worktree-status-v1\"")
    for child in CHILDREN
        if !initialized(child)
            machine_output ? println("\n[[child]]\npath = \"$(child.path)\"\ninitialized = false") : println(child.path, "\tuninitialized")
            continue
        end
        head = child_head(child)
        gitlink = index_gitlink(child.path)
        branch = strip(git_output("branch", "--show-current"; directory = joinpath(WORKSPACE_ROOT, child.path)))
        isempty(branch) && (branch = "detached")
        dirty = child_dirty(child)
        lock_revision = haskey(rows, child.path) ? String(rows[child.path]["commit"]) : ""
        if machine_output
            println("\n[[child]]")
            println("path = \"$(child.path)\"")
            println("initialized = true")
            println("branch = \"$(branch)\"")
            println("head = \"$(head)\"")
            println("gitlink = \"$(gitlink)\"")
            println("dirty = ", dirty)
            println("lock_agrees = ", lock_revision == gitlink)
        else
            println(child.path, '\t', branch, '\t', head[1:12], '\t', dirty ? "dirty" : "clean", '\t', lock_revision == gitlink ? "locked" : "lock-mismatch")
        end
    end
    return nothing
end

function test_workspace()
    verify_lock()
    run(julia_command(joinpath(WORKSPACE_ROOT, "tools", "verify-public-workspace.jl")))
    setup_environment()
    public_api_smoke()
    run(julia_command(joinpath(WORKSPACE_ROOT, "AIMORAPlatform", "test", "runtests.jl")))
    run(julia_command(joinpath(WORKSPACE_ROOT, "AIMORAResources", "test", "runtests.jl")))
    run(julia_command(
        "--project=$(joinpath(WORKSPACE_ROOT, "AIMORA.jl"))",
        joinpath(WORKSPACE_ROOT, "AIMORA.jl", "test", "runtests.jl"),
    ))
    npm = Sys.which(Sys.iswindows() ? "npm.cmd" : "npm")
    npm === nothing && error("npm is required for the Studio public test")
    run(Cmd(Cmd([npm, "test"]); dir = joinpath(WORKSPACE_ROOT, "AIMORAStudio")))
    println("AIMORA public workspace tests passed")
    return nothing
end

const ACCOUNT_URL = "https://aimora-access.ahmelkholy.workers.dev/account"

function installation()
    default_root = Sys.isapple() ? "/Applications/aimora-studio.app/Contents/Resources/AIMORA" :
                   Sys.islinux() ? "/opt/aimora" : ""
    home = get(ENV, "AIMORA_RUNTIME_HOME", default_root)
    isabspath(home) || error("Set AIMORA_RUNTIME_HOME to the installed runtime folder. Sign in at $ACCOUNT_URL")
    (Sys.iswindows() || Sys.islinux() || Sys.isapple()) || error("Unsupported runtime platform.")
    return home
end

function activate(home; renew=false, ensure=false, software=false)
    any(key -> haskey(ENV,key), ("CI","AIMORA_UNATTENDED")) &&
        error("Use a preactivated runtime in unattended jobs.")
    if !Sys.iswindows()
        assistant = joinpath(home,"AIMORA")
        isfile(assistant) || error("Missing AIMORA launcher. Check AIMORA_RUNTIME_HOME.")
        mode = renew ? "renew" : ensure ? "ensure" : "activate"
        return run(Cmd([assistant,mode]))
    end
    assistant = joinpath(home, "Activate.ps1")
    isfile(assistant) || error("Missing Windows activation assistant. Check AIMORA_RUNTIME_HOME.")
    powershell = joinpath(ENV["SystemRoot"], "System32", "WindowsPowerShell", "v1.0", "powershell.exe")
    args = [powershell, "-NoProfile", "-ExecutionPolicy", "AllSigned", "-File", assistant]
    renew && push!(args, "-Renew")
    ensure && push!(args, "-Ensure")
    software && push!(args, "-Software")
    run(Cmd(args))
end

function simulate(arguments)
    script = abspath(first(arguments))
    isfile(script) && endswith(lowercase(script), ".jl") || error("Choose an existing .jl study script.")
    home = installation()
    exe = joinpath(home, "runtime", "bin", Sys.iswindows() ? "julia.exe" : "julia")
    image = joinpath(dirname(exe), Sys.iswindows() ? "aimora.dll" : Sys.isapple() ? "aimora.dylib" : "aimora.so")
    project = joinpath(home, "environment")
    all(isfile, (exe, image, joinpath(project, "Project.toml"))) ||
        error("Incomplete AIMORA installation. Check AIMORA_RUNTIME_HOME.")
    localdata = Sys.iswindows() ? ENV["LOCALAPPDATA"] : joinpath(homedir(),Sys.isapple() ? "Library/Application Support" : ".local/share")
    license = joinpath(localdata, "AIMORA", "aimora.lic")
    if stdin isa Base.TTY && !haskey(ENV, "CI") && !haskey(ENV, "AIMORA_UNATTENDED")
        activate(home; ensure=true)
    elseif !isfile(license)
        error("Run aimora-open activate before running a study.")
    end
    # The runtime performs all authorization, including after the assistant exits.
    guard = joinpath(@__DIR__, "licensed-study.jl")
    command = Cmd([exe, "--startup-file=no", "--history-file=no", "--sysimage=$image",
                   "--project=$project", "-L", guard, "--", script, arguments[2:end]...])
    depot = joinpath(localdata, "AIMORA", "depot")
    sep = Sys.iswindows() ? ";" : ":"
    process = run(ignorestatus(addenv(command, "JULIA_DEPOT_PATH" => depot * sep,
                                    "JULIA_LOAD_PATH" => "@" * sep * "@stdlib")))
    return Int(process.exitcode)
end

function usage()
    println("usage: aimora-open <init|doctor|status [--machine]|lock|verify-lock|test|account|activate [--software]|renew|simulate study.jl [args...]>")
end

function main(arguments)
    isempty(arguments) && (usage(); return 2)
    command = first(arguments)
    if command == "account" && length(arguments) == 1
        println(ACCOUNT_URL)
    elseif command == "activate" && (length(arguments) == 1 || arguments == ["activate", "--software"])
        activate(installation(); software=length(arguments)==2)
    elseif command == "renew" && length(arguments) == 1
        activate(installation(); renew=true)
    elseif command == "simulate" && length(arguments) >= 2
        return simulate(arguments[2:end])
    elseif command == "init" && length(arguments) == 1
        initialize_workspace()
    elseif command == "doctor" && length(arguments) == 1
        doctor()
    elseif command == "status" && (length(arguments) == 1 || arguments == ["status", "--machine"])
        status(length(arguments) == 2)
    elseif command == "lock" && length(arguments) == 1
        write_lock()
    elseif command == "verify-lock" && length(arguments) == 1
        verify_lock()
    elseif command == "test" && length(arguments) == 1
        test_workspace()
    else
        usage()
        return 2
    end
    return 0
end

try
    exit(main(ARGS))
catch error_value
    showerror(stderr, error_value, catch_backtrace())
    println(stderr)
    exit(1)
end
