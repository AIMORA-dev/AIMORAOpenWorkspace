# Loaded by the installed runtime before the user's study script.
using AIMORA
AIMORA.require_solver()
get(AIMORA.solver_status().backend, :licensed_runtime, false) === true ||
    error("Select the licensed AIMORA runtime and run Activate.cmd before starting a study.")
