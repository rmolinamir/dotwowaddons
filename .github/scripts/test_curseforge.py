"""Exercise package integrity, version selection and the public upload contract offline."""
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
from zipfile import ZipFile

import curseforge


class TestedPackage(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.zip = self.root / "dottrader.zip"
        self.files = {"dottrader.toc": b"## Interface: 16001\n## Title: dottrader\nMain.lua\n", "Main.lua": b"-- ok"}
        self.enterContext(patch.object(curseforge, "archive", return_value=self.zip))
        self.enterContext(patch.object(curseforge, "runtime_files", return_value=(self.root, self.files, [])))
        for name, data in self.files.items():
            (self.root / name).write_bytes(data)

    def package(self, files, comment=b""):
        with ZipFile(self.zip, "w") as archive:
            archive.comment = comment
            for name, data in files.items():
                archive.writestr("dottrader/" + name, data)
        return curseforge.verified_package("dottrader")

    def test_repacking_the_same_files_does_not_change_the_runtime_digest(self):
        first = self.package(self.files)
        second = self.package(self.files, b"another checkout")
        self.assertEqual(first["runtime"], second["runtime"])
        self.assertNotEqual(first["zip"], second["zip"])

    def test_rejects_modified_code_or_extra_test_fixtures(self):
        for name in ("Main.lua", "Main.test.lua", "../doteditmode/Main.lua"):
            with self.subTest(name=name), self.assertRaises(ValueError):
                self.package({**self.files, name: b"-- unexpected"})

    def test_a_renamed_zip_still_needs_the_dottrader_install_folder(self):
        with ZipFile(self.zip, "w") as archive:
            for name, data in self.files.items():
                archive.writestr("goldmaker/" + name, data)
        with self.assertRaisesRegex(ValueError, "tested ZIP"):
            curseforge.verified_package("dottrader")

    def test_does_not_guess_a_patch_for_an_unrecognized_interface(self):
        self.files["dottrader.toc"] = self.files["dottrader.toc"].replace(b"16001", b"120001")
        (self.root / "dottrader.toc").write_bytes(self.files["dottrader.toc"])
        with self.assertRaisesRegex(ValueError, "Forever"):
            self.package(self.files)


class AuthorAPI(unittest.TestCase):
    version = dict(id=123, gameVersionTypeID=88568, name="1.60.1")

    @patch("curseforge.request")
    def test_only_an_exact_forever_version_can_identify_the_game(self, request):
        other = [dict(self.version, gameVersionTypeID=517), dict(self.version, name="1.60.0")]
        request.return_value = [*other, self.version]
        self.assertEqual(curseforge.version_id("test", "1.60.1"), 123)
        for matches in (other, [self.version, self.version]):
            request.return_value = matches
            with self.assertRaises(ValueError):
                curseforge.version_id("test", "1.60.1")

    @patch("curseforge.subprocess.run")
    def test_automatic_betas_submit_the_correct_zip_for_each_project(self, run):
        run.return_value.returncode = 0
        run.return_value.stdout = '{"id": 987}\n200'
        targets = (("dottrader", "1921693"), ("doteditmode", "1921699"))
        for product, project in targets:
            with self.subTest(product=product):
                plan = dict(product=product, operation="beta", project=project, patch="1.60.1", commit="a" * 40)
                self.assertEqual(curseforge.upload("fake-secret", plan, 123), 987)
                args = run.call_args.args[0]
                self.assertNotIn("fake-secret", " ".join(args))
                self.assertEqual(run.call_args.kwargs["input"], "X-Api-Token: fake-secret\n")
                self.assertEqual(args[-1], f"https://wow.curseforge.com/api/projects/{project}/upload-file")
                self.assertIn(f"file=@dist/{product}.zip;filename={product}-beta-", args[args.index("--form") + 1])
                metadata = json.loads(args[args.index("--form-string") + 1].removeprefix("metadata="))
                self.assertIn(f"/blob/{plan['commit']}/docs/{product}/README.md", metadata["changelog"])
                self.assertEqual(metadata["releaseType"], "beta")
                self.assertEqual(metadata["gameVersions"], [123])
                self.assertIs(metadata["isMarkedForManualRelease"], False)

    @patch("curseforge.subprocess.run")
    def test_a_redirect_is_never_followed_with_the_author_token(self, run):
        run.return_value.returncode = 0
        run.return_value.stdout = "not a receipt\n302"
        with self.assertRaisesRegex(ValueError, "302"):
            curseforge.request("secret", "/game/wow/versions")
        self.assertNotIn("--location", run.call_args.args[0])

    @patch("curseforge.subprocess.run")
    def test_an_empty_token_never_starts_a_request(self, run):
        with self.assertRaisesRegex(ValueError, "CF_API_TOKEN"):
            curseforge.version_id("", "1.60.1")
        run.assert_not_called()
