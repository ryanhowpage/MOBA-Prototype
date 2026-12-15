"""Check authenticated decision-log transport without contacting a server."""
import ssl
import unittest
from unittest.mock import patch

import pull_decision_logs as pull


class DecisionLogTransportTests(unittest.TestCase):
    def test_credentials_use_verified_https(self):
        connection_class = pull.http.client.HTTPSConnection
        with patch.object(connection_class, "request", autospec=True) as request, patch.object(connection_class, "getresponse"):
            pull.get("example.invalid", 443, "/dlogs", "fixture")
        connection = request.call_args.args[0]
        self.assertTrue(connection._context.check_hostname)
        self.assertEqual(connection._context.verify_mode, ssl.CERT_REQUIRED)
        request.assert_called_once_with(connection, "GET", "/dlogs", headers={"X-Relay-Key": "fixture"})

    def test_certificate_failure_stops_pull(self):
        failure = ssl.SSLCertVerificationError("untrusted test certificate")
        with patch.object(pull, "get", side_effect=failure) as get:
            with self.assertRaises(ssl.SSLCertVerificationError):
                pull.list_logs("example.invalid", 443, "fixture", 120)
        get.assert_called_once_with("example.invalid", 443, "/dlogs", "fixture")
