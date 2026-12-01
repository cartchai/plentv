import 'dart:io';
import 'dart:typed_data';

import 'tivimate_backup.dart';

/// Extract ONE entry from a ZIP file to disk, streaming.
///
/// 1.6.50 (issue #32): `ZipDecoder().decodeBytes` holds every entry's
/// compressed bytes in memory (`_rawContent = input.readBytes(...)`)
/// and the importer then copied the database bytes a second time
/// (`Uint8List.fromList`) — a ~235 MB database cost ~470 MB plus the
/// 87 MB decrypted ZIP. This extractor reads only the central
/// directory (a few KB for a backup) and then streams the one wanted
/// entry — stored entries are copied chunk by chunk, deflated entries
/// are inflated through a chunked raw-deflate decoder — straight to
/// the output file. Peak memory is [chunkSize] plus one output chunk,
/// whatever the entry's size.
///
/// Only the central-directory sizes are trusted (a data-descriptor
/// ZIP — the shape Java's ZipOutputStream writes, and what real
/// TiviMate backups use — leaves the local-header sizes zero). ZIP64
/// and encrypted entries are rejected with a typed parse error rather
/// than guessed at. CRC is not re-checked: the `.tmb` HMAC already
/// verified the whole file before it was decrypted, and a corrupt
/// database fails loudly when sqlite opens it.
void extractZipEntryToFile({
  required String zipPath,
  required bool Function(String name) matches,
  required String outputPath,
  int chunkSize = 1024 * 1024,
}) {
  if (chunkSize < 1) throw ArgumentError.value(chunkSize, 'chunkSize', 'must be positive');
  final zip = File(zipPath).openSync(mode: FileMode.read);
  try {
    final fileLength = zip.lengthSync();
    final entry = _findEntry(zip, fileLength, matches);
    if (entry == null) {
      throw const TivimateParseException(
        "That doesn't look like a TiviMate backup — no channel database inside.",
      );
    }
    _streamEntry(zip, entry, outputPath, chunkSize);
  } on TivimateParseException {
    rethrow;
  } on FileSystemException {
    throw const TivimateParseException(
      "That doesn't look like a TiviMate backup — the file inside couldn't be opened.",
    );
  } finally {
    zip.closeSync();
  }
}

/// One central-directory entry: everything needed to find its data.
class _ZipEntry {
  const _ZipEntry({
    required this.name,
    required this.method,
    required this.compressedSize,
    required this.uncompressedSize,
    required this.localHeaderOffset,
  });

  final String name;

  /// 0 = stored, 8 = deflated. Anything else is rejected at stream time.
  final int method;
  final int compressedSize;
  final int uncompressedSize;
  final int localHeaderOffset;
}

int _u16(Uint8List bytes, int offset) => bytes[offset] | (bytes[offset + 1] << 8);

int _u32(Uint8List bytes, int offset) =>
    bytes[offset] | (bytes[offset + 1] << 8) | (bytes[offset + 2] << 16) | (bytes[offset + 3] << 24);

