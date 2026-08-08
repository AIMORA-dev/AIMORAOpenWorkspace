# AIMORAOpenWorkspace

`AIMORAOpenWorkspace` is the lightweight public developer launcher for AIMORA's independent public repositories. It owns only an opt-in registry and nonrecursive clone/update/status commands; it does not mirror the private development workspace, embed child repositories, or include private solver source, private validation, held-out evidence, restricted references, or customer material.

No submodule is initialized by default. Developers choose only the profile needed for their work:

```bash
bin/aimora-open list
bin/aimora-open plan engine
bin/aimora-open init platform
bin/aimora-open status platform
```

Profiles may be combined, for example `bin/aimora-open init platform publication`. Every component is a recorded git submodule under `components/`, is initialized without recursive submodules, and is placed on its own `main` branch for normal development. Each component keeps its own licence, tests, contribution policy, remote, and release history.

## Public submodules

| Profile | Submodule | Job |
| --- | --- | --- |
| `engine` | `AIMORA.jl` | Public Julia engine/API, physical models, studies, and typed results; its private solver submodule is never initialized here. |
| `engine` | `AIMORACases.jl` | Executable public studies, decks, examples, and benchmark inputs. |
| `engine` | `AIMORACatalogs.jl` | Versioned study-aware equipment parameters and provenance. |
| `engine` | `AIMORAReferenceModels.jl` | Small independent analytical/manufactured scientific checks. |
| `platform` | `AIMORAProject.jl` | Canonical open-text engineering model, revisions, commands, and transactions. |
| `platform` | `AIMORAFormats.jl` | Text formats, migrations, source maps, diagnostics, and import adapters. |
| `platform` | `AIMORALayout.jl` | Deterministic diagram placement and routing without changing physics. |
| `platform` | `AIMORAService.jl` | Versioned Julia process and client protocol boundary. |
| `platform` | `AIMORAStudio` | Browser, desktop, and VS Code user interfaces. |
| `platform` | `AIMORASymbols` | Semantic SVG symbols, ports, profiles, and artwork provenance. |
| `publication` | `AIMORAVisuals.jl` | Renderer-neutral table, plot, overlay, accessibility, and export semantics. |
| `publication` | `AIMORAReporting.jl` | Semantic report assembly, typed result binding, rendering, review, and publication. |
| `publication` | `AIMORAReportTemplates` | Optional report styles, TeX classes, themes, and separately licensed assets. |
| `publication` | `AIMORADocs` | Unified public product documentation website. |
| `community` | `AIMORACommunity` | Organization profile, contribution, support, and security guidance. |
| `historical-oracle` | `BPAEMTPReference.jl` | Optional compiled historical BPA regression oracle; never production code. |

The private `AIMORASolvers.jl` and `AIMORAValidation` repositories are deliberately absent. `AIMORAMockSolver.jl` is also absent because typed result fixtures and `AIMORAReferenceModels.jl` cover public workflow and analytical checks without introducing a second fake solver.

## Licence

This repository's AIMORA-authored content is distributed under the PolyForm Noncommercial License 1.0.0. Research, education, personal study, public-interest noncommercial use, and other purposes permitted by that licence are free; commercial use requires a separate written agreement with Ahmed Elkholy <ahmed_elkholy@f-eng.tanta.edu.eg>. There is no licence key, activation, telemetry, or technical feature restriction. Copies received under an earlier licence retain those prior grants.
