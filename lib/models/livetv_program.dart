import '../i18n/strings.g.dart';
import '../utils/json_utils.dart';
import '../media/ids.dart';

/// Represents an EPG program entry (what's on a channel at a given time)
class LiveTvProgram {
  final String? key;
  final String? ratingKey;
  final String? guid;
  final String title;
  final String? summary;
  final String? type;
  final int? year;
  final int? beginsAt; // epoch seconds
  final int? endsAt; // epoch seconds
  final String? grandparentTitle; // series name for episodes
  final String? parentTitle; // season name
  final int? index; // episode number
  final int? parentIndex; // season number
  final String? thumb;
  final String? art;
  final String? channelIdentifier;
  final String? channelCallSign;
  final bool? live;
  final bool? premiere;

  /// Recording-rule key targeting this airing directly (`subscriptionID`).
  /// Plex stamps subscribed airings in the grid/metadata responses themselves;
  /// the official client derives its "scheduled" state from these attributes.
  final String? subscriptionId;

  /// Recording-rule key targeting this airing's show (`grandparentSubscriptionID`).
  final String? grandparentSubscriptionId;
  final String? serverId;
  final String? serverName;
  final String? liveDvrKey;
  final String? providerIdentifier;

  /// Guide placeholder: a synthesized "No information available" hour
  /// block for a channel (or gap) with no EPG data. It is a real tappable
  /// program entry with no invented title, description or times beyond its
  /// own slot — the grid renders it muted and the detail sheet offers only
  /// Watch live / Catch-up for the slot. Never set by server parsing.
  final bool isPlaceholder;

  LiveTvProgram({
    this.key,
    this.ratingKey,
    this.guid,
    required this.title,
    this.summary,
    this.type,
    this.year,
    this.beginsAt,
    this.endsAt,
    this.grandparentTitle,
    this.parentTitle,
    this.index,
    this.parentIndex,
    this.thumb,
    this.art,
    this.channelIdentifier,
    this.channelCallSign,
    this.live,
    this.premiere,
    this.subscriptionId,
    this.grandparentSubscriptionId,
    this.serverId,
    this.serverName,
    this.liveDvrKey,
    this.providerIdentifier,
    this.isPlaceholder = false,
  });

  factory LiveTvProgram.fromJson(Map<String, dynamic> json, {Map<String, dynamic>? mediaOverride}) {
    // Grid endpoint nests timing/channel info inside Media[] and Channel[].
    // When mediaOverride is supplied, the caller is pinning this parse to a
    // specific airing (one Media entry); treat it as authoritative for
    // begin/end/channel fields.
    final hasOverride = mediaOverride != null;
    final media = mediaOverride ?? (json['Media'] as List?)?.firstOrNull as Map<String, dynamic>?;
    final channel = (json['Channel'] as List?)?.firstOrNull as Map<String, dynamic>?;

    int? pickInt(String key) {
      final fromMedia = flexibleInt(media?[key]);
      final fromJson = flexibleInt(json[key]);
      return hasOverride ? (fromMedia ?? fromJson) : (fromJson ?? fromMedia);
    }

    String? pickString(String key) {
      final fromMedia = media?[key]?.toString();
      final fromJson = json[key] as String?;
      return hasOverride ? (fromMedia ?? fromJson) : (fromJson ?? fromMedia);
    }

    bool? pickBool(String key) {
      final fromMedia = flexibleBoolNullable(media?[key]);
      final fromJson = flexibleBoolNullable(json[key]);
      return hasOverride ? (fromMedia ?? fromJson) : (fromJson ?? fromMedia);
    }

    return LiveTvProgram(
      key: json['key'] as String?,
      ratingKey: json['ratingKey'] as String?,
      guid: json['guid'] as String?,
      title: json['title'] as String? ?? t.liveTv.unknownProgram,
      summary: json['summary'] as String?,
      type: json['type'] as String?,
      year: flexibleInt(json['year']),
      beginsAt: pickInt('beginsAt'),
      endsAt: pickInt('endsAt'),
      grandparentTitle: json['grandparentTitle'] as String?,
      parentTitle: json['parentTitle'] as String?,
      index: flexibleInt(json['index']),
      parentIndex: flexibleInt(json['parentIndex']),
      thumb: json['thumb'] as String? ?? json['grandparentThumb'] as String?,
      art: json['art'] as String?,
      channelIdentifier: pickString('channelIdentifier') ?? channel?['id']?.toString(),
      channelCallSign: pickString('channelCallSign'),
      live: flexibleBool(json['live']),
      // Plex flags premieres per airing, on the Media entry.
      premiere: pickBool('premiere'),
      subscriptionId: json['subscriptionID']?.toString(),
      grandparentSubscriptionId: json['grandparentSubscriptionID']?.toString(),
      serverId: json['serverId'] as String?,
      serverName: json['serverName'] as String?,
      liveDvrKey: json['liveDvrKey'] as String?,
      providerIdentifier: json['providerIdentifier'] as String?,
    );
  }

