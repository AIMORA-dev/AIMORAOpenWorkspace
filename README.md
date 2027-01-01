# AIMORA public workspace

[![Workspace CI](https://github.com/AIMORA-dev/AIMORAOpenWorkspace/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/AIMORA-dev/AIMORAOpenWorkspace/actions/workflows/ci.yml)
[Revision lock](workspace.lock.toml) · [Repository graph](repository-graph.toml) · [Engineering manual](https://aimora-dev.github.io/AIMORAResources/)

Use this workspace to reproduce a particular combination of the engine, project infrastructure, engineering resources and client protocol. For a single-package installation, follow the [project setup guide](https://github.com/AIMORA-dev/AIMORA.jl#set-up-a-project).

For a first study, [inspect the switching example](https://aimora-dev.github.io/switching/) or [download the guided lessons](https://aimora-dev.github.io/AIMORAResources/example-catalog/). Neither requires a workspace checkout. Use the pinned workspace when reproducing a cross-repository issue.

## Set up a contributor checkout

The workspace workflow uses Git, Julia 1.10 and Node.js 22 with npm. From a shell with those tools available, run the following.

```bash
git clone https://github.com/AIMORA-dev/AIMORAOpenWorkspace.git
cd AIMORAOpenWorkspace
bin/aimora-open init
bin/aimora-open doctor
bin/aimora-open test
```

On Windows use `bin/aimora-open.ps1` or run `julia bin/aimora-open.jl doctor` and substitute the desired command. A missing production backend is expected. The public checks require no private repository access.

## Run a licensed study on Windows

You can clone the workspace, edit models and run public tests without an account. The optional `simulate` command requires a separate licensed Windows x64 installation. Integration testing is pending. This checkout includes no production runtime.

1. [Sign in to AIMORA Center](https://aimora-access.ahmelkholy.workers.dev/account) and request access. Research use requires approval. Industry also requires confirmed payment.
2. Once you receive the Windows package, accept your agreement in Center during activation. Activation is tied to this Windows installation for the approved three or twelve months.
3. Open a new PowerShell window after installation. From the OpenWorkspace root, run the example included in the Windows package. The installer sets `AIMORA_RUNTIME_HOME` for your account.

```powershell
.\bin\aimora-open.ps1 simulate (Join-Path $env:AIMORA_RUNTIME_HOME 'license-example.jl')
```

A successful run prints **AIMORA license verified**. To run your own study, replace the expression in parentheses with the path to your Julia script. If the variable is missing, restart your terminal and check that AIMORA is installed. The default installation folder is `$env:LOCALAPPDATA\Programs\AIMORA`.

With a compatible Windows installation, the first interactive study opens AIMORA Center. Sign in, match the code on your computer, then review and accept the approved agreement. The assistant installs the license and the study continues. Studio and scripts reuse the same activation in your Windows profile.

- For an approved renewal, accept the new term in Center and run `./bin/aimora-open.ps1 renew`.
- After an approved transfer, run `./bin/aimora-open.ps1 activate`. For an approved software exception, add `--software`.
- For offline import, use the installed `Activate.cmd -LicensePath "C:\Downloads\aimora.lic"`.
- Set `AIMORA_UNATTENDED=1` for batch jobs. Activate beforehand. CI never opens a browser.

Installing the public AIMORA package or cloning this repository does not install the licensed runtime.

The command runs the script with the installed engine and project. Local edits to the pinned engine do not affect that run. If activation fails, the study stops. Use `bin/aimora-open account` to find the account page.

## Compatibility

Git submodule entries identify the exact revisions. [The lock file](workspace.lock.toml) mirrors them. These links open the pinned code, which may predate the current repository homepages.

| Component | Pinned revision | Responsibility |
| --- | --- | --- |
| Engine | [8a5630e](https://github.com/AIMORA-dev/AIMORA.jl/tree/8a5630e5af4a4be0810bc69efdb7027a5442c48a) | Public model and study interface |
| Platform | [06e3a39](https://github.com/AIMORA-dev/AIMORAPlatform/tree/06e3a3911240ed8c8948a61fc1e285dfe16904d3) | Project, formats and reporting packages |
| Resources | [90db83d](https://github.com/AIMORA-dev/AIMORAResources/tree/90db83d6ad6263f10c9e7c867704189ecc9f5e97) | Cases, catalogs, reference models and documentation |
| Studio | [7e6c0d2](https://github.com/AIMORA-dev/AIMORAStudio/tree/7e6c0d22596a80fb89552927a4d978ac4bc7db39) | Client message format |

The [setup script](tools/setup-environment.jl) uses package directory names such as `AIMORAProject.jl`. Later platform and resource revisions use shorter directory names. Keep the four pins together. To reproduce an issue, include the workspace commit, `git submodule status` and the diagnostic output with any local paths redacted.

[Contributing](CONTRIBUTING.md) · [Release notes](CHANGELOG.md) · [Citation](CITATION.cff)

## Licence

This repository's AIMORA-authored content is distributed under the PolyForm Noncommercial License 1.0.0. Separately identified child and resource licences remain controlling for their paths.
