"""Verify release decisions without credentials, live uploads or access to a repository."""
import unittest
from unittest.mock import patch

import publish

PACKAGE = dict(patch="1.60.1", zip="zip-digest", runtime="runtime-digest")
PUSH = dict(PRODUCT="dottrader", GITHUB_SHA="merge", GITHUB_EVENT_NAME="push",
            CF_PROJECT_DOTTRADER="1234", CF_AUTO_DOTTRADER="true", CF_PROJECT_DOTEDITMODE="4321")
BETA = dict(PUSH, GITHUB_EVENT_NAME="workflow_dispatch", OPERATION="stage-beta", CONFIRM_PROJECT="1234")
PLAN = dict(PACKAGE, product="dottrader", project="1234", operation="alpha", commit="merge")


class TestedMerge(unittest.TestCase):
    def setUp(self):
        self.pr = dict(number=47, merged_at="today", merge_commit_sha="merge", base=dict(ref="main", sha="base"),
                       head=dict(sha="head"))
        self.run = dict(id=7, conclusion="success", head_sha="head")
        self.tree = dict(sha="tested")
        self.jobs = [dict(name="unit", conclusion="success"), dict(name="functional", conclusion="success")]
        self.responses = {
            "git/ref/heads/main": {"object": {"sha": "merge"}},
            "commits/merge/pulls": [self.pr],
            "git/commits/merge": {"parents": [{"sha": "base"}], "tree": self.tree},
            "git/commits/head": {"tree": self.tree},
            "actions/runs/7/jobs": {"jobs": self.jobs},
        }
        for workflow in ("check.yml", "functional.yml"):
            path = f"actions/workflows/{workflow}/runs?event=pull_request&head_sha=head&per_page=1"
            self.responses[path] = {"workflow_runs": [self.run]}
        self.enterContext(patch.object(publish, "github", side_effect=self.responses.__getitem__))
        self.enterContext(patch.object(publish, "report"))

    def test_allows_a_squash_with_the_tested_tree(self):
        publish.verify_merge("merge")

    def test_rejects_a_direct_push(self):
        self.responses["commits/merge/pulls"] = []
        with self.assertRaisesRegex(ValueError, "merged PR"):
            publish.verify_merge("merge")

    def test_rejects_a_different_tree_even_if_checks_passed(self):
        self.responses["git/commits/head"] = {"tree": {"sha": "other"}}
        with self.assertRaisesRegex(ValueError, "tree"):
            publish.verify_merge("merge")

    def test_rejects_a_stale_or_failed_run(self):
        for change in (dict(head_sha="other"), dict(conclusion="failure")):
            with self.subTest(change=change), self.assertRaisesRegex(ValueError, "PR run"):
                self.run.update(head_sha="head", conclusion="success")
                self.run.update(change)
                publish.verify_merge("merge")

    def test_a_green_workflow_with_a_skipped_browser_gate_cannot_publish(self):
        self.jobs[1]["conclusion"] = "skipped"
        with self.assertRaisesRegex(ValueError, "functional"):
            publish.verify_merge("merge")


