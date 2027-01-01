#!/usr/bin/env julia

using Test
using TOML

const WORKSPACE_ROOT = normpath(joinpath(@__DIR__, ".."))
const EXPECTED_CHILDREN = ["AIMORA.jl", "AIMORAPlatform", "AIMORAResources", "AIMORAStudio"]
const ROOT_METADATA = [
    ".gitmodules",
    "README.md",
    "CONTRIBUTING.md",
    "repositories.toml",
    "repository-graph.toml",
    "workspace.lock.toml",
    "AIMORA.code-workspace",
    joinpath("environments", "public-smoke", "Project.toml"),
    joinpath("bin", "aimora-open"),
    joinpath("bin", "aimora-open.jl"),
    joinpath("bin", "aimora-open.ps1"),
    joinpath("tools", "setup-environment.jl"),
]

git_output(arguments...) = read(Cmd(Cmd(["git", arguments...]); dir = WORKSPACE_ROOT), String)

function root_gitlinks()
    paths = String[]
    for line in split(git_output("ls-files", "--stage"), '\n'; keepempty = false)
        fields = split(line)
        fields[1] == "160000" && push!(paths, fields[4])
    end
    return sort(paths)
end

@testset "AIMORA public workspace boundary" begin
    @test root_gitlinks() == sort(EXPECTED_CHILDREN)
    @test all(length(split(path, '/')) == 1 for path in root_gitlinks())
    @test !ispath(joinpath(WORKSPACE_ROOT, "components"))

    module_text = read(joinpath(WORKSPACE_ROOT, ".gitmodules"), String)
    @test !occursin("branch =", module_text)
    @test !occursin("git@", module_text)

    registry = TOML.parsefile(joinpath(WORKSPACE_ROOT, "repositories.toml"))
    @test registry["gitlinks_authoritative"]
    @test registry["root_level_submodules"]
    @test !registry["recursive_submodules_allowed"]
    @test sort([repository["path"] for repository in registry["repository"]]) == sort(EXPECTED_CHILDREN)
    @test all(repository["visibility"] == "public" for repository in registry["repository"])
    @test all(startswith(repository["url"], "https://github.com/AIMORA-dev/") for repository in registry["repository"])

    lock = TOML.parsefile(joinpath(WORKSPACE_ROOT, "workspace.lock.toml"))
    @test lock["generated_from_gitlinks"]
    @test sort([child["path"] for child in lock["child"]]) == sort(EXPECTED_CHILDREN)
    for child in lock["child"]
        @test child["visibility"] == "public"
        @test child["commit"] == strip(git_output("rev-parse", ":$(child["path"])") )
    end

    for child in EXPECTED_CHILDREN
        nested = read(Cmd(Cmd(["git", "ls-files", "--stage"]); dir = joinpath(WORKSPACE_ROOT, child)), String)
        @test !any(startswith(line, "160000 ") for line in split(nested, '\n'; keepempty = false))
    end

    public_metadata = join((read(joinpath(WORKSPACE_ROOT, path), String) for path in ROOT_METADATA), '\n')
    @test !occursin("git@github.com", public_metadata)
    @test !occursin("AIMORAValidation", public_metadata)
    @test !occursin("AIMORASolvers", public_metadata)
    @test !occursin("src/solvers", public_metadata)
end

@testset "Account and licensed study launcher" begin
    cli = joinpath(WORKSPACE_ROOT, "bin", "aimora-open.jl")
    command = `$(Base.julia_cmd()) --startup-file=no $cli`
    @test strip(read(`$command account`, String)) == "https://aimora-access.ahmelkholy.workers.dev/account"
    mktempdir() do directory
        script = joinpath(directory, "test study.jl")
        marker = joinpath(directory, "unexpected")
        write(script, "touch(ARGS[1])")
        for home in ("", "relative", directory)
            attempt = addenv(`$command simulate $script $marker`, "AIMORA_RUNTIME_HOME" => home)
            @test !success(pipeline(attempt, stderr=devnull))
            @test !isfile(marker)
        end
    end
end
