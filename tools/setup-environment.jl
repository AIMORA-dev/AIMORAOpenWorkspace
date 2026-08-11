#!/usr/bin/env julia

using Pkg

const WORKSPACE_ROOT = normpath(joinpath(@__DIR__, ".."))
const ENVIRONMENT = joinpath(WORKSPACE_ROOT, "environments", "public-smoke")
const PUBLIC_PACKAGE_PATHS = [
    "AIMORA.jl",
    joinpath("AIMORAPlatform", "AIMORAProject.jl"),
    joinpath("AIMORAPlatform", "AIMORAFormats.jl"),
    joinpath("AIMORAPlatform", "AIMORALayout.jl"),
    joinpath("AIMORAPlatform", "AIMORAService.jl"),
    joinpath("AIMORAPlatform", "AIMORAVisuals.jl"),
    joinpath("AIMORAPlatform", "AIMORAReporting.jl"),
    joinpath("AIMORAResources", "AIMORACases.jl"),
    joinpath("AIMORAResources", "AIMORACatalogs.jl"),
    joinpath("AIMORAResources", "AIMORAReferenceModels.jl"),
]

Pkg.activate(ENVIRONMENT)
for relative_path in PUBLIC_PACKAGE_PATHS
    package_path = joinpath(WORKSPACE_ROOT, relative_path)
    isfile(joinpath(package_path, "Project.toml")) || error("missing public package: $(relative_path)")
end
Pkg.develop([Pkg.PackageSpec(path = joinpath(WORKSPACE_ROOT, path)) for path in PUBLIC_PACKAGE_PATHS])
Pkg.instantiate()
println("Public environment ready: ", ENVIRONMENT)
