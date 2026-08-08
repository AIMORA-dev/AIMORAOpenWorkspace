from pathlib import Path
import subprocess
import sys
import tomllib
import unittest


ROOT = Path(__file__).resolve().parents[1]
LAUNCHER = ROOT / "bin" / "aimora-open"


class OpenWorkspaceBoundaryTest(unittest.TestCase):
    def setUp(self) -> None:
        with (ROOT / "repositories.toml").open("rb") as stream:
            self.registry = tomllib.load(stream)

    def test_registry_is_opt_in_and_excludes_private_owners(self) -> None:
        names = {row["name"] for row in self.registry["repository"]}
        self.assertEqual(self.registry["default_profiles"], [])
        self.assertFalse(self.registry["private_solver_included"])
        self.assertFalse(self.registry["private_validation_included"])
        self.assertFalse(self.registry["recursive_clones_allowed"])
        self.assertNotIn("AIMORASolvers.jl", names)
        self.assertNotIn("AIMORAValidation", names)
        self.assertNotIn("AIMORAMockSolver.jl", names)
        self.assertEqual(len(names), len(self.registry["repository"]))
        configured_paths = subprocess.run(
            ["git", "config", "-f", ".gitmodules", "--get-regexp", r"^submodule\..*\.path$"],
            cwd=ROOT,
            check=True,
            text=True,
            capture_output=True,
        ).stdout.splitlines()
        submodule_paths = {line.split(maxsplit=1)[1] for line in configured_paths}
        expected_paths = {str(Path(self.registry["component_root"]) / name) for name in names}
        self.assertEqual(submodule_paths, expected_paths)

    def test_every_profile_resolves_to_unique_registered_components(self) -> None:
        names = {row["name"] for row in self.registry["repository"]}
        profile_ids = [row["id"] for row in self.registry["profile"]]
        self.assertEqual(len(profile_ids), len(set(profile_ids)))
        for profile in self.registry["profile"]:
            self.assertEqual(len(profile["repositories"]), len(set(profile["repositories"])))
            self.assertTrue(set(profile["repositories"]).issubset(names))

    def test_launcher_lists_and_plans_without_cloning(self) -> None:
        listed = subprocess.run([sys.executable, LAUNCHER, "list"], cwd=ROOT, check=True, text=True, capture_output=True)
        planned = subprocess.run([sys.executable, LAUNCHER, "plan", "engine"], cwd=ROOT, check=True, text=True, capture_output=True)
        self.assertIn("engine\tAIMORA.jl,AIMORACases.jl", listed.stdout)
        self.assertIn("AIMORA.jl\tpublic_engine_api_models_and_studies", planned.stdout)
        for repository in self.registry["repository"]:
            self.assertFalse((ROOT / self.registry["component_root"] / repository["name"] / ".git").exists())


if __name__ == "__main__":
    unittest.main()