class ProductPlan(unittest.TestCase):
    def setUp(self):
        self.enterContext(patch.object(publish, "verify_merge"))
        self.enterContext(patch.object(publish, "report"))
        self.enterContext(patch("curseforge.verified_package", return_value=PACKAGE))
        self.last = self.enterContext(patch.object(publish, "last_upload", return_value=None))

    def test_no_configuration_means_no_delivery_step(self):
        self.assertIsNone(publish.plan_release(dict(PRODUCT="dottrader", GITHUB_SHA="merge", GITHUB_EVENT_NAME="push")))
        self.last.assert_not_called()

    def test_adding_a_project_id_does_not_switch_on_automatic_uploads(self):
        self.assertIsNone(publish.plan_release(dict(PUSH, CF_AUTO_DOTTRADER="false")))

    def test_manual_preview_cannot_upload_even_with_automatic_delivery_on(self):
        self.assertIsNone(publish.plan_release(dict(BETA, OPERATION="preview")))
        self.last.assert_not_called()

    def test_dispatch_cannot_request_an_automatic_alpha(self):
        with self.assertRaisesRegex(ValueError, "Unexpected event"):
            publish.plan_release(dict(BETA, OPERATION="alpha"))

    def test_staging_requires_explicit_confirmation_of_the_target(self):
        self.assertEqual(publish.plan_release(BETA), dict(PLAN, operation="stage-beta"))
        with self.assertRaisesRegex(ValueError, "Confirm"):
            publish.plan_release(dict(BETA, CONFIRM_PROJECT="4321"))

    def test_refuses_missing_invalid_or_duplicate_project_ids(self):
        for value in ("", "0", "x", "4321"):
            with self.subTest(project=value), self.assertRaisesRegex(ValueError, "unique numeric"):
                publish.plan_release(dict(PUSH, CF_PROJECT_DOTTRADER=value))

    def test_prevents_automatic_uploads_without_a_first_delivery(self):
        with self.assertRaisesRegex(ValueError, "first Beta"):
            publish.plan_release(PUSH)

    def test_refuses_a_swapped_project_after_staging(self):
        self.last.return_value = dict(PLAN, project="4321")
        with self.assertRaisesRegex(ValueError, "differs"):
            publish.plan_release(PUSH)

    def test_only_changed_files_trigger_an_alpha(self):
        self.last.return_value = dict(PLAN, zip="older-zip", commit="older")
        self.assertIsNone(publish.plan_release(PUSH))
        self.last.return_value = dict(PLAN, runtime="before")
        self.assertEqual(publish.plan_release(PUSH), PLAN)
        self.last.assert_called_with("dottrader")


class Delivery(unittest.TestCase):
    def setUp(self):
        self.enterContext(patch.object(publish, "report"))
        self.enterContext(patch("curseforge.zip_digest", return_value=PLAN["zip"]))
        self.version = self.enterContext(patch("curseforge.version_id", return_value=88))
        self.upload = self.enterContext(patch("curseforge.upload", return_value=456))
        self.api = self.enterContext(patch.object(publish, "github"))
        self.api.side_effect = [{"object": {"sha": "merge"}}, {"id": 5}, {}]

    def test_preflight_looks_up_the_version_without_creating_a_deployment_or_uploading(self):
        publish.deliver(dict(PLAN, operation="preflight"), "test")
        self.version.assert_called_once_with("test", "1.60.1")
        self.api.assert_not_called()
        self.upload.assert_not_called()

    def test_newer_main_blocks_a_queued_upload(self):
        self.api.side_effect = [{"object": {"sha": "later"}}]
        with self.assertRaisesRegex(ValueError, "newer commit"):
            publish.deliver(PLAN, "test")
        self.upload.assert_not_called()

    def test_replacing_the_artifact_after_planning_blocks_any_author_api_call(self):
        with self.assertRaisesRegex(ValueError, "ZIP changed"):
            publish.deliver(dict(PLAN, zip="other"), "test")
        self.version.assert_not_called()
        self.upload.assert_not_called()

    def test_reserves_the_product_and_saves_the_returned_file_id(self):
        publish.deliver(PLAN, "test")
        self.upload.assert_called_once_with("test", PLAN, 88)
        _, reservation, status = self.api.call_args_list
        self.assertEqual(reservation.args[1]["environment"], "curseforge-dottrader")
        self.assertEqual(reservation.args[1]["payload"], dict(PLAN, version=88))
        self.assertEqual(status.args[0], "deployments/5/statuses")
        self.assertEqual(status.args[1]["description"], "CurseForge file 456")

    def test_a_lost_response_blocks_automatic_retries_while_the_receipt_is_unresolved(self):
        self.upload.side_effect = TimeoutError()
        with self.assertRaises(TimeoutError):
            publish.deliver(PLAN, "test")
        self.assertEqual(self.api.call_count, 2)
        self.api.side_effect = [[{"id": 5}], []]
        with self.assertRaisesRegex(ValueError, "Reconcile deployment 5"):
            publish.last_upload("dottrader")
        self.upload.assert_called_once()

    def test_confirmed_unsent_attempts_do_not_erase_the_last_success(self):
        self.api.side_effect = [[{"id": 6}, {"id": 5, "payload": PLAN}], [{"state": "inactive"}], [{"state": "success"}]]
        self.assertEqual(publish.last_upload("dottrader"), PLAN)

    def test_an_unrelated_deployment_cannot_authorize_the_first_alpha(self):
        self.api.side_effect = [[{"id": 6, "payload": {}}], [{"state": "success"}]]
        with self.assertRaisesRegex(ValueError, "receipt"):
            publish.last_upload("dottrader")
