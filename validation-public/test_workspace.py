from pathlib import Path
import tomllib
import unittest


ROOT = Path(__file__).resolve().parents[1]


class OpenWorkspaceBoundaryTest(unittest.TestCase):
    def test_registry_excludes_private_owners(self) -> None:
        with (ROOT / "repositories.toml").open("rb") as stream:
            registry = tomllib.load(stream)
        names = {row["name"] for row in registry["repository"]}
        self.assertFalse(registry["private_solver_included"])
        self.assertFalse(registry["private_validation_included"])
        self.assertNotIn("AIMORASolvers.jl", names)
        self.assertNotIn("AIMORAValidation", names)
        self.assertEqual(len(names), len(registry["repository"]))


if __name__ == "__main__":
    unittest.main()
