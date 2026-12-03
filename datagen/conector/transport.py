"""Immutable writes and retries for Databricks volume files."""

import http.client
import json
import logging
import os
from pathlib import Path, PurePosixPath
import tempfile
import time
from urllib.parse import quote, urlencode, urlsplit


LOG = logging.getLogger("sgh-connector")


class RetryableError(Exception):
    pass


class FilesError(Exception):
    def __init__(self, status, path):
        self.status = status
        super().__init__(f"Files API HTTP {status} for {path}")


def encode_json(value):
    return json.dumps(value, ensure_ascii=False, sort_keys=True).encode("utf-8")


class Volume:
    def __init__(self, host, path, token):
        url = urlsplit(host)
        if url.scheme != "https" or not url.hostname or url.username or url.path not in ("", "/"):
            raise ValueError("SGH_DATABRICKS_HOST must be a workspace HTTPS URL")
        self.hostname = url.hostname
        self.port = url.port or 443
        self.path = path.rstrip("/")
        self.token = token

    def request(self, method, kind, relative, content=None, **parameters):
        path = "/api/2.0/fs/" + kind + quote(f"{self.path}/{relative}", safe="/")
        if parameters:
            path += "?" + urlencode(parameters)
        headers = {"Authorization": f"Bearer {self.token}"}
        if content is not None:
            headers["Content-Type"] = "application/octet-stream"
        connection = http.client.HTTPSConnection(self.hostname, self.port, timeout=15)
        try:
            connection.request(method, path, body=content, headers=headers)
            response = connection.getresponse()
            status = response.status
            if status in (408, 425, 429) or status >= 500:
                raise RetryableError(f"Files API HTTP {status} for {relative}")
            if not 200 <= status < 300:
                raise FilesError(status, relative)
            return response.read()
        except (OSError, http.client.HTTPException) as exc:
            raise RetryableError(f"Files API transport error for {relative}: {type(exc).__name__}") from exc
        finally:
            connection.close()

    def list_names(self, directory):
        names = set()
        parameters = {}
        while True:
            page = json.loads(self.request("GET", "directories", directory, **parameters))
            for entry in page.get("contents", []):
                if not entry.get("is_directory", False):
                    names.add(entry.get("name") or PurePosixPath(entry["path"]).name)
            token = page.get("next_page_token")
            if not token:
                return names
            parameters = {"page_token": token}

    def create_same_file(self, relative, content):
        """Return True when a previous attempt already wrote these exact bytes."""
        try:
            self.request("PUT", "files", relative, content, overwrite="false")
        except FilesError as exc:
            if exc.status != 409:
                raise
            existing = self.request("GET", "files", relative)
            if existing != content:
                raise ValueError(f"A different file already exists at {relative}") from exc
            return True
        return False


def retry(action, description, attempts=4):
    for attempt in range(1, attempts + 1):
        try:
            return action(), attempt
        except RetryableError as exc:
            if attempt == attempts:
                raise
            delay = 2 ** attempt
            LOG.warning("%s attempt %s failed: %s. Retrying in %ss", description, attempt, exc, delay)
            time.sleep(delay)


def write_atomic(path, content):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as spool:
        temporary = Path(spool.name)
        try:
            spool.write(content)
            spool.flush()
            os.fsync(spool.fileno())
        except BaseException:
            temporary.unlink(missing_ok=True)
            raise
    try:
        os.replace(temporary, path)
    finally:
        temporary.unlink(missing_ok=True)

