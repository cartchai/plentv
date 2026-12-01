#!/usr/bin/env python3
"""Generate synthetic TiviMate `.tmb` fixtures for the 1.6.46 import tests.

SYNTHETIC DATA ONLY — never a real backup, real credentials, or real
stream URLs. Fake hosts are `example.invalid` (non-routable), the fake
username is `testuser`, the fake password is the literal string
`fakepassword` (present only so tests can prove the importer discards
it — it authenticates nowhere).

Envelope (tidyTIVI v1, same constants as `lib/services/tivimate/tmb_codec.dart`):
  byte 0: version 01
  bytes 1-16: salt (fixed per file, so fixtures are reproducible)
  bytes 17-20: big-endian 100000 (PBKDF2 iterations)
  bytes 21-36: AES-CTR initial counter (fixed per file)
  bytes 37..len-32: AES-256-CTR encrypted ZIP
  last 32 bytes: HMAC-SHA256 of all preceding bytes, same key as AES

Key: PBKDF2-HMAC-SHA256, 100k iterations, 32 bytes; salt = header salt
+ fixed suffix hex `6b39486d3478527051326e5662543777`; password = the
fixed 27-code-unit UTF-16LE constant from the codec, UTF-8 encoded.

Crypto split (no `cryptography` module available, PEP 668 blocks pip):
  PBKDF2 + HMAC via Python stdlib `hashlib`/`hmac`; AES-256-CTR via
  `openssl enc -aes-256-ctr` (OpenSSL 3.0.13); ZIP + SQLite via stdlib.

Outputs (next to this script):
  fake_backup.tmb           — schema 60, two importable sources + Stalker + disabled
  fake_backup_no_db.tmb     — valid envelope, ZIP without TvPlayer.db
  fake_backup_old_schema.tmb — schema user_version 59 (rejected)
  fake_backup_text_ids.tmb  — schema 60, but xc_id / channel_count stored
                              as TEXT ('101', '4') — the shape an older
                              TiviMate that kept those columns TEXT would
                              produce; the importer must read them as numbers
  fake_backup_bad_id.tmb    — schema 60, one favourite's xc_id is the
                              non-numeric TEXT 'not-a-number' (SQLite keeps
                              it TEXT even in an INTEGER column); the
                              importer must reject it with a typed error,
                              not a crash
  fake_backup_data_descriptors.tmb — schema 60, ZIP written the way Java's
                              ZipOutputStream writes it (flag bit 3, data
                              descriptors after each entry) — the shape a
                              real TiviMate backup has; Python's zipfile
                              only emits descriptors to a non-seekable stream
  fake_backup_bad_zip.tmb   — valid envelope, garbage bytes instead of a ZIP

Re-run: `python3 generate_fake_backup.py` from this directory.
"""

import hashlib
import hmac
import os
import sqlite3
import struct
import subprocess
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))

SALT_SUFFIX = bytes.fromhex("6b39486d3478527051326e5662543777")
# The fixed app-format password: 27 UTF-16LE code units, all < 0x80,
# so the UTF-8 form is the low byte of each unit.
PASSWORD_UTF16LE_HEX = (
    "020030006200300060000d001600190037002a002f00020062000600040001001c00"
    "0d00020001004000020004006c00040037000600"
)
PASSWORD = bytes.fromhex(PASSWORD_UTF16LE_HEX)[0::2]
ITERATIONS = 100000


def derive_key(salt: bytes) -> bytes:
    return hashlib.pbkdf2_hmac(
        "sha256", PASSWORD, salt + SALT_SUFFIX, ITERATIONS, dklen=32
    )


def aes_ctr_crypt(key: bytes, counter: bytes, data: bytes) -> bytes:
    proc = subprocess.run(
        [
            "openssl", "enc", "-aes-256-ctr",
            "-K", key.hex(), "-iv", counter.hex(), "-nopad",
        ],
        input=data, capture_output=True, check=True,
    )
    return proc.stdout


def build_envelope(zip_bytes: bytes, salt: bytes, counter: bytes) -> bytes:
    key = derive_key(salt)
    encrypted = aes_ctr_crypt(key, counter, zip_bytes)
    header = b"\x01" + salt + struct.pack(">I", ITERATIONS) + counter
    body = header + encrypted
    trailer = hmac.new(key, body, hashlib.sha256).digest()
    return body + trailer