  /// Round-trip for the persisted IPTV EPG cache: writes exactly the keys
  /// [fromJson] reads, so a stored program parses back identically.
  /// Placeholders are never cached (they are synthesized at render), so
  /// [isPlaceholder] is deliberately not written.
  Map<String, dynamic> toJson() => {
    if (key != null) 'key': key,
    if (ratingKey != null) 'ratingKey': ratingKey,
    if (guid != null) 'guid': guid,
    'title': title,
    if (summary != null) 'summary': summary,
    if (type != null) 'type': type,
    if (year != null) 'year': year,
    if (beginsAt != null) 'beginsAt': beginsAt,
    if (endsAt != null) 'endsAt': endsAt,
    if (grandparentTitle != null) 'grandparentTitle': grandparentTitle,
    if (parentTitle != null) 'parentTitle': parentTitle,
    if (index != null) 'index': index,
    if (parentIndex != null) 'parentIndex': parentIndex,
    if (thumb != null) 'thumb': thumb,
    if (art != null) 'art': art,
    if (channelIdentifier != null) 'channelIdentifier': channelIdentifier,
    if (channelCallSign != null) 'channelCallSign': channelCallSign,
    if (live != null) 'live': live,
    if (premiere != null) 'premiere': premiere,
    if (subscriptionId != null) 'subscriptionID': subscriptionId,
    if (grandparentSubscriptionId != null) 'grandparentSubscriptionID': grandparentSubscriptionId,
    if (serverId != null) 'serverId': serverId,
    if (serverName != null) 'serverName': serverName,
    if (liveDvrKey != null) 'liveDvrKey': liveDvrKey,
    if (providerIdentifier != null) 'providerIdentifier': providerIdentifier,
  };

  LiveTvProgram copyWith({ServerId? serverId, String? serverName, String? liveDvrKey, String? providerIdentifier}) {
    return LiveTvProgram(
      key: key,
      ratingKey: ratingKey,
      guid: guid,
      title: title,
      summary: summary,
      type: type,
      year: year,
      beginsAt: beginsAt,
      endsAt: endsAt,
      grandparentTitle: grandparentTitle,
      parentTitle: parentTitle,
      index: index,
      parentIndex: parentIndex,
      thumb: thumb,
      art: art,
      channelIdentifier: channelIdentifier,
      channelCallSign: channelCallSign,
      live: live,
      premiere: premiere,
      subscriptionId: subscriptionId,
      grandparentSubscriptionId: grandparentSubscriptionId,
      serverId: serverId ?? this.serverId,
      serverName: serverName ?? this.serverName,
      liveDvrKey: liveDvrKey ?? this.liveDvrKey,
      providerIdentifier: providerIdentifier ?? this.providerIdentifier,
    );
  }

  /// Key of the recording rule covering this airing, or null when the server
  /// did not tag it as subscribed. The show-level rule wins over an item-level
  /// one, matching how the official client resolves these attributes.
  String? get recordingRuleKey {
    final show = grandparentSubscriptionId?.trim();
    if (show != null && show.isNotEmpty) return show;
    final item = subscriptionId?.trim();
    if (item != null && item.isNotEmpty) return item;
    return null;
  }

  DateTime? get startTime => beginsAt != null ? DateTime.fromMillisecondsSinceEpoch(beginsAt! * 1000) : null;

  DateTime? get endTime => endsAt != null ? DateTime.fromMillisecondsSinceEpoch(endsAt! * 1000) : null;

  int get durationMinutes {
    if (beginsAt == null || endsAt == null) return 0;
    return ((endsAt! - beginsAt!) / 60).round();
  }

  bool get isCurrentlyAiring {
    if (beginsAt == null || endsAt == null) return false;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return now >= beginsAt! && now < endsAt!;
  }

  double get progress {
    if (beginsAt == null || endsAt == null) return 0.0;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (now < beginsAt!) return 0.0;
    if (now >= endsAt!) return 1.0;
    return (now - beginsAt!) / (endsAt! - beginsAt!);
  }

  String get displayTitle {
    if (grandparentTitle != null && index != null) {
      final seasonEpisode = parentIndex != null ? 'S${parentIndex}E$index' : 'E$index';
      return '$grandparentTitle - $seasonEpisode - $title';
    }
    return title;
  }

  /// 1.6.52 (c): the episode name/number for the programme cell's
  /// second line, or null when the programme has none. The EPG fields
  /// that carry it are the Plex episode fields: [index] /
  /// [parentIndex] (episode / season number) and [title] (the
  /// episode's own name when [grandparentTitle] names the series).
  /// Xtream / XMLTV programmes have no episode data at all — their
  /// title is the show title and their description is the only text —
  /// so they read null and show no second line. The number form
  /// ("S1E2") is preferred: the episode name is already inside
  /// [displayTitle] when it exists.
  String? get episodeLine {
    if (index != null) {
      return parentIndex != null ? 'S${parentIndex}E$index' : 'E$index';
    }
    if (grandparentTitle != null && title.isNotEmpty && title != grandparentTitle) {
      return title;
    }
    return null;
  }
}
