import os
import unittest
from unittest.mock import Mock, patch

import requests

import configure_portainer_registry as configure


class ConfigureRegistryTests(unittest.TestCase):
    def setUp(self):
        self.environment = patch.dict(
            os.environ,
            {
                "SERVICES_USER": "admin",
                "SERVICES_PASSWORD": "admin-password",
                "PORTAINER_URL": "https://portainer.example",
                "DOCKER_HUB_LOGIN": "new-user",
                "DOCKER_HUB_PASSWORD": "new-password",
            },
        )
        self.environment.start()
        self.addCleanup(self.environment.stop)

        self.auth = patch.object(
            configure, "get_portainer_api_auth_token", return_value="jwt"
        )
        self.auth.start()
        self.addCleanup(self.auth.stop)

    @patch.object(configure, "get_registries")
    @patch.object(configure.requests, "post")
    @patch.object(configure.requests, "put")
    def test_creates_registry_when_no_authenticated_docker_hub_exists(
        self, put, post, get_registries
    ):
        get_registries.return_value = [
            {"Type": 6, "Authentication": False},
            {"Type": 1, "Authentication": True},
        ]
        configure.main()

        put.assert_not_called()
        post.assert_called_once()
        self.assertEqual(
            post.call_args.args[0], "https://portainer.example/api/registries"
        )
        self.assertEqual(post.call_args.kwargs["json"]["username"], "new-user")
        self.assertEqual(post.call_args.kwargs["json"]["password"], "new-password")

    @patch.object(configure, "get_registries")
    @patch.object(configure.requests, "post")
    @patch.object(configure.requests, "put")
    def test_updates_existing_registry_even_when_username_is_unchanged(
        self, put, post, get_registries
    ):
        registry = {
            "Id": 42,
            "Name": "Existing registry",
            "URL": "docker.io",
            "Type": 6,
            "Authentication": True,
            "Username": "old-user",
        }
        get_registries.return_value = [registry]
        configure.main()
        registry["Username"] = "new-user"
        configure.main()

        post.assert_not_called()
        self.assertEqual(put.call_count, 2)
        for call in put.call_args_list:
            self.assertEqual(
                call.args[0], "https://portainer.example/api/registries/42"
            )
            self.assertEqual(
                call.kwargs["headers"]["Authorization"], " ".join(("Bearer", "jwt"))
            )
            self.assertEqual(
                call.kwargs["json"],
                {
                    "name": "Existing registry",
                    "url": "docker.io",
                    "authentication": True,
                    "username": "new-user",
                    "password": "new-password",
                    "type": 6,
                },
            )

    @patch.object(configure, "get_registries")
    @patch.object(configure.requests, "put")
    def test_update_failure_is_propagated(self, put, get_registries):
        get_registries.return_value = [
            {
                "Id": 42,
                "Name": "Existing registry",
                "URL": "docker.io",
                "Type": 6,
                "Authentication": True,
                "Username": "old-user",
            }
        ]
        put.return_value = Mock()
        put.return_value.raise_for_status.side_effect = requests.HTTPError

        with self.assertRaises(requests.HTTPError):
            configure.main()


if __name__ == "__main__":
    unittest.main()