def build_db(path: str, user_version: int, text_ids: bool = False,
             bad_xc_id: bool = False) -> None:
    if os.path.exists(path):
        os.remove(path)
    db = sqlite3.connect(path)
    try:
        db.execute("PRAGMA user_version = %d" % user_version)
        # text_ids: an older TiviMate that declared xc_id / channel_count
        # TEXT keeps numeric values as TEXT ('101', '4'). SQLite's TEXT
        # affinity converts inserted ints to text, so the same tuples work.
        xc_type = "TEXT" if text_ids else "INTEGER"
        count_type = "TEXT" if text_ids else "INTEGER"
        db.execute(
            """CREATE TABLE playlists (
                id INTEGER PRIMARY KEY, name TEXT, url TEXT,
                is_enabled INTEGER, is_vod INTEGER,
                include_tv_channels INTEGER, include_vod INTEGER,
                channel_count %s, movie_count INTEGER,
                series_count INTEGER,
                is_visible_in_all_channels INTEGER,
                is_visible_in_all_favorites INTEGER,
                expiration_date TEXT, max_connections INTEGER,
                stalker_token TEXT)""" % count_type
        )
        db.execute(
            """CREATE TABLE channels (
                id INTEGER PRIMARY KEY, playlist_id INTEGER,
                xc_id %s, stalker_id TEXT, name TEXT,
                custom_name TEXT, url TEXT, logo TEXT,
                original_group_id INTEGER, tvg_id TEXT, tvg_name TEXT,
                position_in_playlist INTEGER, position_in_group INTEGER,
                is_visible INTEGER, is_blocked INTEGER, is_favorite INTEGER)"""
            % xc_type
        )
        playlists = [
            # Trex — Xtream. Password is the fake literal; the importer
            # must parse host+username and discard it.
            (1, "Trex",
             'xc:{"h":"https://panel.example.invalid:8080","u":"testuser",'
             '"p":"fakepassword","o":"ts"}',
             1, 0, 1, 0, 4, 2, 1, 1, 1, None, None, None),
            # Second — M3U.
            (2, "Second", "https://example.invalid/playlists/second.m3u",
             1, 0, 1, 0, 3, 0, 0, 1, 1, None, None, None),
            # Stalker Test — listed but not importable.
            (3, "Stalker Test", "http://portal.example.invalid/stalker_portal.php",
             1, 0, 1, 0, 2, 0, 0, 1, 1, None, None, "fake-stalker-token"),
            # Old List — disabled in TiviMate, still selectable.
            (4, "Old List", "https://example.invalid/playlists/old.m3u",
             0, 0, 1, 0, 1, 0, 0, 1, 1, None, None, None),
        ]
        db.executemany(
            "INSERT INTO playlists VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
            playlists,
        )
        channels = [
            # Trex favourites (playlist 1). Order = TiviMate order.
            # bad_xc_id: the first favourite's xc_id is non-numeric TEXT —
            # SQLite keeps it TEXT even in an INTEGER column.
            (1, 1, "not-a-number" if bad_xc_id else 101, None, "News Channel", None,
             "https://panel.example.invalid:8080/live/testuser/fakepassword/101.ts",
             None, 10, "news1", "News Channel", 0, 0, 1, 0, 1),
            (2, 1, 102, None, "Sports One", "My Sports",
             "https://panel.example.invalid:8080/live/testuser/fakepassword/102.ts",
             None, 11, "sports1", "Sports One", 1, 0, 1, 0, 1),
            # Not a favourite — must never be imported.
            (3, 1, 103, None, "Movie Channel", None,
             "https://panel.example.invalid:8080/live/testuser/fakepassword/103.ts",
             None, 12, "movie1", "Movie Channel", 2, 0, 1, 0, 0),
            # Favourite with no catalog match — reported as skipped.
            (4, 1, 999, None, "Gone Channel", None,
             "https://panel.example.invalid:8080/live/testuser/fakepassword/999.ts",
             None, 10, "gone1", "Gone Channel", 3, 0, 1, 0, 1),
            # Second favourites (playlist 2).
            (5, 2, None, None, "Local News", None,
             "https://example.invalid/streams/local-news.m3u8",
             None, 20, "local.news", "Local News", 0, 0, 1, 0, 1),
            # Ambiguous name: two "Twin Channel" rows in the test catalog.
            (6, 2, None, None, "Twin Channel", None,
             "https://example.invalid/streams/twin-a.m3u8",
             None, 21, None, "Twin Channel", 1, 0, 1, 0, 1),
            # Matches by unique name only (no URL, no tvg-id).
            (7, 2, None, None, "Only By Name", None, None,
             None, 22, None, "Only By Name", 2, 0, 1, 0, 1),
            # Stalker favourite (never imported — source is Stalker).
            (8, 3, None, "stalker-1", "Stalker One", None,
             "http://portal.example.invalid/stalker_portal.php",
             None, 30, None, "Stalker One", 0, 0, 1, 0, 1),
            # Disabled playlist's favourite (selectable, greyed).
            (9, 4, None, None, "Old Favourite", None,
             "https://example.invalid/streams/old-fav.m3u8",
             None, 40, "old.fav", "Old Favourite", 0, 0, 1, 0, 1),
        ]
        db.executemany(
            "INSERT INTO channels VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
            channels,
        )
        db.commit()
    finally:
        db.close()