/// Walk the central directory (from the end-of-central-directory
/// record) and return the first entry [matches] names, or null.
_ZipEntry? _findEntry(RandomAccessFile zip, int fileLength, bool Function(String name) matches) {
  // The end-of-central-directory record is 22 bytes, plus a comment of
  // up to 64 KiB — search the tail for its signature.
  final tailLength = fileLength < 65557 + 22 ? fileLength : 65557 + 22;
  zip.setPositionSync(fileLength - tailLength);
  final tail = zip.readSync(tailLength);
  var eocdAt = -1;
  for (var i = tail.length - 22; i >= 0; i--) {
    if (tail[i] == 0x50 && tail[i + 1] == 0x4B && tail[i + 2] == 0x05 && tail[i + 3] == 0x06) {
      eocdAt = i;
      break;
    }
  }
  if (eocdAt < 0) {
    throw const TivimateParseException(
      "That doesn't look like a TiviMate backup — the file inside couldn't be opened.",
    );
  }
  final cdSize = _u32(tail, eocdAt + 12);
  final cdOffset = _u32(tail, eocdAt + 16);
  if (cdSize == 0xFFFFFFFF || cdOffset == 0xFFFFFFFF) {
    throw const TivimateParseException(
      "That doesn't look like a TiviMate backup — the file inside couldn't be opened.",
    );
  }

  // Central-directory entries: 46 fixed bytes + name + extra + comment.
  var position = cdOffset;
  final end = cdOffset + cdSize;
  while (position + 46 <= end && position + 46 <= fileLength) {
    zip.setPositionSync(position);
    final header = zip.readSync(46);
    if (_u32(header, 0) != 0x02014b50) break;
    final method = _u16(header, 10);
    final compressedSize = _u32(header, 20);
    final uncompressedSize = _u32(header, 24);
    final nameLength = _u16(header, 28);
    final extraLength = _u16(header, 30);
    final commentLength = _u16(header, 32);
    final localHeaderOffset = _u32(header, 42);
    if (compressedSize == 0xFFFFFFFF || uncompressedSize == 0xFFFFFFFF || localHeaderOffset == 0xFFFFFFFF) {
      throw const TivimateParseException(
        "That doesn't look like a TiviMate backup — the file inside couldn't be opened.",
      );
    }
    zip.setPositionSync(position + 46);
    final nameBytes = zip.readSync(nameLength);
    final name = String.fromCharCodes(nameBytes);
    if (matches(name)) {
      return _ZipEntry(
        name: name,
        method: method,
        compressedSize: compressedSize,
        uncompressedSize: uncompressedSize,
        localHeaderOffset: localHeaderOffset,
      );
    }
    position += 46 + nameLength + extraLength + commentLength;
  }
  return null;
}

/// A [Sink] that writes straight to a [RandomAccessFile], so the
/// chunked inflate below stays fully synchronous (no async file sink
/// to await inside the worker isolate).
class _FileSink implements Sink<List<int>> {
  _FileSink(this.file);

  final RandomAccessFile file;

  @override
  void add(List<int> data) => file.writeFromSync(data);

  @override
  void close() {}
}

/// Stream one entry's data to [outputPath]: skip the local header,
/// then copy (stored) or inflate (deflated) exactly
/// [entry.compressedSize] bytes. Returns the bytes written; a short
/// count is a truncated archive.
void _streamEntry(RandomAccessFile zip, _ZipEntry entry, String outputPath, int chunkSize) {
  if (entry.method != 0 && entry.method != 8) {
    throw const TivimateParseException(
      "That doesn't look like a TiviMate backup — the file inside couldn't be opened.",
    );
  }
  // Local file header: 30 fixed bytes + name + extra, then the data.
  zip.setPositionSync(entry.localHeaderOffset);
  final local = zip.readSync(30);
  if (local.length < 30 || _u32(local, 0) != 0x04034b50) {
    throw const TivimateParseException(
      "That doesn't look like a TiviMate backup — the file inside couldn't be opened.",
    );
  }
  final dataStart = entry.localHeaderOffset + 30 + _u16(local, 26) + _u16(local, 28);
  zip.setPositionSync(dataStart);

  final out = File(outputPath).openSync(mode: FileMode.write);
  try {
    final chunk = Uint8List(chunkSize);
    var remaining = entry.compressedSize;
    var written = 0;
    if (entry.method == 0) {
      while (remaining > 0) {
        final toRead = remaining < chunkSize ? remaining : chunkSize;
        final read = zip.readIntoSync(chunk, 0, toRead);
        if (read == 0) break;
        out.writeFromSync(chunk, 0, read);
        written += read;
        remaining -= read;
      }
    } else {
      final inflate = ZLibDecoder(raw: true).startChunkedConversion(_FileSink(out));
      while (remaining > 0) {
        final toRead = remaining < chunkSize ? remaining : chunkSize;
        final read = zip.readIntoSync(chunk, 0, toRead);
        if (read == 0) break;
        inflate.add(chunk.sublist(0, read));
        remaining -= read;
      }
      inflate.close();
      // The sink counted what inflate wrote: re-measure from the file.
      written = out.lengthSync();
    }
    if (written != entry.uncompressedSize) {
      throw const TivimateParseException(
        "That doesn't look like a TiviMate backup — the file inside couldn't be opened.",
      );
    }
  } finally {
    out.closeSync();
  }
}