def zip_bytes_with_db_descriptors(db_path: str) -> bytes:
    """Same contents as [zip_bytes_with_db], but written the Java way:
    to a non-seekable stream, so zipfile sets flag bit 3 and writes a
    data descriptor (CRC + sizes) after each entry instead of in the
    local header — exactly what ZipOutputStream (and TiviMate) emit."""
    import io

    class NonSeekable(io.RawIOBase):
        def __init__(self) -> None:
            self._buf = io.BytesIO()

        def writable(self) -> bool:
            return True

        def seekable(self) -> bool:
            return False

        def write(self, b: bytes) -> int:
            return self._buf.write(b)

        def getvalue(self) -> bytes:
            return self._buf.getvalue()

    stream = NonSeekable()
    with zipfile.ZipFile(stream, "w", zipfile.ZIP_DEFLATED) as zf:
        zf.write(db_path, "TvPlayer.db")
        zf.writestr(
            "shared_prefs/fake.xml",
            '<?xml version="1.0" encoding="utf-8"?><map></map>',
        )
    return stream.getvalue()


def zip_bytes_with_db(db_path: str) -> bytes:
    import io

    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as zf:
        zf.write(db_path, "TvPlayer.db")
        zf.writestr(
            "shared_prefs/fake.xml",
            '<?xml version="1.0" encoding="utf-8"?><map></map>',
        )
    return buf.getvalue()


def zip_bytes_without_db() -> bytes:
    import io

    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as zf:
        zf.writestr(
            "shared_prefs/fake.xml",
            '<?xml version="1.0" encoding="utf-8"?><map></map>',
        )
    return buf.getvalue()


def main() -> int:
    db_path = os.path.join(HERE, "TvPlayer.db")
    # Fixed salts/counters per file, so fixtures are reproducible.
    build_db(db_path, user_version=60)
    with open(os.path.join(HERE, "fake_backup.tmb"), "wb") as f:
        f.write(build_envelope(
            zip_bytes_with_db(db_path),
            salt=bytes(range(16)),
            counter=bytes(range(16, 32)),
        ))
    with open(os.path.join(HERE, "fake_backup_no_db.tmb"), "wb") as f:
        f.write(build_envelope(
            zip_bytes_without_db(),
            salt=bytes(range(32, 48)),
            counter=bytes(range(48, 64)),
        ))
    build_db(db_path, user_version=59)
    with open(os.path.join(HERE, "fake_backup_old_schema.tmb"), "wb") as f:
        f.write(build_envelope(
            zip_bytes_with_db(db_path),
            salt=bytes(range(64, 80)),
            counter=bytes(range(80, 96)),
        ))
    # 1.6.47: the shapes a real backup can take that the 1.6.46 fixtures
    # never exercised.
    build_db(db_path, user_version=60, text_ids=True)
    with open(os.path.join(HERE, "fake_backup_text_ids.tmb"), "wb") as f:
        f.write(build_envelope(
            zip_bytes_with_db(db_path),
            salt=bytes(range(96, 112)),
            counter=bytes(range(112, 128)),
        ))
    build_db(db_path, user_version=60, bad_xc_id=True)
    with open(os.path.join(HERE, "fake_backup_bad_id.tmb"), "wb") as f:
        f.write(build_envelope(
            zip_bytes_with_db(db_path),
            salt=bytes(range(128, 144)),
            counter=bytes(range(144, 160)),
        ))
    build_db(db_path, user_version=60)
    with open(os.path.join(HERE, "fake_backup_data_descriptors.tmb"), "wb") as f:
        f.write(build_envelope(
            zip_bytes_with_db_descriptors(db_path),
            salt=bytes(range(160, 176)),
            counter=bytes(range(176, 192)),
        ))
    with open(os.path.join(HERE, "fake_backup_bad_zip.tmb"), "wb") as f:
        f.write(build_envelope(
            b"not a zip at all, just garbage bytes where a ZIP should be",
            salt=bytes(range(192, 208)),
            counter=bytes(range(208, 224)),
        ))
    os.remove(db_path)
    print("Wrote fake_backup.tmb, fake_backup_no_db.tmb, "
          "fake_backup_old_schema.tmb, fake_backup_text_ids.tmb, "
          "fake_backup_bad_id.tmb, fake_backup_data_descriptors.tmb, "
          "fake_backup_bad_zip.tmb")
    return 0


if __name__ == "__main__":
    sys.exit(main())
